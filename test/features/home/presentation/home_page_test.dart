import 'package:driftlogapp/features/home/presentation/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the title and welcome message', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomePage()));

    expect(find.text('Driftlog'), findsOneWidget);
    expect(find.text('Welcome to Driftlog'), findsOneWidget);
  });
}
