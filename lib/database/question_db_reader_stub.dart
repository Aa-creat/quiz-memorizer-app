import 'dart:typed_data';

import '../models/question_card.dart';

class QuestionDbReaderWeb {
  static List<String> listQuestionTables(Object db) => [];

  static List<QuestionCard> readAllQuestions({
    required String libraryId,
    required Object db,
  }) =>
      [];

  static T withDbFromBytes<T>(
    Object sqlite3,
    Uint8List bytes,
    String dbName,
    T Function(dynamic db) action,
  ) =>
      throw UnsupportedError('Web-only operation');

  static dynamic openDbFromBytes(
    Object sqlite3,
    Uint8List bytes,
    String dbName,
  ) =>
      throw UnsupportedError('Web-only operation');
}
