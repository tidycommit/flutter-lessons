import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_81_optimistic_ui/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Optimistic UI';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 81);
    expect(lesson.notesAsset, '81-optimistic-ui.md');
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

  group('81 Optimistic updates with rollback', () {
    const second = Duration(seconds: 1);

    CheckboxListTile row(WidgetTester tester, String title) =>
        tester.widget<CheckboxListTile>(
          find.widgetWithText(CheckboxListTile, title),
        );

    Future<void> finishSave(WidgetTester tester) async {
      await tester.pump(second);
      await tester.pumpAndSettle();
    }

    testWidgets('starts with three unchecked tasks and the switch off', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Fail next save'), findsOneWidget);
      expect(
        find.text('Make the next save fail to see a rollback'),
        findsOneWidget,
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      for (final title in ['Buy groceries', 'Write report', 'Call plumber']) {
        expect(row(tester, title).value, isFalse);
      }
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a tap checks the row at once and saves in the background', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Buy groceries'));
      await tester.pump();
      expect(row(tester, 'Buy groceries').value, isTrue);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // Extra taps while saving are ignored.
      await tester.tap(find.text('Buy groceries'), warnIfMissed: false);
      await tester.pump();
      expect(row(tester, 'Buy groceries').value, isTrue);
      await finishSave(tester);
      expect(row(tester, 'Buy groceries').value, isTrue);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      final title = tester.widget<Text>(find.text('Buy groceries'));
      expect(title.style?.decoration, TextDecoration.lineThrough);

      await tester.tap(find.text('Buy groceries'));
      await tester.pump();
      expect(row(tester, 'Buy groceries').value, isFalse);
      await finishSave(tester);
      expect(row(tester, 'Buy groceries').value, isFalse);
    });

    testWidgets('a failed save rolls back and shows a SnackBar', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Buy groceries'));
      await finishSave(tester);
      await tester.tap(find.text('Fail next save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Write report'));
      await tester.pump();
      expect(row(tester, 'Write report').value, isTrue);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await finishSave(tester);
      expect(row(tester, 'Write report').value, isFalse);
      expect(row(tester, 'Buy groceries').value, isTrue);
      expect(row(tester, 'Call plumber').value, isFalse);
      expect(find.text('Could not save; change undone'), findsOneWidget);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // The failure was used up, so the next save succeeds.
      await tester.tap(find.text('Write report'));
      await finishSave(tester);
      expect(row(tester, 'Write report').value, isTrue);
    });

    test('toggleDone rolls back exactly to the snapshot on failure', () async {
      final api = FakeTasksApi()..failNext = true;
      final container = ProviderContainer(
        overrides: [tasksApiProvider.overrideWithValue(api)],
      );
      addTearDown(container.dispose);
      final before = container.read(tasksProvider);
      await expectLater(
        container.read(tasksProvider.notifier).toggleDone(2),
        throwsA(isA<SaveFailed>()),
      );
      final after = container.read(tasksProvider);
      expect(after.map((t) => t.done), before.map((t) => t.done));
      expect(after.every((t) => !t.pending), isTrue);
    });
  });
}
