import '../models/chapter_summary.dart';
import '../models/deck_request.dart';
import '../models/question_card.dart';
import '../models/study_progress.dart';
import '../models/study_stats.dart';
import '../models/app_settings.dart';

class StatsService {
  static StudyStats buildStats({
    required List<QuestionCard> cards,
    required Map<String, StudyProgress> progress,
  }) {
    final now = DateTime.now();
    var newCount = 0;
    var dueCount = 0;
    var knownCount = 0;
    var wrongCount = 0;

    for (final card in cards) {
      final item = progress[card.uniqueKey];
      if (item == null || item.status == 'new') {
        newCount++;
      }
      if (item != null && item.nextReviewAt != null && !item.nextReviewAt!.isAfter(now)) {
        dueCount++;
      }
      if (item?.status == 'known') {
        knownCount++;
      }
      if ((item?.wrongCount ?? 0) > 0) {
        wrongCount++;
      }
    }

    return StudyStats(
      totalQuestions: cards.length,
      newQuestions: newCount,
      dueQuestions: dueCount,
      knownQuestions: knownCount,
      wrongQuestions: wrongCount,
      reviewedQuestions: progress.length,
    );
  }

  static List<ChapterSummary> buildChapterSummaries({
    required List<QuestionCard> cards,
    required Map<String, StudyProgress> progress,
  }) {
    final now = DateTime.now();
    final grouped = <String, List<QuestionCard>>{};
    for (final card in cards) {
      grouped.putIfAbsent(card.tableName, () => []).add(card);
    }

    final summaries = <ChapterSummary>[];
    for (final entry in grouped.entries) {
      final chapterCards = entry.value;
      var studied = 0;
      var due = 0;
      var known = 0;
      var wrong = 0;
      for (final card in chapterCards) {
        final item = progress[card.uniqueKey];
        if (item != null) {
          studied++;
          if (item.nextReviewAt != null && !item.nextReviewAt!.isAfter(now)) {
            due++;
          }
          if (item.status == 'known') {
            known++;
          }
          if (item.wrongCount > 0) {
            wrong++;
          }
        }
      }
      summaries.add(
        ChapterSummary(
          tableName: entry.key,
          chapterName: chapterCards.first.displayChapter,
          totalQuestions: chapterCards.length,
          studiedQuestions: studied,
          dueQuestions: due,
          knownQuestions: known,
          wrongQuestions: wrong,
        ),
      );
    }

    summaries.sort((a, b) => a.tableName.compareTo(b.tableName));
    return summaries;
  }

  static List<QuestionCard> buildDeck({
    required DeckRequest request,
    required List<QuestionCard> cards,
    required Map<String, StudyProgress> progress,
    required AppSettings settings,
  }) {
    final now = DateTime.now();
    var deck = cards.where((card) {
      final item = progress[card.uniqueKey];
      switch (request.mode) {
        case DeckMode.newCards:
          return item == null || item.status == 'new';
        case DeckMode.review:
          return item != null && item.nextReviewAt != null && !item.nextReviewAt!.isAfter(now);
        case DeckMode.mixed:
          return true;
        case DeckMode.random:
        case DeckMode.all:
          return true;
        case DeckMode.chapter:
          return request.tableName == null || card.tableName == request.tableName;
        case DeckMode.wrong:
          return (item?.wrongCount ?? 0) > 0;
        case DeckMode.search:
          return request.query == null || card.matchesQuery(request.query!);
      }
    }).toList();

    switch (request.mode) {
      case DeckMode.mixed:
        final dueList = <QuestionCard>[];
        final wrongList = <QuestionCard>[];
        final newList = <QuestionCard>[];
        final otherList = <QuestionCard>[];

        for (final card in deck) {
          final p = progress[card.uniqueKey];
          final isDue = p != null && p.nextReviewAt != null && !p.nextReviewAt!.isAfter(now);
          if (isDue) {
            dueList.add(card);
          } else if ((p?.wrongCount ?? 0) > 0) {
            wrongList.add(card);
          } else if (p == null || p.status == 'new') {
            newList.add(card);
          } else {
            otherList.add(card);
          }
        }

        dueList.shuffle();
        wrongList.shuffle();
        newList.shuffle();
        otherList.shuffle();

        deck = [
          ...dueList,
          ...wrongList,
          ...newList,
          ...otherList,
        ];

        if (deck.length > settings.dailyReviewLimit) {
          deck = deck.take(settings.dailyReviewLimit).toList();
        }
        break;
      case DeckMode.review:
        deck.sort((a, b) {
          final aTime = progress[a.uniqueKey]?.nextReviewAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = progress[b.uniqueKey]?.nextReviewAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return aTime.compareTo(bTime);
        });
        break;
      case DeckMode.wrong:
        deck.sort((a, b) {
          final pa = progress[a.uniqueKey];
          final pb = progress[b.uniqueKey];
          final wrongCompare = (pb?.wrongCount ?? 0).compareTo(pa?.wrongCount ?? 0);
          if (wrongCompare != 0) {
            return wrongCompare;
          }
          return (pb?.lastReviewTime ?? '').compareTo(pa?.lastReviewTime ?? '');
        });
        break;
      case DeckMode.chapter:
      case DeckMode.newCards:
      case DeckMode.search:
        deck.sort((a, b) {
          final tableCompare = a.tableName.compareTo(b.tableName);
          if (tableCompare != 0) {
            return tableCompare;
          }
          return (a.questionNo ?? a.rowId).compareTo(b.questionNo ?? b.rowId);
        });
        break;
      case DeckMode.random:
      case DeckMode.all:
        deck.shuffle();
        break;
    }

    return deck;
  }
}
