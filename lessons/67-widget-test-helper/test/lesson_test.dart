import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_67_widget_test_helper/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Widget tests';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 67);
    expect(lesson.notesAsset, '67-widget-test-helper.md');
  });

  test('the notes start with the lesson heading', () {
    final firstLine = File(lesson.notesAsset).readAsLinesSync().first;
    expect(firstLine, '# ${lesson.heading}');
  });

  testWidgets("opens with its snippet's AppBar and the info button", (
    tester,
  ) async {
    await open(tester);
    expect(tester.takeException(), isNull);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect((appBar.title! as Text).data, expectedAppBarTitle);
    // All snippets use default AppBar styling.
    expect(appBar.backgroundColor, isNull);
    expect(appBar.foregroundColor, isNull);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Lesson notes'),
      ),
      findsOneWidget,
    );
    // The lesson is the app's first screen, so there is nothing to go
    // back to.
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('the info button shows the lesson notes', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Lesson notes'));
    await tester.pumpAndSettle();
    expect(find.text(lesson.heading), findsOneWidget);
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.widgetWithText(AppBar, expectedAppBarTitle), findsOneWidget);
  });

  group('67 Widget test pump helper', () {
    testWidgets('shows the helper, sample widget, and test source', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('The helper'), findsOneWidget);
      expect(
        find.textContaining('Widget testApp(Widget child)'),
        findsOneWidget,
      );
      expect(find.text('Sample widget under test'), findsOneWidget);
      expect(find.text('Taps: 0'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Tap me'), findsOneWidget);
      expect(find.text('The test'), findsOneWidget);
      expect(
        find.textContaining("testWidgets('counter increments'"),
        findsOneWidget,
      );
    });

    testWidgets('Tap me increments the sample counter', (tester) async {
      await open(tester);
      await tester.tap(find.text('Tap me'));
      await tester.pumpAndSettle();
      expect(find.text('Taps: 1'), findsOneWidget);
    });

    testWidgets('testApp helper pumps SampleCounter for a widget test', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const SampleCounter()));
      expect(find.text('Taps: 0'), findsOneWidget);
      await tester.tap(find.text('Tap me'));
      await tester.pumpAndSettle();
      expect(find.text('Taps: 1'), findsOneWidget);
    });
  });
}
