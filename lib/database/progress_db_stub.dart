import '../models/answer_history.dart';
import '../models/study_progress.dart';

class ProgressDbWeb {
  ProgressDbWeb._();

  static Future<ProgressDbWeb> create([Object? db]) async => ProgressDbWeb._();

  void close() {}

  Future<StudyProgress?> getProgress(String questionKey) async => null;

  Future<Map<String, StudyProgress>> getProgressMap(String libraryId) async => {};

  Future<void> saveProgress(StudyProgress progress) async {}

  Future<void> deleteAllForLibrary(String libraryId) async {}

  Future<void> deleteByKeys(Iterable<String> keys) async {}

  Future<List<StudyProgress>> listByLibrary(String libraryId) async => [];

  Future<void> saveAnswerHistory(AnswerHistory record) async {}

  Future<List<AnswerHistory>> getAnswerHistory(String questionKey) async => [];

  Future<void> deleteAnswerHistoryByLibrary(String libraryId) async {}
}
