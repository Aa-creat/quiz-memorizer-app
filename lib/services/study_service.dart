import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;

import '../database/database_paths.dart';
import '../database/progress_db.dart';
import '../database/question_db_reader.dart';

// Conditional web imports (stubs used on native, real impl on web)
import '../database/progress_db_stub.dart'
  if (dart.library.html) '../database/progress_db_web.dart';
import '../database/question_db_reader_stub.dart'
  if (dart.library.html) '../database/question_db_reader_web.dart';
import '../models/app_settings.dart';
import '../models/answer_history.dart';
import '../models/chapter_summary.dart';
import '../models/deck_request.dart';
import '../models/library_info.dart';
import '../models/question_card.dart';
import '../models/study_progress.dart';
import '../models/study_stats.dart';
import '../utils/date_time_utils.dart';
import 'forgetting_curve.dart';
import 'import_service.dart';
import 'stats_service.dart';

class StudyService {
  StudyService(this.paths)
      : _importService = ImportService(paths),
        _reader = QuestionDbReader();

  final AppPaths paths;
  final ImportService _importService;
  final QuestionDbReader _reader;

  // Native backend
  ProgressDb? _progressDb;
  final Map<String, Future<List<QuestionCard>>> _cardCache = {};

  // Web backend
  dynamic _webSqlite3;
  ProgressDbWeb? _webProgressDb;
  final Map<String, List<QuestionCard>> _webCardCache = {};

  Future<ProgressDb> get _nativeDb async {
    _progressDb ??= await ProgressDb.open(paths.progressDbPath);
    return _progressDb!;
  }

  Future<ProgressDbWeb> get _webDb async {
    _webProgressDb ??= await _initWebDb();
    return _webProgressDb!;
  }

  Future<ProgressDbWeb> _initWebDb() async {
    return ProgressDbWeb.create(null);
  }

  dynamic _getWebSqlite3() {
    if (_webSqlite3 == null) {
      throw StateError('请在 main() 中调用 initWebSqlite3() 初始化 Web SQLite。');
    }
    return _webSqlite3!;
  }

  void setWebSqlite3(Object sqlite3) {
    _webSqlite3 = sqlite3;
  }

  Future<void> dispose() async {
    await _progressDb?.close();
    _webProgressDb?.close();
  }

  Future<LibraryInfo> importLibraryFromPath(String sourcePath) async {
    return _importService.importFromPath(sourcePath);
  }

  Future<LibraryInfo> importLibraryFromBytes({
    required String fileName,
    required List<int> bytes,
  }) async {
    if (kIsWeb) {
      final info = LibraryInfo(
        id: 'web_${DateTime.now().millisecondsSinceEpoch}_$fileName',
        sourceDbName: fileName,
        importedPath: fileName,
        originalPath: fileName,
        importedAt: DateTime.now().toIso8601String(),
        isActive: true,
        dbBytes: bytes,
      );
      // Pre-cache cards immediately
      final cards = _loadCardsWeb(fileName, Uint8List.fromList(bytes));
      _webCardCache[fileName] = cards;
      return info;
    }
    return _importService.importFromBytes(fileName: fileName, bytes: bytes);
  }

  Future<List<QuestionCard>> _loadCards(LibraryInfo library) async {
    if (kIsWeb) {
      final key = library.sourceDbName;
      if (_webCardCache.containsKey(key)) {
        return _webCardCache[key]!;
      }
      if (library.dbBytes == null) {
        throw StateError('Web 端缺少 .db 文件数据，请重新导入。');
      }
      final cards = _loadCardsWeb(library.sourceDbName, Uint8List.fromList(library.dbBytes!));
      _webCardCache[key] = cards;
      return cards;
    }
    return _cardCache[library.importedPath] ??= _reader.readAllQuestions(library.importedPath);
  }

  List<QuestionCard> _loadCardsWeb(String dbName, Uint8List bytes) {
    final sqlite3 = _getWebSqlite3();
    final db = QuestionDbReaderWeb.openDbFromBytes(sqlite3, bytes, '/$dbName');
    try {
      return QuestionDbReaderWeb.readAllQuestions(sourceDbName: dbName, db: db);
    } finally {
      db.close();
    }
  }

  Future<Map<String, StudyProgress>> loadProgress(LibraryInfo library) async {
    if (kIsWeb) {
      return (await _webDb).getProgressMap(library.sourceDbName);
    }
    return (await _nativeDb).getProgressMap(library.sourceDbName);
  }

