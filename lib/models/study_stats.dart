class StudyStats {
  const StudyStats({
    required this.totalQuestions,
    required this.newQuestions,
    required this.dueQuestions,
    required this.knownQuestions,
    required this.wrongQuestions,
    required this.reviewedQuestions,
  });

  factory StudyStats.empty() {
    return const StudyStats(
      totalQuestions: 0,
      newQuestions: 0,
      dueQuestions: 0,
      knownQuestions: 0,
      wrongQuestions: 0,
      reviewedQuestions: 0,
    );
  }

  final int totalQuestions;
  final int newQuestions;
  final int dueQuestions;
  final int knownQuestions;
  final int wrongQuestions;
  final int reviewedQuestions;
}
