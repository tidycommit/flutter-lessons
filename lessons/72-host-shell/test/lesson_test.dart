import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_72_host_shell/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Host shell';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 72);
    expect(lesson.notesAsset, '72-host-shell.md');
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

  group('72 Host shell responsibilities', () {
    testWidgets('draws the shell box with Feature A and Feature B cards', (
      tester,
    ) async {
      await open(tester);
      expect(find.byType(Card), findsNWidgets(3));
      expect(find.widgetWithText(ListTile, 'Host shell'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Feature A'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Feature B'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNWidgets(3));
    });

    testWidgets('the shell card lists what the shell owns', (tester) async {
      await open(tester);
      await tester.tap(find.widgetWithText(ListTile, 'Host shell'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Host shell'), findsOneWidget);
      expect(find.text('Owns:'), findsOneWidget);
      for (final item in [
        'Theme',
        'Auth session',
        'Root router',
        'Tab chrome',
        'Global logging',
        'Dependency overrides',
      ]) {
        expect(find.text(item), findsOneWidget);
      }
    });

    testWidgets('a feature card lists its screens and feature routes', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.widgetWithText(ListTile, 'Feature B'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Feature B'), findsOneWidget);
      expect(find.text('Its screens'), findsOneWidget);
      expect(find.text('Its feature routes'), findsOneWidget);
      expect(find.text('Theme'), findsNothing);
    });

    testWidgets('the pushed page has a back arrow that returns', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.widgetWithText(ListTile, 'Feature A'));
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), findsOneWidget);
      // The pushed page has no info action of its own.
      expect(find.byTooltip('Lesson notes'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, expectedAppBarTitle), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
    });
  });
}
