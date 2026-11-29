import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_68_mocktail/main.dart';
import 'package:mocktail/mocktail.dart';

class MockTodoRepository extends Mock implements TodoRepository {}

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'mocktail';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 68);
    expect(lesson.notesAsset, '68-mocktail.md');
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

  group('68 mocktail repository tests', () {
    testWidgets('Run scenario toggles the narrated pass and fail result', (
      tester,
    ) async {
      await open(tester);
      expect(
        find.text('Press "Run scenario" to simulate the test.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Run scenario'));
      await tester.pumpAndSettle();
      expect(
        find.text('FAIL: expected fetch() once, was called 0 times'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Run scenario'));
      await tester.pumpAndSettle();
      expect(
        find.text('PASS: fetch() called once, 2 items loaded'),
        findsOneWidget,
      );
    });

    test('loads todos from the repo', () async {
      final repo = MockTodoRepository();
      when(() => repo.fetch())
          .thenAnswer((_) async => ['Buy milk', 'Walk dog']);

      final notifier = TodoNotifier(repo);
      await notifier.load();

      expect(notifier.items, ['Buy milk', 'Walk dog']);
      verify(() => repo.fetch()).called(1);
    });
  });
}
