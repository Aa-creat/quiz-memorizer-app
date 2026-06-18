import '../utils/sqlite_identifier_utils.dart';

class QuestionCard {
  const QuestionCard({
    required this.sourceDbName,
    required this.sourceDbPath,
    required this.tableName,
    required this.rowId,
    required this.chapter,
    required this.questionType,
    required this.stem,
    required this.answer,
    required this.source,
    required this.analysis,
    this.questionNo,
    this.optionA,
    this.optionB,
    this.optionC,
    this.optionD,
  });

  factory QuestionCard.fromRow({
    required String sourceDbName,
    required String sourceDbPath,
    required String tableName,
    required Map<String, Object?> row,
  }) {
    String textOf(List<String> keys) {
      for (final key in keys) {
        final value = row[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString().trim();
        }
      }
      return '';
    }

    final questionNoText = textOf(['题号', 'questionNo', 'no', 'number']);
    return QuestionCard(
      sourceDbName: sourceDbName,
      sourceDbPath: sourceDbPath,
      tableName: tableName,
      rowId: (row['rowid'] as num?)?.toInt() ?? 0,
      chapter: textOf(['章节', 'chapter']),
      questionNo: int.tryParse(questionNoText),
      questionType: textOf(['题型', 'type']),
      stem: textOf(['题干', 'stem', 'question', 'content']),
      optionA: textOf(['A', 'optionA']),
      optionB: textOf(['B', 'optionB']),
      optionC: textOf(['C', 'optionC']),
      optionD: textOf(['D', 'optionD']),
      answer: textOf(['答案', 'answer']),
      source: textOf(['出处', 'source']),
      analysis: textOf(['解析', 'analysis']),
    );
  }

  final String sourceDbName;
  final String sourceDbPath;
  final String tableName;
  final int rowId;
  final String chapter;
  final int? questionNo;
  final String questionType;
  final String stem;
  final String? optionA;
  final String? optionB;
  final String? optionC;
  final String? optionD;
  final String answer;
  final String source;
  final String analysis;

  String get uniqueKey {
    final suffix = questionNo?.toString() ?? 'row$rowId';
    return '$sourceDbName::$tableName::$suffix';
  }

  String get displayChapter => chapter.isNotEmpty ? chapter : trimSqlIdentifier(tableName);

  bool get isMultiChoice {
    final t = questionType.toLowerCase();
    return t.contains('多选') || t.contains('multiple');
  }

  bool isCorrectAnswer(String selected) {
    final normalizedSelected = selected.toUpperCase().trim();
    final normalizedAnswer = answer.toUpperCase().trim();
    if (isMultiChoice) {
      final selectedSet = normalizedSelected.split('').toSet();
      final answerSet = normalizedAnswer.split('').toSet();
      return selectedSet.length == answerSet.length &&
          selectedSet.containsAll(answerSet);
    }
    return normalizedSelected == normalizedAnswer;
  }

  bool matchesQuery(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return true;
    }

    final haystack = <String>[
      sourceDbName,
      tableName,
      chapter,
      questionNo?.toString() ?? '',
      questionType,
      stem,
      optionA ?? '',
      optionB ?? '',
      optionC ?? '',
      optionD ?? '',
      answer,
      source,
      analysis,
    ].join('\n').toLowerCase();

    return haystack.contains(needle);
  }
}
