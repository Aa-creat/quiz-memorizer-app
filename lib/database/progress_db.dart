import 'package:sqflite/sqflite.dart';

import '../models/answer_history.dart';
import '../models/study_progress.dart';

class ProgressDb {
  ProgressDb._(this._db);

  final Database _db;

  static const int _schemaVersion = 2;

  static Future<ProgressDb> open(String path) async {
    final db = await openDatabase(
      path,
      version: _schemaVersion,
      onCreate: (database, version) async {
        await _createSchemaV1(database);
        await _createSchemaV2(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _upgradeToV2(database);
        }
      },
    );
    return ProgressDb._(db);
  }

  static Future<void> _createSchemaV1(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS study_progress (
  question_key TEXT PRIMARY KEY,
  source_db_name TEXT NOT NULL,
  table_name TEXT NOT NULL,
  question_no INTEGER,
  row_id INTEGER NOT NULL,
  status TEXT NOT NULL DEFAULT 'new',
  level INTEGER NOT NULL DEFAULT 0,
  review_count INTEGER NOT NULL DEFAULT 0,
  wrong_count INTEGER NOT NULL DEFAULT 0,
  right_count INTEGER NOT NULL DEFAULT 0,
  last_review_time TEXT,
  next_review_time TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_study_progress_source ON study_progress(source_db_name)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_study_progress_next_review ON study_progress(next_review_time)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_study_progress_wrong ON study_progress(source_db_name, wrong_count)',
    );
  }

  static Future<void> _createSchemaV2(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS answer_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  question_key TEXT NOT NULL,
  selected_answer TEXT NOT NULL,
  is_correct INTEGER NOT NULL,
  algorithm TEXT NOT NULL DEFAULT 'sm2',
  answered_at TEXT NOT NULL
);
''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_answer_history_qkey ON answer_history(question_key)',
    );
  }

  static Future<void> _upgradeToV2(Database db) async {
    await db.execute('ALTER TABLE study_progress ADD COLUMN ease_factor REAL NOT NULL DEFAULT 2.5');
    await db.execute('ALTER TABLE study_progress ADD COLUMN interval INTEGER NOT NULL DEFAULT 0');
    await db.execute('ALTER TABLE study_progress ADD COLUMN consecutive_correct INTEGER NOT NULL DEFAULT 0');
    await db.execute('ALTER TABLE study_progress ADD COLUMN last_selected_answer TEXT');
    await _createSchemaV2(db);
  }

  Future<void> close() async {
    await _db.close();
  }

  Future<StudyProgress?> getProgress(String questionKey) async {
    final rows = await _db.query(
      'study_progress',
      where: 'question_key = ?',
      whereArgs: [questionKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return StudyProgress.fromMap(rows.first);
  }

  Future<Map<String, StudyProgress>> getProgressMap(String sourceDbName) async {
    final rows = await _db.query(
      'study_progress',
      where: 'source_db_name = ?',
      whereArgs: [sourceDbName],
    );
    final map = <String, StudyProgress>{};
    for (final row in rows) {
      final progress = StudyProgress.fromMap(row);
      map[progress.questionKey] = progress;
    }
    return map;
  }

  Future<void> saveProgress(StudyProgress progress) async {
    await _db.insert(
      'study_progress',
      progress.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteAllForLibrary(String sourceDbName) async {
    await _db.delete(
      'study_progress',
      where: 'source_db_name = ?',
      whereArgs: [sourceDbName],
    );
    await _db.delete(
      'answer_history',
      where: 'question_key LIKE ?',
      whereArgs: ['$sourceDbName::%'],
    );
  }

  Future<void> deleteByKeys(Iterable<String> keys) async {
    final batch = _db.batch();
    for (final key in keys) {
      batch.delete(
        'study_progress',
        where: 'question_key = ?',
        whereArgs: [key],
      );
      batch.delete(
        'answer_history',
        where: 'question_key = ?',
        whereArgs: [key],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<StudyProgress>> listByLibrary(String sourceDbName) async {
    final rows = await _db.query(
      'study_progress',
      where: 'source_db_name = ?',
      whereArgs: [sourceDbName],
      orderBy: 'updated_at DESC',
    );
    return rows.map(StudyProgress.fromMap).toList();
  }

  Future<void> saveAnswerHistory(AnswerHistory record) async {
    await _db.insert('answer_history', record.toMap());
  }

  Future<List<AnswerHistory>> getAnswerHistory(String questionKey) async {
    final rows = await _db.query(
      'answer_history',
      where: 'question_key = ?',
      whereArgs: [questionKey],
      orderBy: 'answered_at DESC',
    );
    return rows.map(AnswerHistory.fromMap).toList();
  }

  Future<void> deleteAnswerHistoryByLibrary(String sourceDbName) async {
    await _db.delete(
      'answer_history',
      where: 'question_key LIKE ?',
      whereArgs: ['$sourceDbName::%'],
    );
  }
}
