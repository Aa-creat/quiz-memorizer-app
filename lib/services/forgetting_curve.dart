import '../models/study_progress.dart';

class ReviewOutcome {
  final String status;
  final int level;
  final double easeFactor;
  final int interval;
  final String nextReviewTime;

  const ReviewOutcome({
    required this.status,
    required this.level,
    required this.easeFactor,
    required this.interval,
    required this.nextReviewTime,
  });
}

class ForgettingCurve {
  ForgettingCurve._();

  static const List<int> ebbinghausIntervals = [1, 2, 4, 7, 15, 30];

  static ReviewOutcome nextReview({
    required StudyProgress progress,
    required bool isCorrect,
    required String algorithm,
  }) {
    switch (algorithm) {
      case 'ebbinghaus':
        return _ebbinghaus(progress, isCorrect);
      case 'sm2':
      default:
        return _sm2(progress, isCorrect);
    }
  }

  static ReviewOutcome _sm2(StudyProgress progress, bool isCorrect) {
    final now = DateTime.now();
    var ef = progress.easeFactor;
    var interval = progress.interval;
    var level = progress.level;

    if (isCorrect) {
      const q = 4;
      ef = ef + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02));
      if (ef < 1.3) ef = 1.3;

      switch (progress.reviewCount) {
        case 0:
          interval = 1;
          break;
        case 1:
          interval = 6;
          break;
        default:
          interval = (interval * ef).round();
      }
      if (interval < 1) interval = 1;

      level = interval >= 21
          ? 3
          : interval >= 7
              ? 2
              : interval >= 2
                  ? 1
                  : 0;
    } else {
      if (progress.reviewCount > 0) {
        interval = 1;
      }
      level = 0;
    }

    final status = level >= 2 ? 'reviewing' : 'learning';

    return ReviewOutcome(
      status: status,
      level: level,
      easeFactor: ef,
      interval: interval,
      nextReviewTime: now.add(Duration(days: interval)).toIso8601String(),
    );
  }

  static ReviewOutcome _ebbinghaus(StudyProgress progress, bool isCorrect) {
    final now = DateTime.now();
    var interval = progress.interval;
    var consecutiveCorrect = progress.consecutiveCorrect;

    if (isCorrect) {
      final nextIndex = consecutiveCorrect;
      interval = nextIndex < ebbinghausIntervals.length
          ? ebbinghausIntervals[nextIndex]
          : ebbinghausIntervals.last * 2;
    } else {
      final currentIndex = ebbinghausIntervals.indexOf(interval);
      interval = currentIndex > 1 ? ebbinghausIntervals[currentIndex - 1] : 1;
    }

    if (interval < 1) interval = 1;

    final level = interval >= 15
        ? 3
        : interval >= 7
            ? 2
            : interval >= 2
                ? 1
                : 0;
    final status = level >= 2 ? 'reviewing' : 'learning';

    return ReviewOutcome(
      status: status,
      level: level,
      easeFactor: 2.5,
      interval: interval,
      nextReviewTime: now.add(Duration(days: interval)).toIso8601String(),
    );
  }
}
