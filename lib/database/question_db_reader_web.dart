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
    required String sourceDbName,
    required CommonDatabase db,
  }) {
    final tableNames = listQuestionTables(db);
    final cards = <QuestionCard>[];

    for (final tableName in tableNames) {
      final columns = _readColumnNames(db, tableName);
      if (!_hasRequiredColumns(columns)) {
        continue;
      }

      final orderBy = columns.contains('题号')
          ? '"题号" ASC, rowid ASC'
          : 'rowid ASC';
      final quotedCols = ['rowid', ...columns.map(quoteSqlIdentifier)].join(', ');
      final rows = db.select(
        'SELECT $quotedCols FROM ${quoteSqlIdentifier(tableName)} ORDER BY $orderBy',
      );

      for (final row in rows) {
        final card = _rowToCard(
          sourceDbName: sourceDbName,
          tableName: tableName,
          row: row,
          columns: columns,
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
    return set.contains('题干') && set.contains('答案');
  }

  static QuestionCard _rowToCard({
    required String sourceDbName,
    required String tableName,
    required Row row,
    required List<String> columns,
  }) {
    String val(String key) {
      final v = row[key] as Object?;
      if (v == null) return '';
      final s = v.toString().trim();
      return s;
    }

    final questionNoText = val('题号');
    return QuestionCard(
      sourceDbName: sourceDbName,
      sourceDbPath: '',
      tableName: tableName,
      rowId: (row['rowid'] as int?) ?? 0,
      chapter: val('章节'),
      questionNo: int.tryParse(questionNoText),
      questionType: val('题型'),
      stem: val('题干'),
      optionA: val('A'),
      optionB: val('B'),
      optionC: val('C'),
      optionD: val('D'),
      answer: val('答案'),
      source: val('出处'),
      analysis: val('解析'),
    );
  }
}
