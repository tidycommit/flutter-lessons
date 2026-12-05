import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_73_read_a_feature/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Read a feature';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 73);
    expect(lesson.notesAsset, '73-read-a-feature.md');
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

  group('73 How to read a feature package', () {
    const titles = [
      '1. Routes',
      '2. Screens',
      '3. Providers',
      '4. Repositories',
      '5. Tests and fakes',
    ];

    testWidgets('shows the five steps in order as buttons', (tester) async {
      await open(tester);
      expect(find.byType(FilledButton), findsNWidgets(5));
      final labels = tester
          .widgetList<FilledButton>(find.byType(FilledButton))
          .map((b) => (b.child! as Text).data)
          .toList();
      expect(labels, titles);
    });

    testWidgets('each button opens its note and file tree, then goes back', (
      tester,
    ) async {
      await open(tester);
      for (var i = 0; i < steps.length; i++) {
        await tester.tap(find.widgetWithText(FilledButton, titles[i]));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(AppBar, titles[i]), findsOneWidget);
        expect(find.text(steps[i].note), findsOneWidget);
        expect(find.text(steps[i].tree), findsOneWidget);
        expect(find.byTooltip('Lesson notes'), findsNothing);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(AppBar, expectedAppBarTitle),
          findsOneWidget,
        );
      }
    });

    testWidgets('step 1 points at routes.dart', (tester) async {
      await open(tester);
      await tester.tap(find.text('1. Routes'));
      await tester.pumpAndSettle();
      expect(find.textContaining('routes.dart'), findsOneWidget);
    });
  });
}