  Future<List<String>> loadTableNames(LibraryInfo library) async {
    if (kIsWeb) {
      final cards = await _loadCards(library);
      final tables = cards.map((c) => c.tableName).toSet().toList();
      tables.sort();
      return tables;
    }
    return _reader.listQuestionTables(library.importedPath);
  }

  Future<StudyStats> loadStats(LibraryInfo library) async {
    final cards = await _loadCards(library);
    final progress = await loadProgress(library);
    return StatsService.buildStats(cards: cards, progress: progress);
  }

  Future<List<ChapterSummary>> loadChapterSummaries(LibraryInfo library) async {
    final cards = await _loadCards(library);
    final progress = await loadProgress(library);
    return StatsService.buildChapterSummaries(cards: cards, progress: progress);
  }

  Future<List<QuestionCard>> loadDeck({
    required LibraryInfo library,
    required DeckRequest request,
    required AppSettings settings,
  }) async {
    final cards = await _loadCards(library);
    final progress = await loadProgress(library);
    final deck = StatsService.buildDeck(
      request: request,
      cards: cards,
      progress: progress,
      settings: settings,
    );
    if (request.mode == DeckMode.search && request.query != null && request.query!.trim().isNotEmpty) {
      return deck;
    }
    return deck;
  }

  Future<StudyProgress> submitAnswer({
    required LibraryInfo library,
    required QuestionCard card,
    required String selectedAnswer,
    required bool isCorrect,
    required AppSettings settings,
  }) async {
    final now = nowIso();
    final current = kIsWeb
        ? await (await _webDb).getProgress(card.uniqueKey)
        : await (await _nativeDb).getProgress(card.uniqueKey);
    final progress = current ?? StudyProgress.initial(card);

    final nextReview = ForgettingCurve.nextReview(
      progress: progress,
      isCorrect: isCorrect,
      algorithm: settings.forgettingCurveAlgo,
    );

    final updated = progress.applyDecision(
      newStatus: nextReview.status,
      newLevel: nextReview.level,
      wrongDelta: isCorrect ? 0 : 1,
      rightDelta: isCorrect ? 1 : 0,
      newEaseFactor: nextReview.easeFactor,
      newInterval: nextReview.interval,
      newConsecutiveCorrect: isCorrect ? progress.consecutiveCorrect + 1 : 0,
      reviewTime: now,
      nextReviewTime: nextReview.nextReviewTime,
      selectedAnswer: selectedAnswer,
    );

    final history = AnswerHistory(
      questionKey: card.uniqueKey,
      selectedAnswer: selectedAnswer,
      isCorrect: isCorrect,
      algorithm: settings.forgettingCurveAlgo,
      answeredAt: now,
    );

    if (kIsWeb) {
      await (await _webDb).saveProgress(updated);
      await (await _webDb).saveAnswerHistory(history);
    } else {
      await (await _nativeDb).saveProgress(updated);
      await (await _nativeDb).saveAnswerHistory(history);
    }
    return updated;
  }

  Future<List<AnswerHistory>> getAnswerHistory(String questionKey) async {
    if (kIsWeb) {
      return (await _webDb).getAnswerHistory(questionKey);
    }
    return (await _nativeDb).getAnswerHistory(questionKey);
  }

  Future<void> resetAllProgress(LibraryInfo library) async {
    if (kIsWeb) {
      await (await _webDb).deleteAllForLibrary(library.sourceDbName);
    } else {
      await (await _nativeDb).deleteAllForLibrary(library.sourceDbName);
    }
  }

  Future<void> resetDeckProgress({
    required LibraryInfo library,
    required DeckRequest request,
    required AppSettings settings,
  }) async {
    final cards = await loadDeck(library: library, request: request, settings: settings);
    if (kIsWeb) {
      await (await _webDb).deleteByKeys(cards.map((card) => card.uniqueKey));
    } else {
      await (await _nativeDb).deleteByKeys(cards.map((card) => card.uniqueKey));
    }
  }

  Future<List<QuestionCard>> searchQuestions({
    required LibraryInfo library,
    required String query,
  }) async {
    final cards = await _loadCards(library);
    if (query.trim().isEmpty) {
      return const [];
    }
    return cards.where((card) => card.matchesQuery(query)).toList();
  }

  Future<QuestionCard?> randomCard(LibraryInfo library) async {
    final cards = await _loadCards(library);
    if (cards.isEmpty) {
      return null;
    }
    return cards[Random().nextInt(cards.length)];
  }
}
