import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/collection.dart';
import '../models/environment.dart';
import '../models/history_entry.dart';

class StorageService {
  Future<Directory> _getStorageDir(String subdir) async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory('${supportDir.path}/hitch/$subdir');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _getSettingsFile() async {
    final supportDir = await getApplicationSupportDirectory();
    return File('${supportDir.path}/hitch/settings.json');
  }

  // --- Collections ---
  Future<List<Collection>> loadAllCollections() async {
    final dir = await _getStorageDir('collections');
    final List<Collection> collections = [];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          collections.add(Collection.fromJson(jsonDecode(content)));
        } catch (e) {
          print('Failed to load collection ${entity.path}: $e');
        }
      }
    }
    collections.sort((a, b) => a.name.compareTo(b.name));
    return collections;
  }

  Future<void> saveCollection(Collection collection) async {
    final dir = await _getStorageDir('collections');
    await File('${dir.path}/${collection.id}.json').writeAsString(jsonEncode(collection.toJson()));
  }

  Future<void> deleteCollection(String id) async {
    final dir = await _getStorageDir('collections');
    final file = File('${dir.path}/$id.json');
    if (await file.exists()) await file.delete();
  }

  // --- Environments ---
  Future<List<Environment>> loadAllEnvironments() async {
    final dir = await _getStorageDir('environments');
    final List<Environment> environments = [];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          environments.add(Environment.fromJson(jsonDecode(content)));
        } catch (e) {
          print('Failed to load environment ${entity.path}: $e');
        }
      }
    }
    environments.sort((a, b) => a.name.compareTo(b.name));
    return environments;
  }

  Future<void> saveEnvironment(Environment environment) async {
    final dir = await _getStorageDir('environments');
    await File('${dir.path}/${environment.id}.json').writeAsString(jsonEncode(environment.toJson()));
  }

  Future<void> deleteEnvironment(String id) async {
    final dir = await _getStorageDir('environments');
    final file = File('${dir.path}/$id.json');
    if (await file.exists()) await file.delete();
  }

  // --- Settings ---
  Future<String?> loadActiveEnvironmentId() async {
    final file = await _getSettingsFile();
    if (await file.exists()) {
      try {
        final content = await file.readAsString();
        final map = jsonDecode(content) as Map<String, dynamic>;
        return map['activeEnvironmentId'] as String?;
      } catch (_) {}
    }
    return null;
  }

  Future<void> saveActiveEnvironmentId(String? id) async {
    final file = await _getSettingsFile();
    if (id == null) {
      if (await file.exists()) await file.delete();
      return;
    }
    await file.writeAsString(jsonEncode({'activeEnvironmentId': id}));
  }

  // --- History ---
  Future<File> _getHistoryFile() async {
    final supportDir = await getApplicationSupportDirectory();
    return File('${supportDir.path}/hitch/history.json');
  }

  Future<List<HistoryEntry>> loadHistory() async {
    final file = await _getHistoryFile();
    if (!await file.exists()) return [];
    try {
      final content = await file.readAsString();
      final List<dynamic> list = jsonDecode(content);
      return list.map((e) => HistoryEntry.fromJson(e)).toList();
    } catch (e) {
      print('Failed to load history: $e');
      return [];
    }
  }

  Future<void> saveHistory(List<HistoryEntry> history) async {
    final file = await _getHistoryFile();
    final capped = history.take(200).toList();
    await file.writeAsString(jsonEncode(capped.map((e) => e.toJson()).toList()));
  }
}
