import 'dart:typed_data';

import 'package:sqlite3/wasm.dart';
import 'package:typed_data/typed_buffers.dart';

import '../models/question_card.dart';
import '../utils/sqlite_identifier_utils.dart';

class QuestionDbReaderWeb {
  static List<String> listQuestionTables(CommonDatabase db) {
    final rows = db.select(
      "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
    );
    return rows
        .map((row) => row['name'] as String? ?? '')
        .where((name) => !isSystemTableName(name))
        .toList();
  }

  static List<QuestionCard> readAllQuestions({
    required String libraryId,
    required CommonDatabase db,
  }) {
    final tableNames = listQuestionTables(db);
    final cards = <QuestionCard>[];

    for (final tableName in tableNames) {
      final columns = _readColumnNames(db, tableName);
      if (!_hasRequiredColumns(columns)) {
        continue;
      }

      String? questionColumn;
      for (final key in QuestionCard.noKeys) {
        if (columns.contains(key)) {
          questionColumn = key;
          break;
        }
      }

      final orderBy = questionColumn == null
          ? 'rowid ASC'
          : '${quoteSqlIdentifier(questionColumn)} ASC, rowid ASC';
      final quotedCols = ['rowid', ...columns.map(quoteSqlIdentifier)].join(', ');
      final rows = db.select(
        'SELECT $quotedCols FROM ${quoteSqlIdentifier(tableName)} ORDER BY $orderBy',
      );

      for (final row in rows) {
        final card = QuestionCard.fromRow(
          libraryId: libraryId,
          sourceDbPath: '',
          tableName: tableName,
          row: row,
        );
        if (card.stem.trim().isEmpty || card.answer.trim().isEmpty) {
          continue;
        }
        cards.add(card);
      }
    }

    return cards;
  }

  static int _vfsCounter = 0;

  static T withDbFromBytes<T>(
    WasmSqlite3 sqlite3,
    Uint8List bytes,
    String dbName,
    T Function(CommonDatabase db) action,
  ) {
    _vfsCounter++;
    final vfsName = 'db-vfs-$_vfsCounter';
    final safePath = '/_db_$_vfsCounter.sqlite3';
    final vfs = InMemoryFileSystem(name: vfsName);
    vfs.fileData[safePath] = Uint8Buffer()..addAll(bytes);
    sqlite3.registerVirtualFileSystem(vfs, makeDefault: false);
    final db = sqlite3.open(safePath, vfs: vfsName, mode: OpenMode.readOnly);
    try {
      return action(db);
    } finally {
      db.close();
      sqlite3.unregisterVirtualFileSystem(vfs);
    }
  }

  static CommonDatabase openDbFromBytes(
    WasmSqlite3 sqlite3,
    Uint8List bytes,
    String dbName,
  ) {
    _vfsCounter++;
    final vfsName = 'db-vfs-$_vfsCounter';
    final safePath = '/_db_$_vfsCounter.sqlite3';
    final vfs = InMemoryFileSystem(name: vfsName);
    vfs.fileData[safePath] = Uint8Buffer()..addAll(bytes);
    sqlite3.registerVirtualFileSystem(vfs, makeDefault: false);
    return sqlite3.open(safePath, vfs: vfsName, mode: OpenMode.readOnly);
  }

  static List<String> _readColumnNames(CommonDatabase db, String tableName) {
    final rows = db.select(
      'PRAGMA table_info(${quoteSqlIdentifier(tableName)})',
    );
    return rows
        .map((row) => row['name'] as String? ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
  }

  static bool _hasRequiredColumns(List<String> columns) {
    final set = columns.toSet();
    final hasStem = QuestionCard.stemKeys.any((key) => set.contains(key));
    final hasAnswer = QuestionCard.answerKeys.any((key) => set.contains(key));
    return hasStem && hasAnswer;
  }

}
