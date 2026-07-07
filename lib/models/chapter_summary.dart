class ChapterSummary {
  const ChapterSummary({
    required this.tableName,
    required this.chapterName,
    required this.totalQuestions,
    required this.studiedQuestions,
    required this.dueQuestions,
    required this.knownQuestions,
    required this.wrongQuestions,
  });

  final String tableName;
  final String chapterName;
  final int totalQuestions;
  final int studiedQuestions;
  final int dueQuestions;
  final int knownQuestions;
  final int wrongQuestions;
}
