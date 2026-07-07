import '../utils/sqlite_identifier_utils.dart';

class QuestionCard {
  static const stemKeys = ['题干', 'stem', 'question', 'content', 'question_text', 'stem_text', '题目'];
  static const answerKeys = ['答案', 'answer', 'correct', 'right_answer', 'key'];
  static const chapterKeys = ['章节', 'chapter', 'category', 'group', 'section', 'part', '所属章节'];
  static const typeKeys = ['题型', 'type', 'kind', 'q_type', 'item_type', '类型'];
  static const optionAKeys = ['A', 'optionA', 'choiceA', 'option_a', '选项A'];
  static const optionBKeys = ['B', 'optionB', 'choiceB', 'option_b', '选项B'];
  static const optionCKeys = ['C', 'optionC', 'choiceC', 'option_c', '选项C'];
  static const optionDKeys = ['D', 'optionD', 'choiceD', 'option_d', '选项D'];
  static const optionEKeys = ['E', 'optionE', 'choiceE', 'option_e', '选项E'];
  static const optionFKeys = ['F', 'optionF', 'choiceF', 'option_f', '选项F'];
  static const analysisKeys = ['解析', 'analysis', 'explanation', 'remark', 'comments', '解题思路'];
  static const sourceKeys = ['出处', 'source', 'origin', 'from', '来源'];
  static const noKeys = ['题号', 'questionNo', 'no', 'number', 'id', 'seq', 'order', '序号'];

  const QuestionCard({
    required this.libraryId,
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
    this.optionE,
    this.optionF,
  });

  factory QuestionCard.fromRow({
    required String libraryId,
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

    final questionNoText = textOf(noKeys);
    return QuestionCard(
      libraryId: libraryId,
      sourceDbPath: sourceDbPath,
      tableName: tableName,
      rowId: (row['rowid'] as num?)?.toInt() ?? 0,
      chapter: textOf(chapterKeys),
      questionNo: int.tryParse(questionNoText),
      questionType: textOf(typeKeys),
      stem: textOf(stemKeys),
      optionA: textOf(optionAKeys),
      optionB: textOf(optionBKeys),
      optionC: textOf(optionCKeys),
      optionD: textOf(optionDKeys),
      optionE: textOf(optionEKeys),
      optionF: textOf(optionFKeys),
      answer: textOf(answerKeys),
      source: textOf(sourceKeys),
      analysis: textOf(analysisKeys),
    );
  }

  final String libraryId;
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
  final String? optionE;
  final String? optionF;
  final String answer;
  final String source;
  final String analysis;

  String get uniqueKey {
    final suffix = questionNo?.toString() ?? 'row$rowId';
    return '$libraryId::$tableName::$suffix';
  }

  String get sourceDbName => libraryId.split('::').first;

  String get displayChapter => chapter.isNotEmpty ? chapter : trimSqlIdentifier(tableName);

  bool get isMultiChoice {
    final t = questionType.toLowerCase();
    if (t.contains('多选') || t.contains('multiple')) {
      return true;
    }
    // 启发式判断：如果答案包含多个 A-F 的字母，自动识别为多选
    final cleanAnswer = answer.toUpperCase().replaceAll(RegExp(r'[^A-F]'), '');
    return cleanAnswer.length > 1;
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
      optionE ?? '',
      optionF ?? '',
      answer,
      source,
      analysis,
    ].join('\n').toLowerCase();

    return haystack.contains(needle);
  }
}
