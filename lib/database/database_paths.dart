import 'dart:io' show Directory;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AppPaths {
  const AppPaths({
    required this.rootPath,
    required this.libraryPath,
    required this.settingsPath,
    required this.librariesPath,
    required this.progressDbPath,
  });

  final String rootPath;
  final String libraryPath;
  final String settingsPath;
  final String librariesPath;
  final String progressDbPath;

  static Future<AppPaths> create() async {
    if (kIsWeb) {
      return const AppPaths(
        rootPath: '/local_study_cards',
        libraryPath: '/local_study_cards/libraries',
        settingsPath: '/local_study_cards/settings.json',
        librariesPath: '/local_study_cards/libraries.json',
        progressDbPath: '/local_study_cards/study_progress.db',
      );
    }

    final supportDir = await getApplicationSupportDirectory();
    final rootPath = p.join(supportDir.path, 'local_study_cards');
    final libraryPath = p.join(rootPath, 'libraries');
    final rootDir = Directory(rootPath);
    final libDir = Directory(libraryPath);
    if (!await rootDir.exists()) {
      await rootDir.create(recursive: true);
    }
    if (!await libDir.exists()) {
      await libDir.create(recursive: true);
    }

    return AppPaths(
      rootPath: rootPath,
      libraryPath: libraryPath,
      settingsPath: p.join(rootPath, 'settings.json'),
      librariesPath: p.join(rootPath, 'libraries.json'),
      progressDbPath: p.join(rootPath, 'study_progress.db'),
    );
  }
}
