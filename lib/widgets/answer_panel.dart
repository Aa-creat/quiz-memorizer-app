import 'package:flutter/material.dart';

class AnswerPanel extends StatelessWidget {
  const AnswerPanel({
    super.key,
    required this.answer,
    required this.source,
    required this.analysis,
  });

  final String answer;
  final String source;
  final String analysis;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('答案：$answer', style: const TextStyle(fontWeight: FontWeight.bold)),
        if (source.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('出处：$source'),
        ],
        if (analysis.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('解析：$analysis'),
        ],
      ],
    );
  }
}
