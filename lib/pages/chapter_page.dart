import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/deck_request.dart';
import '../models/chapter_summary.dart';

class ChapterPage extends StatelessWidget {
  const ChapterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final library = scope.store.activeLibrary;

    return Scaffold(
      appBar: AppBar(title: const Text('按章节学习')),
      body: library == null
          ? const Center(child: Text('请先导入题库。'))
          : FutureBuilder<List<ChapterSummary>>(
              future: scope.studyService.loadChapterSummaries(library),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final chapters = snapshot.data!;
                if (chapters.isEmpty) {
                  return const Center(child: Text('没有可用章节。'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: chapters.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final chapter = chapters[index];
                    return Card(
                      child: ListTile(
                        title: Text(chapter.chapterName),
                        subtitle: Text(
                          '总题数 ${chapter.totalQuestions} · 已学 ${chapter.studiedQuestions} · 待复习 ${chapter.dueQuestions} · 错题 ${chapter.wrongQuestions}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/study',
                          arguments: DeckRequest.chapter(
                            tableName: chapter.tableName,
                            title: chapter.chapterName,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
