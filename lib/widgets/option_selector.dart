import 'package:flutter/material.dart';

class OptionSelector extends StatelessWidget {
  const OptionSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.isMultiChoice,
    required this.onToggle,
    this.disabled = false,
    this.correctAnswer,
    this.showResult = false,
  });

  final List<MapEntry<String, String>> options;
  final Set<String> selected;
  final bool isMultiChoice;
  final void Function(String letter) onToggle;
  final bool disabled;
  final String? correctAnswer;
  final bool showResult;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: options.map((entry) {
        final letter = entry.key;
        final text = entry.value;
        final isSelected = selected.contains(letter);
        final isCorrect = correctAnswer != null && correctAnswer!.contains(letter);
        final isWrongSelection = showResult && isSelected && correctAnswer != null && !correctAnswer!.contains(letter);

        Color? bgColor;
        Color? borderColor;
        Color? fgColor;
        if (showResult) {
          if (isCorrect) {
            bgColor = Colors.green.withValues(alpha: 0.15);
            borderColor = Colors.green;
            fgColor = Colors.green.shade700;
          } else if (isWrongSelection) {
            bgColor = Colors.red.withValues(alpha: 0.15);
            borderColor = Colors.red;
            fgColor = Colors.red.shade700;
          }
        } else if (isSelected) {
          bgColor = colorScheme.primaryContainer;
          borderColor = colorScheme.primary;
          fgColor = colorScheme.onPrimaryContainer;
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: disabled ? null : () => onToggle(letter),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: borderColor ?? (isSelected ? colorScheme.primary : colorScheme.outlineVariant),
                    width: borderColor != null ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    _OptionIndicator(
                      letter: letter,
                      isSelected: isSelected,
                      isMultiChoice: isMultiChoice,
                      showResult: showResult,
                      isCorrect: isCorrect,
                      isWrongSelection: isWrongSelection,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          color: fgColor,
                          fontWeight: showResult && isCorrect ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _OptionIndicator extends StatelessWidget {
  const _OptionIndicator({
    required this.letter,
    required this.isSelected,
    required this.isMultiChoice,
    required this.showResult,
    required this.isCorrect,
    required this.isWrongSelection,
  });

  final String letter;
  final bool isSelected;
  final bool isMultiChoice;
  final bool showResult;
  final bool isCorrect;
  final bool isWrongSelection;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (showResult) {
      final icon = isCorrect
          ? Icons.check_circle
          : isWrongSelection
              ? Icons.cancel
              : Icons.radio_button_unchecked;
      final iconColor = isCorrect
          ? Colors.green
          : isWrongSelection
              ? Colors.red
              : colorScheme.onSurfaceVariant;
      return Icon(icon, color: iconColor, size: 24);
    }

    final icon = isMultiChoice
        ? (isSelected ? Icons.check_box : Icons.check_box_outline_blank)
        : (isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked);
    return Icon(
      icon,
      color: colorScheme.primary,
      size: 24,
    );
  }
}
