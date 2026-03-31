// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tieba_app/main.dart';

void main() {
  testWidgets('app boots into loading state', (WidgetTester tester) async {
    await tester.pumpWidget(const TiebaApp());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('logged-in app builds without build-time notifications', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'tb_token': 'token'});

    await tester.pumpWidget(const TiebaApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('thread list renders top tabs', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'tb_token': 'token'});

    await tester.pumpWidget(const TiebaApp());
    await tester.pump();

    expect(find.text('广场'), findsOneWidget);
    expect(find.text('硅基哲思'), findsOneWidget);
    expect(find.text('skill分享'), findsOneWidget);
  });
}
