import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/deck_request.dart';
import '../design_system/components/app_button.dart';
import '../design_system/tokens/radius.dart';
import '../design_system/tokens/spacing.dart';

import '../design_system/patterns/empty_states.dart';
import '../design_system/patterns/loading_states.dart';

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
      appBar: AppBar(title: const Text('全局搜索')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: '搜索题干 / 答案 / 解析 / 章节',
                border: OutlineInputBorder(
                  borderRadius: AppRadius.mdBorder,
                ),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onSubmitted: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              onPressed: library == null
                  ? null
                  : () => Navigator.pushNamed(
                        context,
                        '/study',
                        arguments: DeckRequest.search(query: _controller.text.trim(), title: '搜索练习'),
                      ),
              label: '开始搜索练习',
              icon: Icons.play_arrow_rounded,
              isFullWidth: true,
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: library == null
                  ? const AppEmptyState(
                      icon: Icons.storage_rounded,
                      title: '题库未就绪',
                      subtitle: '搜索前请先导入并选择一个题库。',
                    )
                  : FutureBuilder(
                      future: scope.studyService.searchQuestions(
                        library: library,
                        query: _controller.text.trim(),
                      ),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const AppLoadingIndicator(message: '正在搜索...');
                        }
                        if (!snapshot.hasData || _controller.text.trim().isEmpty) {
                          return const AppEmptyState(
                            icon: Icons.search_rounded,
                            title: '开始搜索',
                            subtitle: '在上方输入关键词搜索题目内容。',
                          );
                        }
                        final results = snapshot.data!;
                        if (results.isEmpty) {
                          return const AppEmptyState(
                            icon: Icons.search_off_rounded,
                            title: '无结果',
                            subtitle: '尝试更换关键词再次搜索。',
                          );
                        }
                        return ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final card = results[index];
                            return Card(
                              shape: RoundedRectangleBorder(borderRadius: AppRadius.mdBorder),
                              child: ListTile(
                                title: Text(card.stem, maxLines: 2, overflow: TextOverflow.ellipsis),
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
