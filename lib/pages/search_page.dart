import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/deck_request.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final library = scope.store.activeLibrary;

    return Scaffold(
      appBar: AppBar(title: const Text('搜索')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: '搜索题干 / 答案 / 解析 / 章节',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: library == null
                        ? null
                        : () => Navigator.pushNamed(
                              context,
                              '/study',
                              arguments: DeckRequest.search(query: _controller.text.trim(), title: '搜索练习'),
                            ),
                    child: const Text('开始搜索练习'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: library == null
                  ? const Center(child: Text('请先导入题库。'))
                  : FutureBuilder(
                      future: scope.studyService.searchQuestions(
                        library: library,
                        query: _controller.text.trim(),
                      ),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(child: Text('输入关键词后搜索。'));
                        }
                        final results = snapshot.data!;
                        if (results.isEmpty) {
                          return const Center(child: Text('没有找到结果。'));
                        }
                        return ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final card = results[index];
                            return Card(
                              child: ListTile(
                                title: Text(card.stem),
                                subtitle: Text('${card.displayChapter} · ${card.questionNo ?? card.rowId}'),
                                isThreeLine: true,
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
