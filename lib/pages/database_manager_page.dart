import 'dart:io' show Platform;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../models/library_info.dart';

class DatabaseManagerPage extends StatefulWidget {
  const DatabaseManagerPage({super.key});

  @override
  State<DatabaseManagerPage> createState() => _DatabaseManagerPageState();
}

class _DatabaseManagerPageState extends State<DatabaseManagerPage> {
  bool _isPicking = false;
  static const _safChannel = MethodChannel('com.example.local_study_cards/pick_file');

  Future<void> _pickAndImport(BuildContext context) async {
    if (_isPicking) return;
    setState(() => _isPicking = true);

    try {
      final scope = AppScope.of(context);

      if (kIsWeb) {
        // Web 端专有逻辑：必须使用 bytes
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['db'],
          withData: true,
        );
        if (result == null || result.files.isEmpty) return;

        final file = result.files.single;
        if (file.bytes == null) throw '无法获取文件数据。';

        await scope.store.importLibraryFromBytes(
          fileName: file.name,
          bytes: file.bytes!,
        );
      } else if (Platform.isAndroid) {
        // Android 端：使用原生 SAF
        final path = await _safChannel.invokeMethod<String>('pickFile');
        if (path == null) return;
        if (!path.toLowerCase().endsWith('.db')) throw '请选择 .db 结尾的题库文件。';
        await scope.store.importLibraryFromPath(path);
      } else {
        // Windows 端
        final result = await FilePicker.platform.pickFiles(
          type: FileType.any,
        );
        final path = result?.files.single.path;
        if (path == null) return;
        if (!path.toLowerCase().endsWith('.db')) throw '请选择 .db 结尾的题库文件。';
        await scope.store.importLibraryFromPath(path);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('题库已导入。')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('导入失败：$e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('题库管理'),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                FilledButton.icon(
                  onPressed: _isPicking ? null : () => _pickAndImport(context),
                  icon: _isPicking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.add_rounded),
                  label: Text(_isPicking ? '正在调起系统选择器...' : '导入新题库 (.db)'),
                ),
                const SizedBox(height: 24),
                if (kIsWeb)
                  Card(
                    color: theme.colorScheme.tertiaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(Icons.lightbulb_outline, color: theme.colorScheme.onTertiaryContainer),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'Web 端通过浏览器运行，题库文件仅存储在当前会话的内存中，刷新页面后需要重新导入。',
                              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onTertiaryContainer),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text('已导入题库', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                AnimatedBuilder(
                  animation: scope.store,
                  builder: (context, _) {
                    final libraries = scope.store.libraries;
                    if (libraries.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            children: [
                              Icon(Icons.storage_rounded, size: 48, color: theme.colorScheme.outline),
                              const SizedBox(height: 16),
                              Text('暂无题库，请点击上方按钮开始导入', style: TextStyle(color: theme.colorScheme.outline)),
                            ],
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: libraries
                          .map(
                            (library) => Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              color: library.isActive ? theme.colorScheme.primaryContainer : null,
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                title: Text(library.sourceDbName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(
                                  library.importedPath,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                                leading: Icon(
                                  library.isActive ? Icons.check_circle_rounded : Icons.inventory_2_rounded,
                                  color: library.isActive ? theme.colorScheme.primary : null,
                                ),
                                trailing: PopupMenuButton(
                                  itemBuilder: (context) => [
                                    if (!library.isActive)
                                      PopupMenuItem(
                                        onTap: () => scope.store.setActiveLibrary(library.id),
                                        child: const Text('激活使用'),
                                      ),
                                    PopupMenuItem(
                                      onTap: () => scope.store.deleteLibrary(library.id),
                                      child: const Text('彻底删除', style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),
                AnimatedBuilder(
                  animation: scope.store,
                  builder: (context, _) {
                    final active = scope.store.activeLibrary;
                    if (active == null) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('当前题库详情', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        _TableNamesWidget(key: ValueKey(active.id), library: active),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableNamesWidget extends StatefulWidget {
  const _TableNamesWidget({super.key, required this.library});
  final LibraryInfo library;

  @override
  State<_TableNamesWidget> createState() => _TableNamesWidgetState();
}

class _TableNamesWidgetState extends State<_TableNamesWidget> {
  List<String>? _tables;
  String? _error;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final scope = AppScope.of(context);
      final tables = await scope.studyService.loadTableNames(widget.library);
      if (!mounted) return;
      setState(() {
        _tables = tables;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('加载题库失败', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ),
        ),
      );
    }
    if (_tables == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('表扫描结果', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('表数量：${_tables!.length}'),
            const SizedBox(height: 8),
            ..._tables!.map((table) => Text(table)),
          ],
        ),
      ),
    );
  }
}
