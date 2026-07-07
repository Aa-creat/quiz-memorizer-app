import 'package:sqflite/sqflite.dart';

import '../models/answer_history.dart';
import '../models/study_progress.dart';

class ProgressDb {
  ProgressDb._(this._db);

  final Database _db;

  // 版本号说明：
  // v1: 初始版本
  // v2: 增加 ease_factor, interval, consecutive_correct, last_selected_answer 及 answer_history 表
  // v3: 强制性 Schema 校验，确保 V2 字段在所有情况下都存在
  static const int _schemaVersion = 3;

  static Future<ProgressDb> open(String path) async {
    final db = await openDatabase(
      path,
      version: _schemaVersion,
      onCreate: (database, version) async {
        // 核心修复：onCreate 应该直接创建包含所有最新字段的表
        await _createSchemaV3Full(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await _upgradeToV3(database);
        }
      },
    );
    return ProgressDb._(db);
  }

  /// 创建 V3 版本的完整表结构（适用于新安装用户）
  static Future<void> _createSchemaV3Full(Database db) async {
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
  updated_at TEXT NOT NULL,
  ease_factor REAL NOT NULL DEFAULT 2.5,
  interval INTEGER NOT NULL DEFAULT 0,
  consecutive_correct INTEGER NOT NULL DEFAULT 0,
  last_selected_answer TEXT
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

    // 创建历史记录表
    await _createAnswerHistoryTable(db);
  }

  /// 升级逻辑（适用于从旧版本升级的用户）
  static Future<void> _upgradeToV3(Database db) async {
    // 检查列是否存在（防御性编程）
    final columns = await db.rawQuery('PRAGMA table_info(study_progress)');
    final columnNames = columns.map((e) => e['name'] as String).toSet();

    if (!columnNames.contains('ease_factor')) {
      await db.execute('ALTER TABLE study_progress ADD COLUMN ease_factor REAL NOT NULL DEFAULT 2.5');
    }
    if (!columnNames.contains('interval')) {
      await db.execute('ALTER TABLE study_progress ADD COLUMN interval INTEGER NOT NULL DEFAULT 0');
    }
    if (!columnNames.contains('consecutive_correct')) {
      await db.execute('ALTER TABLE study_progress ADD COLUMN consecutive_correct INTEGER NOT NULL DEFAULT 0');
    }
    if (!columnNames.contains('last_selected_answer')) {
      await db.execute('ALTER TABLE study_progress ADD COLUMN last_selected_answer TEXT');
    }

    await _createAnswerHistoryTable(db);
  }

  static Future<void> _createAnswerHistoryTable(Database db) async {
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

  Future<void> close() async {
    await _db.close();
  }

  bool get isOpen => _db.isOpen;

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

  Future<Map<String, StudyProgress>> getProgressMap(String libraryId) async {
    final rows = await _db.query(
      'study_progress',
      where: 'source_db_name = ?',
      whereArgs: [libraryId],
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

  Future<void> deleteAllForLibrary(String libraryId) async {
    await _db.delete(
      'study_progress',
      where: 'source_db_name = ?',
      whereArgs: [libraryId],
    );
    await _db.delete(
      'answer_history',
      where: 'question_key LIKE ?',
      whereArgs: ['$libraryId::%'],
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

  Future<List<StudyProgress>> listByLibrary(String libraryId) async {
    final rows = await _db.query(
      'study_progress',
      where: 'source_db_name = ?',
      whereArgs: [libraryId],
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

  Future<void> deleteAnswerHistoryByLibrary(String libraryId) async {
    await _db.delete(
      'answer_history',
      where: 'question_key LIKE ?',
      whereArgs: ['$libraryId::%'],
    );
  }
}
