import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:local_study_cards/database/database_paths.dart';
import 'package:local_study_cards/database/progress_db.dart';
import 'package:local_study_cards/models/answer_history.dart';
import 'package:local_study_cards/services/app_store.dart';
import 'package:local_study_cards/utils/sqlite_identifier_utils.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('ProgressDb.deleteAllForLibrary', () {
    test('escapes SQL LIKE wildcards % and _ in libraryId', () async {
      final tempDir = await Directory.systemTemp.createTemp('progress_db_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final db = await ProgressDb.open(p.join(tempDir.path, 'progress.db'));
      addTearDown(() async => db.close());

      const targetLib = r'lib_a%b\c';
      const otherLib1 = 'libXaXbXc';
      const otherLib2 = r'lib_a123b\c';

      await db.saveAnswerHistory(const AnswerHistory(
        questionKey: '$targetLib::t1::1',
        selectedAnswer: 'A',
        isCorrect: true,
        algorithm: 'sm2',
        answeredAt: '2026-01-01T00:00:00Z',
      ));
      await db.saveAnswerHistory(const AnswerHistory(
        questionKey: '$otherLib1::t1::1',
        selectedAnswer: 'B',
        isCorrect: false,
        algorithm: 'sm2',
        answeredAt: '2026-01-01T00:00:00Z',
      ));
      await db.saveAnswerHistory(const AnswerHistory(
        questionKey: '$otherLib2::t1::1',
        selectedAnswer: 'C',
        isCorrect: true,
        algorithm: 'sm2',
        answeredAt: '2026-01-01T00:00:00Z',
      ));

      await db.deleteAllForLibrary(targetLib);

      expect(await db.getAnswerHistory('$targetLib::t1::1'), isEmpty);
      expect(await db.getAnswerHistory('$otherLib1::t1::1'), hasLength(1));
      expect(await db.getAnswerHistory('$otherLib2::t1::1'), hasLength(1));
    });
  });

  group('AppStore.deleteLibrary', () {
    test('removes metadata, deletes copied .db file, and promotes next library', () async {
      final rootDir = await Directory.systemTemp.createTemp('app_store_test_');
      addTearDown(() async {
        if (await rootDir.exists()) {
          await rootDir.delete(recursive: true);
        }
      });

      final libDir = Directory(p.join(rootDir.path, 'libraries'));
      await libDir.create(recursive: true);

      final paths = AppPaths(
        rootPath: rootDir.path,
        libraryPath: libDir.path,
        settingsPath: p.join(rootDir.path, 'settings.json'),
        librariesPath: p.join(rootDir.path, 'libraries.json'),
        progressDbPath: p.join(rootDir.path, 'progress.db'),
      );

      final source1 = File(p.join(rootDir.path, 'first.db'));
      final source2 = File(p.join(rootDir.path, 'second.db'));
      await source1.writeAsBytes([1, 2, 3]);
      await source2.writeAsBytes([4, 5, 6]);

      final store = await AppStore.create(paths);
      await store.importLibraryFromPath(source1.path);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await store.importLibraryFromPath(source2.path);

      expect(store.libraries, hasLength(2));
      final lib1 = store.libraries[0];
      final lib2 = store.libraries[1];
      await store.setActiveLibrary(lib1.id);

      expect(await File(lib1.importedPath).exists(), isTrue);
      expect(await File(lib2.importedPath).exists(), isTrue);

      await store.deleteLibrary(lib1.id);

      expect(store.libraries, hasLength(1));
      expect(store.libraries.single.id, lib2.id);
      expect(store.libraries.single.isActive, isTrue);
      expect(await File(lib1.importedPath).exists(), isFalse);
      expect(await File(lib2.importedPath).exists(), isTrue);
    });
  });

  group('sqlite_identifier_utils', () {
    test('quotes identifiers containing double quotes safely', () {
      expect(quoteSqlIdentifier('ch"1'), '"ch""1"');
      expect(isSystemTableName('sqlite_sequence'), isTrue);
      expect(isSystemTableName('android_metadata'), isTrue);
      expect(isSystemTableName('chapter_1'), isFalse);
    });
  });
}
