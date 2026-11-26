import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:local_study_cards/app.dart';

void main() {
  testWidgets('App launches without error', (WidgetTester tester) async {
    await tester.pumpWidget(const LocalStudyCardsApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
