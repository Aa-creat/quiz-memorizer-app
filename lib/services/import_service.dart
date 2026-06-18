import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;

import '../database/database_paths.dart';
import '../models/library_info.dart';

class ImportService {
  ImportService(this.paths);

  final AppPaths paths;

  Future<LibraryInfo> importFromPath(String sourcePath) async {
    if (kIsWeb) {
      throw StateError('Web 端不支持直接导入本地 .db 文件。');
    }
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw StateError('选择的文件不存在。');
    }
    if (p.extension(sourceFile.path).toLowerCase() != '.db') {
      throw StateError('请选择 SQLite .db 文件。');
    }

    final sourceDbName = p.basename(sourceFile.path);
    final importedPath = await _copyToLibraryDir(sourceFile, sourceDbName);
    return LibraryInfo(
      id: _buildId(sourceDbName, importedPath),
      sourceDbName: sourceDbName,
      importedPath: importedPath,
      originalPath: sourcePath,
      importedAt: DateTime.now().toIso8601String(),
      isActive: true,
    );
  }

  Future<LibraryInfo> importFromBytes({
    required String fileName,
    required List<int> bytes,
  }) async {
    if (p.extension(fileName).toLowerCase() != '.db') {
      throw StateError('请选择 SQLite .db 文件。');
    }
    final sourceDbName = p.basename(fileName);
    final importedPath = kIsWeb
        ? '/$sourceDbName'
        : p.join(
            paths.libraryPath,
            '${DateTime.now().millisecondsSinceEpoch}_$sourceDbName',
          );
    if (!kIsWeb) {
      await File(importedPath).writeAsBytes(bytes, flush: true);
    }
    return LibraryInfo(
      id: _buildId(sourceDbName, importedPath),
      sourceDbName: sourceDbName,
      importedPath: importedPath,
      originalPath: fileName,
      importedAt: DateTime.now().toIso8601String(),
      isActive: true,
      dbBytes: kIsWeb ? bytes : null,
    );
  }

  Future<String> _copyToLibraryDir(File sourceFile, String sourceDbName) async {
    final targetPath = p.join(
      paths.libraryPath,
      '${DateTime.now().millisecondsSinceEpoch}_$sourceDbName',
    );
    final targetFile = File(targetPath);
    await sourceFile.copy(targetFile.path);
    return targetFile.path;
  }

  String _buildId(String sourceDbName, String importedPath) {
    return '$sourceDbName::${p.basename(importedPath)}';
  }
}
