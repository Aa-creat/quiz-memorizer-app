
import 'package:sqflite/sqflite.dart';

import '../models/question_card.dart';
import '../utils/sqlite_identifier_utils.dart';

class QuestionDbReader {
  Future<List<String>> listQuestionTables(String dbPath) async {
    final db = await openDatabase(dbPath, readOnly: true);
    try {
      final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
      );
      return rows
          .map((row) => row['name']?.toString() ?? '')
          .where((name) => !isSystemTableName(name))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<List<QuestionCard>> readAllQuestions(String dbPath, {required String libraryId}) async {
    final db = await openDatabase(dbPath, readOnly: true);
    try {
      final tableNames = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
      );
      final cards = <QuestionCard>[];

      for (final tableRow in tableNames) {
        final tableName = tableRow['name']?.toString() ?? '';
        if (isSystemTableName(tableName)) {
          continue;
        }

        final columns = await _readColumnNames(db, tableName);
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
        final selectColumns = <String>[
          'rowid',
          ...columns.map(quoteSqlIdentifier),
        ].join(', ');
        final rows = await db.rawQuery(
          'SELECT $selectColumns FROM ${quoteSqlIdentifier(tableName)} ORDER BY $orderBy',
        );

        for (final row in rows) {
          final card = QuestionCard.fromRow(
            libraryId: libraryId,
            sourceDbPath: dbPath,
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
    } finally {
      await db.close();
    }
  }

  Future<List<String>> _readColumnNames(Database db, String tableName) async {
    final rows = await db.rawQuery(
      'PRAGMA table_info(${quoteSqlIdentifier(tableName)})',
    );
    return rows.map((row) => row['name']?.toString() ?? '').where((name) => name.isNotEmpty).toList();
  }

  bool _hasRequiredColumns(List<String> columns) {
    final set = columns.toSet();
    final hasStem = QuestionCard.stemKeys.any((key) => set.contains(key));
    final hasAnswer = QuestionCard.answerKeys.any((key) => set.contains(key));
    return hasStem && hasAnswer;
  }
}
