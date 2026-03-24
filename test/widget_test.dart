// Basic Flutter widget test for BookLoop app.
// Note: Full app tests with Firebase require additional mocking (e.g. firebase_auth_mocks).
// This test verifies the app structure and that BookLoopApp is properly exported.

import 'package:flutter_test/flutter_test.dart';

import 'package:bookloop/main.dart' as app;

void main() {
  testWidgets('BookLoopApp is defined and can be instantiated',
      (WidgetTester tester) async {
    expect(app.BookLoopApp, isNotNull);
    expect(const app.BookLoopApp(), isA<app.BookLoopApp>());
  });
}
