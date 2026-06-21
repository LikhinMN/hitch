import 'dart:convert';
import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:pico/pico.dart';
import 'package:uuid/uuid.dart';

import '../models/http_request.dart';
import '../models/http_response.dart';
import '../models/history_entry.dart';
import '../models/collection.dart';
import '../models/environment.dart';
import '../services/http_service.dart';
import '../services/storage_service.dart';
import '../services/openapi_import_service.dart';

typedef AppState = ({
  int picoProbe,
  HttpRequest activeRequest,
  HttpResponse? activeResponse,
  bool isSending,
  List<Collection> collections,
  bool hasUnsavedChanges,
  List<Environment> environments,
  String? activeEnvironmentId,
  List<HistoryEntry> history,
  HistoryEntry? activeHistoryEntry,
});

final appStore = Store<AppState>((
  picoProbe: 0,
  activeRequest: HttpRequest(),
  activeResponse: null,
  isSending: false,
  collections: [],
  hasUnsavedChanges: false,
  environments: [],
  activeEnvironmentId: null,
  history: [],
  activeHistoryEntry: null,
));

final _httpService = HttpService();
final _storageService = StorageService();

Future<void> initializeApp() async {
  final collections = await _storageService.loadAllCollections();
  final environments = await _storageService.loadAllEnvironments();
  final activeEnvId = await _storageService.loadActiveEnvironmentId();
  final history = await _storageService.loadHistory();
  
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: environments,
    activeEnvironmentId: activeEnvId,
    history: history,
    activeHistoryEntry: null,
  ));
}

void incrementProbe() {
  appStore.set((s) => (
    picoProbe: s.picoProbe + 1,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: s.collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

void updateActiveRequest(HttpRequest request, {bool markUnsaved = true}) {
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: request,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: s.collections,
    hasUnsavedChanges: markUnsaved ? true : s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

void openRequest(HttpRequest request) {
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: request,
    activeResponse: null,
    isSending: false,
    collections: s.collections,
    hasUnsavedChanges: false,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: null,
  ));
}

Future<void> sendActiveRequest() async {
  final state = appStore.state;
  final url = state.activeRequest.url.trim();
  
  if (state.isSending) return;
  if (url.isEmpty) return;

  var finalUrl = url;
  if (!finalUrl.startsWith('http://') && !finalUrl.startsWith('https://') && !finalUrl.startsWith('{{')) {
    finalUrl = 'http://$finalUrl';
    updateActiveRequest(state.activeRequest.copyWith(url: finalUrl));
  }

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: null,
    isSending: true,
    collections: s.collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));

  final environment = state.environments.where((e) => e.id == state.activeEnvironmentId).firstOrNull;
  final response = await _httpService.send(appStore.state.activeRequest, environment: environment);

  final newEntry = HistoryEntry(
    requestId: appStore.state.activeRequest.id,
    requestSnapshot: appStore.state.activeRequest,
    response: response,
  );
  final newHistory = List<HistoryEntry>.from(appStore.state.history)..insert(0, newEntry);
  if (newHistory.length > 200) {
    newHistory.removeRange(200, newHistory.length);
  }
  await _storageService.saveHistory(newHistory);

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: response,
    isSending: false,
    collections: s.collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: newHistory,
    activeHistoryEntry: null,
  ));
}

