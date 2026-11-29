import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_65_logging/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'AppLog';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 65);
    expect(lesson.notesAsset, '65-logging.md');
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

  group('65 Logging without print', () {
    setUp(() {
      AppLog.lines.value = <String>[];
    });

    testWidgets('Debug, Info, and Error append tagged lines to the log', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('[DEBUG] Auth: token refreshed'), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Debug'));
      await tester.pumpAndSettle();
      expect(find.text('[DEBUG] Auth: token refreshed'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Info'));
      await tester.pumpAndSettle();
      expect(find.text('[INFO] NotesRepo: fetched 3 items'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Error'));
      await tester.pumpAndSettle();
      expect(find.text('[ERROR] Sync: timeout'), findsOneWidget);
    });
  });
}
