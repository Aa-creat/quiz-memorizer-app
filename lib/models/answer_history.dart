class AnswerHistory {
  const AnswerHistory({
    this.id,
    required this.questionKey,
    required this.selectedAnswer,
    required this.isCorrect,
    required this.algorithm,
    required this.answeredAt,
  });

  factory AnswerHistory.fromMap(Map<String, Object?> map) {
    return AnswerHistory(
      id: (map['id'] as num?)?.toInt(),
      questionKey: map['question_key'] as String? ?? '',
      selectedAnswer: map['selected_answer'] as String? ?? '',
      isCorrect: (map['is_correct'] as num?)?.toInt() == 1,
      algorithm: map['algorithm'] as String? ?? 'sm2',
      answeredAt: map['answered_at'] as String? ?? '',
    );
  }

  final int? id;
  final String questionKey;
  final String selectedAnswer;
  final bool isCorrect;
  final String algorithm;
  final String answeredAt;

  Map<String, Object?> toMap() {
    return {
      'question_key': questionKey,
      'selected_answer': selectedAnswer,
      'is_correct': isCorrect ? 1 : 0,
      'algorithm': algorithm,
      'answered_at': answeredAt,
    };
  }
}