Future<void> createCollection(String name) async {
  final collection = Collection(name: name);
  await _storageService.saveCollection(collection);
  
  final collections = List<Collection>.from(appStore.state.collections)..add(collection);
  collections.sort((a, b) => a.name.compareTo(b.name));
  
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> deleteCollection(String id) async {
  await _storageService.deleteCollection(id);
  
  final collections = appStore.state.collections.where((c) => c.id != id).toList();
  
  var activeReq = appStore.state.activeRequest;
  if (activeReq.collectionId == id) {
    activeReq = HttpRequest();
  }

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: activeReq,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: activeReq.id == appStore.state.activeRequest.id ? s.hasUnsavedChanges : false,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> renameCollection(String id, String newName) async {
  final collections = List<Collection>.from(appStore.state.collections);
  final index = collections.indexWhere((c) => c.id == id);
  if (index == -1) return;

  final updated = collections[index].copyWith(name: newName, updatedAt: DateTime.now());
  collections[index] = updated;
  collections.sort((a, b) => a.name.compareTo(b.name));

  await _storageService.saveCollection(updated);

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> saveActiveRequest({String? collectionId, String? name}) async {
  final state = appStore.state;
  var req = state.activeRequest;
  
  if (collectionId != null || name != null) {
    req = req.copyWith(
      collectionId: collectionId ?? req.collectionId,
      name: name ?? req.name,
    );
  }
  
  req = req.copyWith(updatedAt: DateTime.now());
  
  if (req.collectionId == null) return;

  final collections = List<Collection>.from(state.collections);
  final cIndex = collections.indexWhere((c) => c.id == req.collectionId);
  if (cIndex == -1) return;

  final collection = collections[cIndex];
  final reqs = List<HttpRequest>.from(collection.requests);
  final rIndex = reqs.indexWhere((r) => r.id == req.id);
  
  if (rIndex != -1) {
    reqs[rIndex] = req;
  } else {
    reqs.add(req);
  }

  final updatedCollection = collection.copyWith(requests: reqs, updatedAt: DateTime.now());
  collections[cIndex] = updatedCollection;

  await _storageService.saveCollection(updatedCollection);

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: req,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: false,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> deleteRequest(String collectionId, String requestId) async {
  final state = appStore.state;
  final collections = List<Collection>.from(state.collections);
  final cIndex = collections.indexWhere((c) => c.id == collectionId);
  if (cIndex == -1) return;

  final collection = collections[cIndex];
  final reqs = collection.requests.where((r) => r.id != requestId).toList();
  
  final updatedCollection = collection.copyWith(requests: reqs, updatedAt: DateTime.now());
  collections[cIndex] = updatedCollection;

  await _storageService.saveCollection(updatedCollection);
  
  var activeReq = state.activeRequest;
  if (activeReq.id == requestId) {
    activeReq = HttpRequest();
  }

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: activeReq,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: activeReq.id == state.activeRequest.id ? s.hasUnsavedChanges : false,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> moveRequest(String fromCollectionId, String toCollectionId, String requestId) async {
  if (fromCollectionId == toCollectionId) return;
  
  final state = appStore.state;
  final collections = List<Collection>.from(state.collections);
  
  final fromIndex = collections.indexWhere((c) => c.id == fromCollectionId);
  final toIndex = collections.indexWhere((c) => c.id == toCollectionId);
  if (fromIndex == -1 || toIndex == -1) return;

  final fromCol = collections[fromIndex];
  final toCol = collections[toIndex];
  
  final reqIndex = fromCol.requests.indexWhere((r) => r.id == requestId);
  if (reqIndex == -1) return;
  
  final req = fromCol.requests[reqIndex].copyWith(collectionId: toCollectionId, updatedAt: DateTime.now());
  
  final newFromReqs = List<HttpRequest>.from(fromCol.requests)..removeAt(reqIndex);
  final newToReqs = List<HttpRequest>.from(toCol.requests)..add(req);
  
  collections[fromIndex] = fromCol.copyWith(requests: newFromReqs, updatedAt: DateTime.now());
  collections[toIndex] = toCol.copyWith(requests: newToReqs, updatedAt: DateTime.now());
  
  await _storageService.saveCollection(collections[fromIndex]);
  await _storageService.saveCollection(collections[toIndex]);

  var activeReq = state.activeRequest;
  if (activeReq.id == requestId) {
    activeReq = req;
  }

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: activeReq,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> duplicateRequest(String collectionId, HttpRequest request) async {
  final state = appStore.state;
  final collections = List<Collection>.from(state.collections);
  final cIndex = collections.indexWhere((c) => c.id == collectionId);
  if (cIndex == -1) return;

  final newReq = request.copyWith(
    id: const Uuid().v4(),
    name: '${request.name} Copy',
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  final reqs = List<HttpRequest>.from(collections[cIndex].requests)..add(newReq);
  final updatedCollection = collections[cIndex].copyWith(requests: reqs, updatedAt: DateTime.now());
  collections[cIndex] = updatedCollection;

  await _storageService.saveCollection(updatedCollection);

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

// --- Environment Actions ---
Future<void> setActiveEnvironment(String? id) async {
  await _storageService.saveActiveEnvironmentId(id);
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: s.collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: id,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> createEnvironment(String name) async {
  final env = Environment(name: name);
  await _storageService.saveEnvironment(env);
  final environments = List<Environment>.from(appStore.state.environments)..add(env);
  environments.sort((a, b) => a.name.compareTo(b.name));
  
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: s.collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> updateEnvironment(Environment environment) async {
  await _storageService.saveEnvironment(environment);
  final environments = List<Environment>.from(appStore.state.environments);
  final index = environments.indexWhere((e) => e.id == environment.id);
  if (index != -1) {
    environments[index] = environment;
    appStore.set((s) => (
      picoProbe: s.picoProbe,
      activeRequest: s.activeRequest,
      activeResponse: s.activeResponse,
      isSending: s.isSending,
      collections: s.collections,
      hasUnsavedChanges: s.hasUnsavedChanges,
      environments: environments,
      activeEnvironmentId: s.activeEnvironmentId,
      history: s.history,
      activeHistoryEntry: s.activeHistoryEntry,
    ));
  }
}

Future<void> deleteEnvironment(String id) async {
  await _storageService.deleteEnvironment(id);
  final environments = appStore.state.environments.where((e) => e.id != id).toList();
  var activeId = appStore.state.activeEnvironmentId;
  if (activeId == id) {
    activeId = null;
    await _storageService.saveActiveEnvironmentId(null);
  }
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: s.collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: environments,
    activeEnvironmentId: activeId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}


// --- History Actions ---
void viewHistoryEntry(HistoryEntry entry) {
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: entry.requestSnapshot,
    activeResponse: entry.response,
    isSending: false,
    collections: s.collections,
    hasUnsavedChanges: false,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: entry,
  ));
}

void restoreHistoryEntry(HistoryEntry entry) {
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: entry.requestSnapshot,
    activeResponse: null,
    isSending: false,
    collections: s.collections,
    hasUnsavedChanges: true,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: null,
  ));
}

// --- Import/Export ---
Future<void> exportCollection(Collection collection) async {
  final FileSaveLocation? result = await getSaveLocation(
    suggestedName: '${collection.name.replaceAll(' ', '_')}.json',
  );
  if (result == null) return;
  final file = File(result.path);
  await file.writeAsString(jsonEncode(collection.toJson()));
}

Future<void> importCollection() async {
  const XTypeGroup typeGroup = XTypeGroup(
    label: 'json',
    extensions: <String>['json'],
  );
  final XFile? file = await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);
  if (file == null) return;
  
  try {
    final content = await file.readAsString();
    final decoded = jsonDecode(content);
    if (decoded is! Map<String, dynamic> || !decoded.containsKey('name')) {
      throw const FormatException('Invalid collection file');
    }
    
    var collection = Collection.fromJson(decoded);
    collection = collection.copyWith(id: const Uuid().v4());
    final newRequests = collection.requests.map((r) => r.copyWith(
      id: const Uuid().v4(),
      collectionId: collection.id
    )).toList();
    collection = collection.copyWith(requests: newRequests);
    
    await _storageService.saveCollection(collection);
    
    final collections = List<Collection>.from(appStore.state.collections)..add(collection);
    collections.sort((a, b) => a.name.compareTo(b.name));
    
    appStore.set((s) => (
      picoProbe: s.picoProbe,
      activeRequest: s.activeRequest,
      activeResponse: s.activeResponse,
      isSending: s.isSending,
      collections: collections,
      hasUnsavedChanges: s.hasUnsavedChanges,
      environments: s.environments,
      activeEnvironmentId: s.activeEnvironmentId,
      history: s.history,
      activeHistoryEntry: s.activeHistoryEntry,
    ));
  } catch (e) {
    print('Failed to import collection: $e');
    rethrow;
  }
}

Future<void> saveImportedCollection(Collection collection) async {
  // Ensure requests are properly linked to the collection
  final newRequests = collection.requests.map((r) => r.copyWith(
    collectionId: collection.id
  )).toList();
  final finalCollection = collection.copyWith(requests: newRequests);
  
  await _storageService.saveCollection(finalCollection);
  
  final collections = List<Collection>.from(appStore.state.collections)..add(finalCollection);
  collections.sort((a, b) => a.name.compareTo(b.name));
  
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}

Future<void> refreshOpenApiCollection(String collectionId) async {
  final state = appStore.state;
  final collections = List<Collection>.from(state.collections);
  final index = collections.indexWhere((c) => c.id == collectionId);
  if (index == -1) return;

  final collection = collections[index];
  if (collection.sourceSpecUrl == null) return;

  final service = OpenApiImportService();
  final refreshedCollection = await service.importFromUrl(collection.sourceSpecUrl!);
  
  // Reconcile
  final newRequests = <HttpRequest>[];
  final existingRequests = collection.requests;
  
  for (final refreshedReq in refreshedCollection.requests) {
    if (refreshedReq.sourceOperationId != null) {
      final existing = existingRequests.where((r) => r.sourceOperationId == refreshedReq.sourceOperationId).firstOrNull;
      if (existing != null) {
        // Update in place: url, method. Keep the user's body, headers, name.
        newRequests.add(existing.copyWith(
          url: refreshedReq.url,
          method: refreshedReq.method,
          // We intentionally don't update body/headers to avoid overwriting user edits
          updatedAt: DateTime.now(),
        ));
        continue;
      }
    }
    // New route
    newRequests.add(refreshedReq.copyWith(collectionId: collection.id));
  }
  
  // Add requests that are no longer in the spec, but flag them (e.g. modify name)
  for (final existing in existingRequests) {
    if (existing.sourceOperationId != null) {
      final stillExists = refreshedCollection.requests.any((r) => r.sourceOperationId == existing.sourceOperationId);
      if (!stillExists) {
        // Flag as stale
        if (!existing.name.contains('[STALE]')) {
          newRequests.add(existing.copyWith(name: '[STALE] ${existing.name}'));
        } else {
          newRequests.add(existing);
        }
      }
    } else {
      // User added request manually to the collection, keep it
      newRequests.add(existing);
    }
  }

  final updatedCollection = collection.copyWith(
    requests: newRequests,
    updatedAt: DateTime.now(),
  );

  collections[index] = updatedCollection;
  await _storageService.saveCollection(updatedCollection);

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest, // Ideally we should update active request if it was refreshed, but this is fine for now
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
    history: s.history,
    activeHistoryEntry: s.activeHistoryEntry,
  ));
}
