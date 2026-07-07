import 'package:flutter/material.dart';

import '../models/question_card.dart';
import 'answer_panel.dart';
import '../design_system/tokens/radius.dart';
import '../design_system/tokens/spacing.dart';

class QuestionCardView extends StatelessWidget {
  const QuestionCardView({
    super.key,
    required this.card,
    this.showAnalysis = false,
  });

  final QuestionCard card;
  final bool showAnalysis;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.xlBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SelectionArea(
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
              const SizedBox(height: AppSpacing.md),
              Text(
                card.stem,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (card.optionA != null && card.optionA!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                _OptionText(letter: 'A', value: card.optionA!, highlight: card.answer.contains('A')),
                _OptionText(letter: 'B', value: card.optionB ?? '', highlight: card.answer.contains('B')),
                _OptionText(letter: 'C', value: card.optionC ?? '', highlight: card.answer.contains('C')),
                _OptionText(letter: 'D', value: card.optionD ?? '', highlight: card.answer.contains('D')),
                _OptionText(letter: 'E', value: card.optionE ?? '', highlight: card.answer.contains('E')),
                _OptionText(letter: 'F', value: card.optionF ?? '', highlight: card.answer.contains('F')),
              ],
              const SizedBox(height: AppSpacing.md),
              AnswerPanel(
                answer: card.answer,
                source: card.source,
                analysis: showAnalysis ? card.analysis : '',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionText extends StatelessWidget {
  const _OptionText({required this.letter, required this.value, required this.highlight});

  final String letter;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        '$letter. $value',
        style: TextStyle(
          fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
          color: highlight ? Colors.green.shade700 : null,
        ),
      ),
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
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdBorder,
      ),
    );
  }
}
