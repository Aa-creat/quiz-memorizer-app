import '../utils/date_time_utils.dart';
import 'question_card.dart';

class StudyProgress {
  const StudyProgress({
    required this.questionKey,
    required this.libraryId,
    required this.tableName,
    required this.rowId,
    required this.status,
    required this.level,
    required this.reviewCount,
    required this.wrongCount,
    required this.rightCount,
    required this.createdAt,
    required this.updatedAt,
    this.questionNo,
    this.lastReviewTime,
    this.nextReviewTime,
    this.easeFactor = 2.5,
    this.interval = 0,
    this.consecutiveCorrect = 0,
    this.lastSelectedAnswer,
  });

  factory StudyProgress.initial(QuestionCard card) {
    final now = nowIso();
    return StudyProgress(
      questionKey: card.uniqueKey,
      libraryId: card.libraryId,
      tableName: card.tableName,
      rowId: card.rowId,
      questionNo: card.questionNo,
      status: 'new',
      level: 0,
      reviewCount: 0,
      wrongCount: 0,
      rightCount: 0,
      lastReviewTime: null,
      nextReviewTime: null,
      createdAt: now,
      updatedAt: now,
    );
  }

  factory StudyProgress.fromMap(Map<String, Object?> map) {
    return StudyProgress(
      questionKey: map['question_key'] as String? ?? '',
      libraryId: map['source_db_name'] as String? ?? '',
      tableName: map['table_name'] as String? ?? '',
      questionNo: (map['question_no'] as num?)?.toInt(),
      rowId: (map['row_id'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'new',
      level: (map['level'] as num?)?.toInt() ?? 0,
      reviewCount: (map['review_count'] as num?)?.toInt() ?? 0,
      wrongCount: (map['wrong_count'] as num?)?.toInt() ?? 0,
      rightCount: (map['right_count'] as num?)?.toInt() ?? 0,
      lastReviewTime: map['last_review_time'] as String?,
      nextReviewTime: map['next_review_time'] as String?,
      createdAt: map['created_at'] as String? ?? nowIso(),
      updatedAt: map['updated_at'] as String? ?? nowIso(),
      easeFactor: (map['ease_factor'] as num?)?.toDouble() ?? 2.5,
      interval: (map['interval'] as num?)?.toInt() ?? 0,
      consecutiveCorrect: (map['consecutive_correct'] as num?)?.toInt() ?? 0,
      lastSelectedAnswer: map['last_selected_answer'] as String?,
    );
  }

  final String questionKey;
  final String libraryId;
  final String tableName;
  final int? questionNo;
  final int rowId;
  final String status;
  final int level;
  final int reviewCount;
  final int wrongCount;
  final int rightCount;
  final String? lastReviewTime;
  final String? nextReviewTime;
  final String createdAt;
  final String updatedAt;
  final double easeFactor;
  final int interval;
  final int consecutiveCorrect;
  final String? lastSelectedAnswer;

  DateTime? get nextReviewAt => parseIso(nextReviewTime);

  Map<String, Object?> toMap() {
    return {
      'question_key': questionKey,
      'source_db_name': libraryId,
      'table_name': tableName,
      'question_no': questionNo,
      'row_id': rowId,
      'status': status,
      'level': level,
      'review_count': reviewCount,
      'wrong_count': wrongCount,
      'right_count': rightCount,
      'last_review_time': lastReviewTime,
      'next_review_time': nextReviewTime,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'ease_factor': easeFactor,
      'interval': interval,
      'consecutive_correct': consecutiveCorrect,
      'last_selected_answer': lastSelectedAnswer,
    };
  }

  StudyProgress applyDecision({
    required String newStatus,
    required int newLevel,
    required int wrongDelta,
    required int rightDelta,
    required double newEaseFactor,
    required int newInterval,
    required int newConsecutiveCorrect,
    required String reviewTime,
    required String nextReviewTime,
    String? selectedAnswer,
  }) {
    return StudyProgress(
      questionKey: questionKey,
      libraryId: libraryId,
      tableName: tableName,
      questionNo: questionNo,
      rowId: rowId,
      status: newStatus,
      level: newLevel,
      reviewCount: reviewCount + 1,
      wrongCount: wrongCount + wrongDelta,
      rightCount: rightCount + rightDelta,
      lastReviewTime: reviewTime,
      nextReviewTime: nextReviewTime,
      createdAt: createdAt,
      updatedAt: reviewTime,
      easeFactor: newEaseFactor,
      interval: newInterval,
      consecutiveCorrect: newConsecutiveCorrect,
      lastSelectedAnswer: selectedAnswer,
    );
  }
}
