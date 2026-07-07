import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/deck_request.dart';
import '../models/study_stats.dart';
import '../models/library_info.dart';
import '../utils/responsive.dart';
import '../design_system/components/app_button.dart';
import '../design_system/components/app_header.dart';
import '../design_system/components/app_stat_card.dart';
import '../design_system/tokens/spacing.dart';

import '../design_system/patterns/empty_states.dart';
import '../design_system/patterns/loading_states.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final store = scope.store;
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('本地背题'),
            actions: [
              IconButton(
                onPressed: () => Navigator.pushNamed(context, '/database'),
                icon: const Icon(Icons.storage_rounded),
                tooltip: '题库管理',
              ),
              IconButton(
                onPressed: () => Navigator.pushNamed(context, '/settings'),
                icon: const Icon(Icons.settings_rounded),
                tooltip: '设置',
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            sliver: SliverToBoxAdapter(
              child: AnimatedBuilder(
                animation: store,
                builder: (context, _) {
                  final current = store.activeLibrary;
                  return FutureBuilder<StudyStats>(
                    future: current == null
                        ? Future.value(StudyStats.empty())
                        : scope.studyService.loadStats(current),
                    builder: (context, snapshot) {
                      final stats = snapshot.data ?? StudyStats.empty();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (store.libraries.isNotEmpty)
                            _LibrarySelector(
                              libraries: store.libraries,
                              activeLibrary: current,
                              onSelect: (id) => store.setActiveLibrary(id),
                            ),
                          const SizedBox(height: 16),
                          _LibraryHeaderM3(libraryName: current?.sourceDbName),
                          const SizedBox(height: 24),
                          _StatGrid(stats: stats),
                          const SizedBox(height: 32),
                          AppButton(
                            onPressed: current == null
                                ? null
                                : () => Navigator.pushNamed(
                                      context,
                                      '/study',
                                      arguments: DeckRequest.mixed(title: '开始练习'),
                                    ),
                            icon: Icons.play_arrow_rounded,
                            label: '立即练习',
                            isFullWidth: true,
                          ),
                          const SizedBox(height: 24),
                          const AppHeader(title: '常用功能', icon: Icons.grid_view_rounded),
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final crossAxisCount = Responsive.getAdaptiveColumnCount(context, base: 2);
                              final childAspectRatio = Responsive.getChildAspectRatio(context);

                              return GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: AppSpacing.md,
                                crossAxisSpacing: AppSpacing.md,
                                childAspectRatio: childAspectRatio,
                                children: [
                                  _ActionCardM3(
                                    label: '按章节学习',
                                    icon: Icons.menu_book_rounded,
                                    color: theme.colorScheme.primaryContainer,
                                    onTap: current == null ? null : () => Navigator.pushNamed(context, '/chapters'),
                                  ),
                                  _ActionCardM3(
                                    label: '错题本',
                                    icon: Icons.error_outline_rounded,
                                    color: theme.colorScheme.secondaryContainer,
                                    onTap: current == null ? null : () => Navigator.pushNamed(context, '/wrong'),
                                  ),
                                  _ActionCardM3(
                                    label: '全局搜索',
                                    icon: Icons.search_rounded,
                                    color: theme.colorScheme.tertiaryContainer,
                                    onTap: current == null ? null : () => Navigator.pushNamed(context, '/search'),
                                  ),
                                  _ActionCardM3(
                                    label: '统计图表',
                                    icon: Icons.bar_chart_rounded,
                                    color: theme.colorScheme.surfaceContainerHighest,
                                    onTap: current == null ? null : () => Navigator.pushNamed(context, '/stats'),
                                  ),
                                ],
                              );
                            },
                          ),
                          if (current == null) ...[
                            const SizedBox(height: 32),
                            AppEmptyState(
                              icon: Icons.storage_rounded,
                              title: '还没有导入题库',
                              subtitle: '请先前往"题库管理"导入 .db 文件。',
                              action: AppButton(
                                onPressed: () => Navigator.pushNamed(context, '/database'),
                                label: '前往管理',
                                icon: Icons.settings_rounded,
                              ),
                            ),
                          ],
                          const SizedBox(height: 32),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LibrarySelector extends StatelessWidget {
  const _LibrarySelector({
    required this.libraries,
    required this.activeLibrary,
    required this.onSelect,
  });

  final List<LibraryInfo> libraries;
  final LibraryInfo? activeLibrary;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8.0, bottom: 8.0),
          child: Text('切换题库', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
        ),
        SizedBox(
          height: 60,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: libraries.length,
            itemBuilder: (context, index) {
              final lib = libraries[index];
              final isActive = lib.id == activeLibrary?.id;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(lib.sourceDbName),
                  selected: isActive,
                  onSelected: (selected) {
                    if (selected) onSelect(lib.id);
                  },
                  showCheckmark: false,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LibraryHeaderM3 extends StatelessWidget {
  const _LibraryHeaderM3({required this.libraryName});
  final String? libraryName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '当前题库',
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onPrimary.withOpacity(0.8)),
          ),
          const SizedBox(height: 8),
          Text(
            libraryName ?? '未导入',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: theme.colorScheme.onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.stats});
  final StudyStats stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 24) / 3;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            AppStatCard(label: '总题数', value: '${stats.totalQuestions}', width: itemWidth),
            AppStatCard(label: '待复习', value: '${stats.dueQuestions}', width: itemWidth, highlight: true),
            AppStatCard(label: '新题', value: '${stats.newQuestions}', width: itemWidth),
            AppStatCard(label: '已掌握', value: '${stats.knownQuestions}', width: itemWidth),
            AppStatCard(
              label: '错误率',
              value: '${stats.totalQuestions == 0 ? 0 : (stats.wrongQuestions * 100 ~/ stats.totalQuestions)}',
              unit: '%',
              width: itemWidth
            ),
            AppStatCard(label: '错题', value: '${stats.wrongQuestions}', width: itemWidth),
          ],
        );
      },
    );
  }
}

class _ActionCardM3 extends StatelessWidget {
  const _ActionCardM3({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
