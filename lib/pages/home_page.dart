import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/deck_request.dart';
import '../models/study_stats.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final store = scope.store;

    return Scaffold(
      appBar: AppBar(
        title: const Text('本地背题'),
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/database'),
            icon: const Icon(Icons.storage_outlined),
            tooltip: '题库管理',
          ),
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings_outlined),
            tooltip: '设置',
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final current = store.activeLibrary;
          return FutureBuilder<StudyStats>(
            future: current == null
                ? Future.value(StudyStats.empty())
                : scope.studyService.loadStats(current),
            builder: (context, snapshot) {
              final stats = snapshot.data ?? StudyStats.empty();
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _LibraryHeader(libraryName: current?.sourceDbName),
                  const SizedBox(height: 12),
                  _StatSummary(stats: stats),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: current == null
                        ? null
                        : () => Navigator.pushNamed(
                              context,
                              '/study',
                              arguments: DeckRequest.mixed(title: '开始练习'),
                            ),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('开始练习', style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _ActionButton(
                        label: '按章节学习',
                        icon: Icons.menu_book,
                        onTap: current == null
                            ? null
                            : () => Navigator.pushNamed(context, '/chapters'),
                      ),
                      _ActionButton(
                        label: '错题本',
                        icon: Icons.error_outline,
                        onTap: current == null
                            ? null
                            : () => Navigator.pushNamed(context, '/wrong'),
                      ),
                      _ActionButton(
                        label: '搜索',
                        icon: Icons.search,
                        onTap: current == null
                            ? null
                            : () => Navigator.pushNamed(context, '/search'),
                      ),
                      _ActionButton(
                        label: '统计图表',
                        icon: Icons.bar_chart,
                        onTap: current == null
                            ? null
                            : () => Navigator.pushNamed(context, '/stats'),
                      ),
                    ],
                  ),
                  if (current == null) ...[
                    const SizedBox(height: 24),
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('还没有导入题库，先到"题库管理"里导入 .db 文件。'),
                      ),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _LibraryHeader extends StatelessWidget {
  const _LibraryHeader({required this.libraryName});

  final String? libraryName;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('当前题库', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(libraryName ?? '未导入'),
          ],
        ),
      ),
    );
  }
}

class _StatSummary extends StatelessWidget {
  const _StatSummary({required this.stats});

  final StudyStats stats;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _StatCard(label: '总题数', value: stats.totalQuestions),
        _StatCard(label: '今日待复习', value: stats.dueQuestions),
        _StatCard(label: '新题数量', value: stats.newQuestions),
        _StatCard(label: '已掌握', value: stats.knownQuestions),
        _StatCard(label: '错题', value: stats.wrongQuestions),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Text('$value', style: Theme.of(context).textTheme.headlineSmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}
