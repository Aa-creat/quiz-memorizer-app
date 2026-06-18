import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/library_info.dart';

class DatabaseManagerPage extends StatelessWidget {
  const DatabaseManagerPage({super.key});

  Future<void> _pickAndImport(BuildContext context) async {
    final scope = AppScope.of(context);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['db'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.single;
    try {
      if (kIsWeb) {
        if (file.bytes != null) {
          await scope.store.importLibraryFromBytes(fileName: file.name, bytes: file.bytes!);
        } else {
          throw StateError('无法读取文件数据。');
        }
      } else {
        final path = file.path;
        if (path != null) {
          await scope.store.importLibraryFromPath(path);
        } else if (file.bytes != null) {
          await scope.store.importLibraryFromBytes(fileName: file.name, bytes: file.bytes!);
        } else {
          throw StateError('无法读取所选文件。');
        }
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('题库已导入。')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('导入失败：$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('题库管理')),
      body: AnimatedBuilder(
        animation: scope.store,
        builder: (context, _) {
          final libraries = scope.store.libraries;
          final active = scope.store.activeLibrary;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton.icon(
                onPressed: () => _pickAndImport(context),
                icon: const Icon(Icons.upload_file),
                label: const Text('导入 .db 文件'),
              ),
              const SizedBox(height: 16),
              if (kIsWeb)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Web 端通过浏览器运行，题库文件仅存储在当前会话的内存中，刷新页面后需要重新导入。',
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('已导入题库', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      if (libraries.isEmpty)
                        const Text('暂无题库。')
                      else
                        ...libraries.map(
                          (library) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(library.sourceDbName),
                            subtitle: Text(library.importedPath),
                            leading: Icon(
                              library.isActive ? Icons.check_circle : Icons.storage_outlined,
                              color: library.isActive ? Colors.green : null,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!library.isActive)
                                  TextButton(
                                    onPressed: () => scope.store.setActiveLibrary(library.id),
                                    child: const Text('切换'),
                                  ),
                                TextButton(
                                  onPressed: () => scope.store.deleteLibrary(library.id),
                                  child: const Text('删除'),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (active != null)
                _TableNamesWidget(key: ValueKey(active.id), library: active),
            ],
          );
        },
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
