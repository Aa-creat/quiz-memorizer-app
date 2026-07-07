import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../models/deck_request.dart';
import '../models/question_card.dart';
import '../widgets/answer_panel.dart';
import '../widgets/option_selector.dart';
import '../design_system/components/app_button.dart';
import '../design_system/tokens/radius.dart';
import '../design_system/tokens/spacing.dart';

import '../design_system/patterns/loading_states.dart';
import '../design_system/patterns/empty_states.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key, required this.request});

  final DeckRequest request;

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  final FocusNode _focusNode = FocusNode();
  bool _loading = true;
  String? _error;
  List<QuestionCard> _deck = [];
  int _index = 0;
  Set<String> _selectedOptions = {};
  bool _submitted = false;
  String _feedbackMessage = '';
  bool _lastAnswerCorrect = false;

  QuestionCard? get _current => _index < _deck.length ? _deck[_index] : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) {
      _loadDeck();
    }
  }

  Future<void> _loadDeck() async {
    try {
      final scope = AppScope.of(context);
      final library = scope.store.activeLibrary;
      if (library == null) {
        setState(() {
          _loading = false;
          _error = '请先导入题库。';
        });
        return;
      }

      final deck = await scope.studyService.loadDeck(
        library: library,
        request: widget.request,
        settings: scope.store.settings,
      );
      if (!mounted) return;
      setState(() {
        _deck = deck;
        _index = 0;
        _loading = false;
      });
      _focusNode.requestFocus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _toggleOption(String letter) {
    if (_submitted) return;
    setState(() {
      final card = _current;
      if (card == null) return;
      if (card.isMultiChoice) {
        if (_selectedOptions.contains(letter)) {
          _selectedOptions.remove(letter);
        } else {
          _selectedOptions.add(letter);
        }
      } else {
        _selectedOptions = {letter};
      }
    });
  }

  Future<void> _submitAnswer() async {
    if (_submitted) {
      _next();
      return;
    }
    if (_selectedOptions.isEmpty) return;

    final card = _current;
    final scope = AppScope.of(context);
    final library = scope.store.activeLibrary;
    if (card == null || library == null) return;

    try {
      final sortedSelected = _selectedOptions.toList()..sort();
      final selectedStr = sortedSelected.join('');
      final isCorrect = card.isCorrectAnswer(selectedStr);

      await scope.studyService.submitAnswer(
        library: library,
        card: card,
        selectedAnswer: selectedStr,
        isCorrect: isCorrect,
        settings: scope.store.settings,
      );

      // 通知 AppStore 数据已变更，以便首页同步刷新
      scope.store.notifyProgressChanged();

      if (mounted) {
        setState(() {
          _submitted = true;
          _lastAnswerCorrect = isCorrect;
          _feedbackMessage = isCorrect ? '回答正确！' : '回答错误';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('提交失败：$e')),
        );
      }
    }
  }

  void _next() {
    if (_index >= _deck.length - 1) {
      setState(() {
        _index = _deck.length;
        _submitted = false;
        _selectedOptions = {};
      });
      return;
    }
    setState(() {
      _index += 1;
      _submitted = false;
      _selectedOptions = {};
      _feedbackMessage = '';
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.request.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            if (_current != null)
              Text(
                '第 ${_index + 1} 题 / 共 ${_deck.length} 题',
                style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.secondary),
              ),
          ],
        ),
        actions: [
          if (_current != null)
            IconButton(
              icon: const Icon(Icons.info_outline_rounded),
              onPressed: () {},
            ),
        ],
      ),
      body: Shortcuts(
        shortcuts: {
          LogicalKeySet(LogicalKeyboardKey.keyA): const _SelectOptionIntent('A'),
          LogicalKeySet(LogicalKeyboardKey.keyB): const _SelectOptionIntent('B'),
          LogicalKeySet(LogicalKeyboardKey.keyC): const _SelectOptionIntent('C'),
          LogicalKeySet(LogicalKeyboardKey.keyD): const _SelectOptionIntent('D'),
          LogicalKeySet(LogicalKeyboardKey.enter): const _SubmitIntent(),
          LogicalKeySet(LogicalKeyboardKey.arrowRight): const _NextIntent(),
          LogicalKeySet(LogicalKeyboardKey.escape): const _BackIntent(),
        },
        child: Actions(
          actions: {
            _SelectOptionIntent: CallbackAction<_SelectOptionIntent>(
              onInvoke: (intent) => _toggleOption(intent.letter),
            ),
            _SubmitIntent: CallbackAction<_SubmitIntent>(
              onInvoke: (_) => _submitAnswer(),
            ),
            _NextIntent: CallbackAction<_NextIntent>(
              onInvoke: (_) => _submitted ? _next() : null,
            ),
            _BackIntent: CallbackAction<_BackIntent>(
              onInvoke: (_) => Navigator.maybePop(context),
            ),
          },
          child: Focus(
            autofocus: true,
            focusNode: _focusNode,
            child: _buildBody(context),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(colorScheme),
    );
  }

  Widget? _buildBottomBar(ColorScheme colorScheme) {
    if (_current == null || _loading || _error != null) return null;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_submitted)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: _lastAnswerCorrect
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: AppRadius.mdBorder,
                ),
                child: Row(
                  children: [
                    Icon(
                      _lastAnswerCorrect ? Icons.check_circle : Icons.cancel,
                      color: _lastAnswerCorrect ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _feedbackMessage,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _lastAnswerCorrect ? Colors.green.shade700 : Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: !_submitted
                      ? AppButton(
                          onPressed: _selectedOptions.isEmpty ? null : _submitAnswer,
                          label: '提交答案',
                          isFullWidth: true,
                        )
                      : AppButton(
                          onPressed: _next,
                          label: '下一题',
                          isFullWidth: true,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const AppLoadingIndicator(message: '正在加载题库...');
    }
    if (_error != null) {
      return AppEmptyState(
        icon: Icons.error_outline_rounded,
        title: '加载失败',
        subtitle: _error,
        action: AppButton(onPressed: _loadDeck, label: '重试'),
      );
    }
    if (_current == null) {
      return AppEmptyState(
        icon: Icons.check_circle_outline_rounded,
        title: '练习已完成',
        subtitle: '太棒了！你已经完成了本次所有题目。',
        action: AppButton(
          onPressed: () => Navigator.pop(context),
          label: '返回首页',
          icon: Icons.home_rounded,
        ),
      );
    }

    final card = _current!;
    final options = [
      if (card.optionA != null && card.optionA!.trim().isNotEmpty)
        MapEntry('A', card.optionA!),
      if (card.optionB != null && card.optionB!.trim().isNotEmpty)
        MapEntry('B', card.optionB!),
      if (card.optionC != null && card.optionC!.trim().isNotEmpty)
        MapEntry('C', card.optionC!),
      if (card.optionD != null && card.optionD!.trim().isNotEmpty)
        MapEntry('D', card.optionD!),
    ];

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.xlBorder),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _Chip(label: card.displayChapter),
                    _Chip(label: '题号 ${card.questionNo ?? card.rowId}'),
                    if (card.questionType.isNotEmpty) _Chip(label: card.questionType),
                    if (card.isMultiChoice) const _Chip(label: '多选'),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SelectionArea(
                  child: Text(card.stem, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: AppSpacing.lg),
                OptionSelector(
                  options: options,
                  selected: _selectedOptions,
                  isMultiChoice: card.isMultiChoice,
                  onToggle: _toggleOption,
                  disabled: _submitted,
                  correctAnswer: card.answer,
                  showResult: _submitted,
                ),
              ],
            ),
          ),
        ),
        if (_submitted) ...[
          const SizedBox(height: AppSpacing.md),
          AnswerPanel(
            answer: card.answer,
            source: card.source,
            analysis: card.analysis,
          ),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.mdBorder),
    );
  }
}

class _SelectOptionIntent extends Intent {
  const _SelectOptionIntent(this.letter);
  final String letter;
}

class _SubmitIntent extends Intent {
  const _SubmitIntent();
}

class _NextIntent extends Intent {
  const _NextIntent();
}

class _BackIntent extends Intent {
  const _BackIntent();
}
