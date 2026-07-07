import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/answer_history.dart';
import '../models/deck_request.dart';
import '../models/question_card.dart';
import '../design_system/tokens/radius.dart';
import '../design_system/tokens/spacing.dart';
import '../design_system/components/app_header.dart';

class WrongBookPage extends StatefulWidget {
  const WrongBookPage({super.key});

  @override
  State<WrongBookPage> createState() => _WrongBookPageState();
}

class _WrongBookPageState extends State<WrongBookPage> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final library = scope.store.activeLibrary;

    return Scaffold(
      appBar: AppBar(title: const Text('错题本')),
      body: library == null
          ? const Center(child: Text('请先导入题库。'))
          : FutureBuilder(
              future: _loadWrongData(scope),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_error != null) {
                  return Center(child: Text(_error!));
                }
                final data = snapshot.data as _WrongData;
                if (data.chapters.isEmpty) {
                  return const Center(child: Text('暂无错题。'));
                }
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (data.totalWrong > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: AppHeader(
                          title: '共 ${data.totalWrong} 道错题 · 正确率 ${data.totalAccuracy}%',
                          icon: Icons.error_outline_rounded,
                        ),
                      ),
                    ...data.chapters.map((ch) => _ChapterSection(
                          chapter: ch,
                          allCards: data.allCards,
                          answerHistoryMap: data.answerHistoryMap,
                        )),
                  ],
                );
              },
            ),
    );
  }

  Future<_WrongData> _loadWrongData(dynamic scope) async {
    try {
      final library = scope.store.activeLibrary;
      if (library == null) {
        return _WrongData.empty();
      }
      final cards = await scope.studyService.loadDeck(
        library: library,
        request: const DeckRequest(mode: DeckMode.wrong, title: ''),
        settings: scope.store.settings,
      );
      final chapters = <_ChapterWrongData>[];
      final grouped = <String, List<QuestionCard>>{};
      for (final card in cards) {
        grouped.putIfAbsent(card.tableName, () => []).add(card);
      }

      final answerHistoryMap = <String, List<AnswerHistory>>{};
      var totalCorrect = 0;
      var totalAttempts = 0;

      for (final entry in grouped.entries) {
        final chapterCards = entry.value;
        var correct = 0;
        var attempts = 0;
        for (final card in chapterCards) {
          final history = await scope.studyService.getAnswerHistory(card.uniqueKey);
          answerHistoryMap[card.uniqueKey] = history;
          for (final h in history) {
            attempts++;
            if (h.isCorrect) correct++;
          }
        }
        totalCorrect += correct;
        totalAttempts += attempts;
        chapters.add(_ChapterWrongData(
          tableName: entry.key,
          chapterName: chapterCards.first.displayChapter,
          wrongCount: chapterCards.length,
          accuracy: attempts > 0 ? (correct * 100 / attempts).round() : 0,
        ));
      }

      final totalAccuracy = totalAttempts > 0 ? (totalCorrect * 100 / totalAttempts).round() : 0;

      chapters.sort((a, b) => b.wrongCount.compareTo(a.wrongCount));
      return _WrongData(
        chapters: chapters,
        allCards: cards,
        answerHistoryMap: answerHistoryMap,
        totalWrong: cards.length,
        totalAccuracy: totalAccuracy,
      );
    } catch (e) {
      setState(() => _error = e.toString());
      return _WrongData.empty();
    }
  }
}

class _ChapterSection extends StatelessWidget {
  const _ChapterSection({
    required this.chapter,
    required this.allCards,
    required this.answerHistoryMap,
  });

  final _ChapterWrongData chapter;
  final List<QuestionCard> allCards;
  final Map<String, List<AnswerHistory>> answerHistoryMap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chapterCards =
        allCards.where((c) => c.tableName == chapter.tableName).toList();
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.mdBorder),
      child: ExpansionTile(
        shape: const Border(), // Remove default borders
        title: Row(
          children: [
            Expanded(
              child: Text(
                chapter.chapterName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: chapter.accuracy < 50
                    ? theme.colorScheme.errorContainer
                    : theme.colorScheme.primaryContainer,
                borderRadius: AppRadius.smBorder,
              ),
              child: Text(
                '${chapter.accuracy}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: chapter.accuracy < 50
                      ? theme.colorScheme.onErrorContainer
                      : theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('${chapter.wrongCount} 题', style: theme.textTheme.labelSmall),
          ],
        ),
        children: chapterCards.map((card) {
          final history = answerHistoryMap[card.uniqueKey] ?? [];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Text(card.stem, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('正确答案: ', style: theme.textTheme.labelSmall),
                    Text(
                      card.answer,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                      )
                    ),
                  ],
                ),
                if (history.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '最近选择: ${history.first.selectedAnswer} (${history.first.isCorrect ? "正确" : "错误"})',
                    style: TextStyle(
                      color: history.first.isCorrect
                          ? Colors.green.shade600
                          : theme.colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
            isThreeLine: true,
          );
        }).toList(),
      ),
    );
  }
}

class _WrongData {
  final List<_ChapterWrongData> chapters;
  final List<QuestionCard> allCards;
  final Map<String, List<AnswerHistory>> answerHistoryMap;
  final int totalWrong;
  final int totalAccuracy;

  const _WrongData({
    required this.chapters,
    required this.allCards,
    required this.answerHistoryMap,
    required this.totalWrong,
    required this.totalAccuracy,
  });

  static _WrongData empty() => const _WrongData(
        chapters: [],
        allCards: [],
        answerHistoryMap: {},
        totalWrong: 0,
        totalAccuracy: 0,
      );
}

class _ChapterWrongData {
  final String tableName;
  final String chapterName;
  final int wrongCount;
  final int accuracy;

  const _ChapterWrongData({
    required this.tableName,
    required this.chapterName,
    required this.wrongCount,
    required this.accuracy,
  });
}
