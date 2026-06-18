import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../models/deck_request.dart';
import '../models/question_card.dart';
import '../widgets/answer_panel.dart';
import '../widgets/option_selector.dart';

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

    setState(() {
      _submitted = true;
      _lastAnswerCorrect = isCorrect;
      _feedbackMessage = isCorrect ? '回答正确！' : '回答错误';
    });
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.request.title),
        actions: [
          if (_current != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  '${_index + 1} / ${_deck.length}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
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
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_submitted)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _lastAnswerCorrect
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      _lastAnswerCorrect ? Icons.check_circle : Icons.cancel,
                      color: _lastAnswerCorrect ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 8),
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
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: !_submitted
                      ? FilledButton(
                          onPressed: _selectedOptions.isEmpty ? null : _submitAnswer,
                          child: const Text('提交答案'),
                        )
                      : FilledButton(
                          onPressed: _next,
                          child: const Text('下一题'),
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
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text(_error!));
    }
    if (_current == null) {
      return const Center(child: Text('当前队列已完成'));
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
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Chip(label: card.displayChapter),
                    _Chip(label: '题号 ${card.questionNo ?? card.rowId}'),
                    if (card.questionType.isNotEmpty) _Chip(label: card.questionType),
                    if (card.isMultiChoice) const _Chip(label: '多选'),
                  ],
                ),
                const SizedBox(height: 16),
                SelectionArea(
                  child: Text(card.stem, style: Theme.of(context).textTheme.titleMedium),
                ),
                const SizedBox(height: 16),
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
          const SizedBox(height: 12),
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
    return Chip(label: Text(label));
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
