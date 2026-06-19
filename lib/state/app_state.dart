import 'package:pico/pico.dart';
import 'package:uuid/uuid.dart';

import '../models/http_request.dart';
import '../models/http_response.dart';
import '../models/collection.dart';
import '../models/environment.dart';
import '../services/http_service.dart';
import '../services/storage_service.dart';

typedef AppState = ({
  int picoProbe,
  HttpRequest activeRequest,
  HttpResponse? activeResponse,
  bool isSending,
  List<Collection> collections,
  bool hasUnsavedChanges,
  List<Environment> environments,
  String? activeEnvironmentId,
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
));

final _httpService = HttpService();
final _storageService = StorageService();

Future<void> initializeApp() async {
  final collections = await _storageService.loadAllCollections();
  final environments = await _storageService.loadAllEnvironments();
  final activeEnvId = await _storageService.loadActiveEnvironmentId();
  
  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: s.activeResponse,
    isSending: s.isSending,
    collections: collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: environments,
    activeEnvironmentId: activeEnvId,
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
  ));
}

Future<void> sendActiveRequest() async {
  final state = appStore.state;
  final url = state.activeRequest.url.trim();
  
  if (state.isSending) return;
  if (url.isEmpty) return;

  var finalUrl = url;
  if (!finalUrl.startsWith('http://') && !finalUrl.startsWith('https://') && !finalUrl.startsWith('{{')) {
    finalUrl = 'http://\$finalUrl';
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
  ));

  final environment = state.environments.where((e) => e.id == state.activeEnvironmentId).firstOrNull;
  final response = await _httpService.send(appStore.state.activeRequest, environment: environment);

  appStore.set((s) => (
    picoProbe: s.picoProbe,
    activeRequest: s.activeRequest,
    activeResponse: response,
    isSending: false,
    collections: s.collections,
    hasUnsavedChanges: s.hasUnsavedChanges,
    environments: s.environments,
    activeEnvironmentId: s.activeEnvironmentId,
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
  ));
}

Future<void> duplicateRequest(String collectionId, HttpRequest request) async {
  final state = appStore.state;
  final collections = List<Collection>.from(state.collections);
  final cIndex = collections.indexWhere((c) => c.id == collectionId);
  if (cIndex == -1) return;

  final newReq = request.copyWith(
    id: const Uuid().v4(),
    name: '\${request.name} Copy',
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
  ));
}
