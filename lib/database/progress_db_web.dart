import '../models/answer_history.dart';
import '../models/study_progress.dart';
import 'web_storage_api.dart';

class ProgressDbWeb {
  ProgressDbWeb._();

  static Future<ProgressDbWeb> create([Object? _]) async {
    final instance = ProgressDbWeb._();
    await instance._store.init();
    await instance._load();
    return instance;
  }

  final Map<String, StudyProgress> _progress = {};
  final Map<String, List<AnswerHistory>> _history = {};
  final WebStorage _store = WebStorage.instance;

  Future<void> _load() async {
    try {
      final data = await _store.getJson<Map<String, dynamic>>('progress_data');
      if (data == null) return;

      final rawProgress = data['progress'] as Map<String, dynamic>?;
      if (rawProgress != null) {
        for (final entry in rawProgress.entries) {
          _progress[entry.key] =
              StudyProgress.fromMap(entry.value as Map<String, dynamic>);
        }
      }

      final rawHistory = data['history'] as Map<String, dynamic>?;
      if (rawHistory != null) {
        for (final entry in rawHistory.entries) {
          final list = (entry.value as List<dynamic>)
              .map((e) => AnswerHistory.fromMap(e as Map<String, dynamic>))
              .toList();
          _history[entry.key] = list;
        }
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    final progressMap = <String, Map<String, dynamic>>{};
    for (final entry in _progress.entries) {
      progressMap[entry.key] = entry.value.toMap();
    }

    final historyMap = <String, List<Map<String, dynamic>>>{};
    for (final entry in _history.entries) {
      historyMap[entry.key] = entry.value.map((h) => h.toMap()).toList();
    }

    await _store.setJson('progress_data', {
      'progress': progressMap,
      'history': historyMap,
    });
  }

  void close() {}

  Future<StudyProgress?> getProgress(String questionKey) async {
    return _progress[questionKey];
  }

  Future<Map<String, StudyProgress>> getProgressMap(String libraryId) async {
    final map = <String, StudyProgress>{};
    for (final entry in _progress.entries) {
      if (entry.value.libraryId == libraryId) {
        map[entry.key] = entry.value;
      }
    }
    return map;
  }

  Future<void> saveProgress(StudyProgress progress) async {
    _progress[progress.questionKey] = progress;
    await _persist();
  }

  Future<void> deleteAllForLibrary(String libraryId) async {
    _progress.removeWhere((_, p) => p.libraryId == libraryId);
    _history.removeWhere((key, _) => key.startsWith('$libraryId::'));
    await _persist();
  }

  Future<void> deleteByKeys(Iterable<String> keys) async {
    for (final key in keys) {
      _progress.remove(key);
      _history.remove(key);
    }
    await _persist();
  }

  Future<List<StudyProgress>> listByLibrary(String libraryId) async {
    final list = <StudyProgress>[];
    for (final entry in _progress.entries) {
      if (entry.value.libraryId == libraryId) {
        list.add(entry.value);
      }
    }
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Future<void> saveAnswerHistory(AnswerHistory record) async {
    _history.putIfAbsent(record.questionKey, () => []);
    _history[record.questionKey]!.insert(0, record);
    await _persist();
  }

  Future<List<AnswerHistory>> getAnswerHistory(String questionKey) async {
    return _history[questionKey] ?? [];
  }

  Future<void> deleteAnswerHistoryByLibrary(String libraryId) async {
    _history.removeWhere((key, _) => key.startsWith('$libraryId::'));
    await _persist();
  }
}
