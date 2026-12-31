// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rutina_fitness/app/rutina_fitness_app.dart';

void main() {
  testWidgets('starts on the sign-in screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: RutinaFitnessApp()));
    await tester.pumpAndSettle();

    expect(find.text('Rutina Fitness'), findsOneWidget);
    expect(find.byKey(const Key('auth-email')), findsOneWidget);
  });
}
