import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../database/database_paths.dart';
import '../database/web_storage_api.dart';
import '../models/app_settings.dart';
import '../models/library_info.dart';
import 'import_service.dart';

class AppStore extends ChangeNotifier {
  AppStore._({
    required this.paths,
    required AppSettings settings,
    required List<LibraryInfo> libraries,
  })  : _settings = settings,
        _libraries = libraries,
        _importService = ImportService(paths);

  final AppPaths paths;
  final ImportService _importService;
  AppSettings _settings;
  List<LibraryInfo> _libraries;

  AppSettings get settings => _settings;
  List<LibraryInfo> get libraries => List<LibraryInfo>.unmodifiable(_libraries);

  LibraryInfo? get activeLibrary {
    try {
      return _libraries.firstWhere((l) => l.isActive);
    } catch (_) {
      return _libraries.isNotEmpty ? _libraries.first : null;
    }
  }

  static Future<AppStore> create(AppPaths paths) async {
    if (kIsWeb) {
      await WebStorage.instance.init();
    }
    final settings = await _loadSettings(paths.settingsPath);
    final libraries = await _loadLibraries(paths.librariesPath);
    return AppStore._(
      paths: paths,
      settings: settings,
      libraries: libraries,
    );
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    _settings = newSettings;
    notifyListeners();
    await _saveSettings(paths.settingsPath, newSettings);
  }

  Future<void> importLibraryFromPath(String sourcePath) async {
    final info = await _importService.importFromPath(sourcePath);
    _libraries = [..._libraries, info];
    notifyListeners();
    await _saveLibraries(paths.librariesPath, _libraries);
  }

  Future<void> importLibraryFromBytes({
    required String fileName,
    required List<int> bytes,
  }) async {
    final info = await _importService.importFromBytes(fileName: fileName, bytes: bytes);
    _libraries = [..._libraries, info];
    notifyListeners();
    await _saveLibraries(paths.librariesPath, _libraries);
  }

  Future<void> setActiveLibrary(String id) async {
    _libraries = _libraries.map((l) => l.copyWith(isActive: l.id == id)).toList();
    notifyListeners();
    await _saveLibraries(paths.librariesPath, _libraries);
  }

  Future<void> deleteLibrary(String id) async {
    final removed = _libraries.where((l) => l.id == id).toList();
    if (removed.isEmpty) return;

    var remaining = _libraries.where((l) => l.id != id).toList();
    if (removed.any((l) => l.isActive) &&
        remaining.isNotEmpty &&
        !remaining.any((l) => l.isActive)) {
      remaining = [
        remaining.first.copyWith(isActive: true),
        ...remaining.skip(1),
      ];
    }

    _libraries = remaining;
    notifyListeners();
    await _saveLibraries(paths.librariesPath, _libraries);

    if (!kIsWeb) {
      final libDirCanonical = p.canonicalize(paths.libraryPath);
      for (final lib in removed) {
        try {
          final filePath = p.canonicalize(lib.importedPath);
          if (p.isWithin(libDirCanonical, filePath)) {
            final file = File(filePath);
            if (await file.exists()) {
              await file.delete();
            }
          }
        } catch (_) {}
      }
    }
  }

  /// 强制通知监听器数据已变更（用于同步练习进度到首页统计）
  void notifyProgressChanged() {
    notifyListeners();
  }

  static Future<AppSettings> _loadSettings(String path) async {
    if (kIsWeb) {
      final map = await WebStorage.instance.getJson<Map<String, dynamic>>('settings');
      if (map != null) {
        return AppSettings.fromMap(Map<String, Object?>.from(map));
      }
      return AppSettings.defaults();
    }
    final file = File(path);
    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        final map = json.decode(content) as Map<String, Object?>;
        return AppSettings.fromMap(map);
      }
    } catch (_) {}
    return AppSettings.defaults();
  }

  static Future<void> _saveSettings(String path, AppSettings settings) async {
    if (kIsWeb) {
      await WebStorage.instance.setJson('settings', settings.toMap());
      return;
    }
    await File(path).writeAsString(json.encode(settings.toMap()));
  }

  static Future<List<LibraryInfo>> _loadLibraries(String path) async {
    if (kIsWeb) {
      final list = await WebStorage.instance.getJson<List<dynamic>>('libraries');
      if (list == null) {
        return [];
      }
      final libraries = list
          .map((e) => LibraryInfo.fromMap(Map<String, Object?>.from(e as Map)))
          .toList();
      final hydrated = <LibraryInfo>[];
      for (final library in libraries) {
        final bytes = await WebStorage.instance.getBinary(_libraryBytesKey(library.id));
        hydrated.add(library.copyWith(dbBytes: bytes));
      }
      return hydrated;
    }
    final file = File(path);
    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        final list = json.decode(content) as List<dynamic>;
        return list.map((e) => LibraryInfo.fromMap(e as Map<String, Object?>)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<void> _saveLibraries(String path, List<LibraryInfo> libraries) async {
    if (kIsWeb) {
      final currentIds = libraries.map((library) => library.id).toSet();
      final previous = await WebStorage.instance.getJson<List<dynamic>>('libraries');
      if (previous != null) {
        final previousIds = previous
            .map((e) => LibraryInfo.fromMap(Map<String, Object?>.from(e as Map)).id)
            .toSet();
        for (final removedId in previousIds.difference(currentIds)) {
          await WebStorage.instance.removeItem(_libraryBytesKey(removedId));
        }
      }

      await WebStorage.instance.setJson(
        'libraries',
        libraries.map((library) => library.toMap()).toList(),
      );
      for (final library in libraries) {
        final bytes = library.dbBytes;
        if (bytes != null) {
          await WebStorage.instance.setBinary(
            _libraryBytesKey(library.id),
            Uint8List.fromList(bytes),
          );
        }
      }
      return;
    }
    final list = libraries.map((l) => l.toMap()).toList();
    await File(path).writeAsString(json.encode(list));
  }

  static String _libraryBytesKey(String libraryId) => 'library_bytes::$libraryId';
}
