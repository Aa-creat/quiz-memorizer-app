import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/chapter_summary.dart';
import '../models/study_stats.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final library = scope.store.activeLibrary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('学习统计分析'),
      ),
      body: library == null
          ? const Center(child: Text('请先导入并选择题库。'))
          : FutureBuilder<List<Object>>(
              future: Future.wait([
                scope.studyService.loadStats(library),
                scope.studyService.loadChapterSummaries(library),
              ]),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final stats = snapshot.data![0] as StudyStats;
                final chapters = snapshot.data![1] as List<ChapterSummary>;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildOverallCard(context, stats),
                    const SizedBox(height: 20),
                    Text(
                      '章节学习进度',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    if (chapters.isEmpty)
                      const Center(child: Text('暂无章节数据'))
                    else
                      ...chapters.map((ch) => _buildChapterCard(context, ch)),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildOverallCard(BuildContext context, StudyStats stats) {
    final double studiedPercent = stats.totalQuestions > 0
        ? (stats.reviewedQuestions / stats.totalQuestions)
        : 0.0;
    final double knownPercent = stats.totalQuestions > 0
        ? (stats.knownQuestions / stats.totalQuestions)
        : 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '整体掌握情况',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                // Circular Progress Ring
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: studiedPercent,
                        strokeWidth: 10,
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: CircularProgressIndicator(
                        value: knownPercent,
                        strokeWidth: 6,
                        backgroundColor: Colors.transparent,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.green,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(studiedPercent * 100).toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '学习率',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 24),
                // Detailed Legend and Data
                Expanded(
                  child: Column(
                    children: [
                      _buildStatRow(
                        context,
                        '总题数量',
                        '${stats.totalQuestions} 题',
                        Theme.of(context).colorScheme.onSurface,
                      ),
                      _buildStatRow(
                        context,
                        '已学新题',
                        '${stats.reviewedQuestions} 题 (${(studiedPercent * 100).toStringAsFixed(1)}%)',
                        Theme.of(context).colorScheme.primary,
                      ),
                      _buildStatRow(
                        context,
                        '熟练掌握',
                        '${stats.knownQuestions} 题 (${(knownPercent * 100).toStringAsFixed(1)}%)',
                        Colors.green,
                      ),
                      _buildStatRow(
                        context,
                        '今日待复习',
                        '${stats.dueQuestions} 题',
                        Colors.orange,
                      ),
                      _buildStatRow(
                        context,
                        '包含错题',
                        '${stats.wrongQuestions} 题',
                        Colors.red,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontSize: 13)),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChapterCard(BuildContext context, ChapterSummary ch) {
    final double studiedPercent = ch.totalQuestions > 0
        ? (ch.studiedQuestions / ch.totalQuestions)
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ch.chapterName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '进度: ${ch.studiedQuestions}/${ch.totalQuestions} (${(studiedPercent * 100).toStringAsFixed(1)}%)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '掌握: ${ch.knownQuestions} · 错题: ${ch.wrongQuestions}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Multi-segment progress bar representing Studied (blue), Known (green), Wrong (red), Remaining (grey)
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 10,
                width: double.infinity,
                child: Row(
                  children: [
                    if (ch.knownQuestions > 0)
                      Expanded(
                        flex: ch.knownQuestions,
                        child: Container(color: Colors.green),
                      ),
                    if (ch.wrongQuestions > 0)
                      Expanded(
                        flex: ch.wrongQuestions,
                        child: Container(color: Colors.red),
                      ),
                    if (ch.studiedQuestions - ch.knownQuestions - ch.wrongQuestions > 0)
                      Expanded(
                        flex: math.max(0, ch.studiedQuestions - ch.knownQuestions - ch.wrongQuestions),
                        child: Container(color: Theme.of(context).colorScheme.primary),
                      ),
                    if (ch.totalQuestions - ch.studiedQuestions > 0)
                      Expanded(
                        flex: ch.totalQuestions - ch.studiedQuestions,
                        child: Container(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
