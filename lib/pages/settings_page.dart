import 'package:flutter/material.dart';

import '../app_scope.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListenableBuilder(
        listenable: scope.store,
        builder: (context, _) {
          final settings = scope.store.settings;
          final activeLibrary = scope.store.activeLibrary;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('字体大小：${settings.fontScale.toStringAsFixed(1)}'),
              Slider(
                min: 0.8,
                max: 1.4,
                divisions: 6,
                value: settings.fontScale,
                onChanged: (value) => scope.store.updateSettings(settings.copyWith(fontScale: value)),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: settings.themeMode,
                decoration: const InputDecoration(labelText: '主题模式'),
                items: const [
                  DropdownMenuItem(value: 'system', child: Text('跟随系统')),
                  DropdownMenuItem(value: 'light', child: Text('浅色')),
                  DropdownMenuItem(value: 'dark', child: Text('深色')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    scope.store.updateSettings(settings.copyWith(themeMode: value));
                  }
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: settings.forgettingCurveAlgo,
                decoration: const InputDecoration(labelText: '遗忘曲线算法'),
                items: const [
                  DropdownMenuItem(value: 'sm2', child: Text('SM-2 (SuperMemo)')),
                  DropdownMenuItem(value: 'ebbinghaus', child: Text('艾宾浩斯 (Ebbinghaus)')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    scope.store.updateSettings(settings.copyWith(forgettingCurveAlgo: value));
                  }
                },
              ),
              const SizedBox(height: 8),
              Text('每日复习上限：${settings.dailyReviewLimit}'),
              Slider(
                min: 20,
                max: 500,
                divisions: 24,
                value: settings.dailyReviewLimit.toDouble(),
                onChanged: (value) =>
                    scope.store.updateSettings(settings.copyWith(dailyReviewLimit: value.round())),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: activeLibrary == null
                    ? null
                    : () async {
                        await scope.studyService.resetAllProgress(activeLibrary);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('学习记录已清空。')),
                          );
                        }
                      },
                child: const Text('清空当前题库学习记录'),
              ),
            ],
          );
        },
      ),
    );
  }
}
