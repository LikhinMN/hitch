import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/collection.dart';

class StorageService {
  Future<Directory> _getStorageDir() async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory('\${supportDir.path}/hitch/collections');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<Collection>> loadAllCollections() async {
    final dir = await _getStorageDir();
    final List<Collection> collections = [];

    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          final jsonMap = jsonDecode(content) as Map<String, dynamic>;
          collections.add(Collection.fromJson(jsonMap));
        } catch (e) {
          print('Failed to load collection \${entity.path}: \$e');
          // Skip corrupt file gracefully
        }
      }
    }
    
    collections.sort((a, b) => a.name.compareTo(b.name));
    return collections;
  }

  Future<void> saveCollection(Collection collection) async {
    final dir = await _getStorageDir();
    final file = File('\${dir.path}/\${collection.id}.json');
    final jsonStr = jsonEncode(collection.toJson());
    await file.writeAsString(jsonStr);
  }

  Future<void> deleteCollection(String id) async {
    final dir = await _getStorageDir();
    final file = File('\${dir.path}/\$id.json');
    if (await file.exists()) {
      await file.delete();
    }
  }
}
