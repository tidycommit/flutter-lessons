import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_84_conflict_resolution/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Conflicts';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    // A tall window, so the whole screen is built, including the rows
    // and status lines at the bottom.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 84);
    expect(lesson.notesAsset, '84-conflict-resolution.md');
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
    final appBar = tester.widget<AppBar>(find.byType(AppBar).first);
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

  group('84 Conflict resolution basics', () {
    final base = Note(
      title: 'Groceries',
      body: 'Milk and eggs',
      pinned: false,
      updatedAt: DateTime(2026, 12, 21, 9),
    );
    final local = base.copyWith(
      title: 'Weekend groceries',
      updatedAt: DateTime(2026, 12, 21, 10, 5),
    );
    final server = base.copyWith(
      body: 'Milk, eggs and bread',
      updatedAt: DateTime(2026, 12, 21, 10, 12),
    );

    test('last write wins keeps the newer whole record', () {
      final winner = lastWriteWins(local, server);
      expect(winner.title, 'Groceries');
      expect(winner.body, 'Milk, eggs and bread');
      final newerLocal = local.copyWith(updatedAt: DateTime(2026, 12, 21, 11));
      expect(lastWriteWins(newerLocal, server).title, 'Weekend groceries');
    });

    test('field merge takes each field from the side that changed it', () {
      final merged = fieldMerge(base, local, server);
      expect(merged.title, 'Weekend groceries');
      expect(merged.body, 'Milk, eggs and bread');
      expect(merged.pinned, isFalse);
      expect(merged.updatedAt, server.updatedAt);
    });

    test('explain describes what was kept or lost', () {
      expect(
        explain(Strategy.lastWriteWins, base, local, server),
        'Server was newer; local title change lost',
      );
      expect(
        explain(Strategy.fieldMerge, base, local, server),
        'Merged: local title + server body',
      );
      final newerLocal = local.copyWith(updatedAt: DateTime(2026, 12, 21, 11));
      expect(
        explain(Strategy.lastWriteWins, base, newerLocal, server),
        'Local was newer; server body change lost',
      );
    });

    test('formatTime uses a 12-hour clock', () {
      expect(formatTime(DateTime(2026, 12, 21, 10, 5)), '10:05 AM');
      expect(formatTime(DateTime(2026, 12, 21, 0, 7)), '12:07 AM');
      expect(formatTime(DateTime(2026, 12, 21, 13, 30)), '1:30 PM');
    });

    testWidgets('starts with the two copies and no result', (tester) async {
      await open(tester);
      expect(find.text('Local (offline edit)'), findsOneWidget);
      expect(find.text('Server'), findsOneWidget);
      expect(find.text('Result'), findsNothing);
      expect(find.text('10:05 AM'), findsOneWidget);
      expect(find.text('10:12 AM'), findsOneWidget);
      expect(find.text('Weekend groceries'), findsOneWidget);
      expect(find.text('Milk, eggs and bread'), findsOneWidget);
      expect(find.text('changed'), findsNWidgets(2));
      expect(find.text('Last write wins'), findsOneWidget);
      expect(find.text('Field merge'), findsOneWidget);
      expect(find.byTooltip('Reset'), findsOneWidget);
    });

    testWidgets('last write wins keeps the newer server copy', (tester) async {
      await open(tester);
      await tester.tap(find.text('Resolve'));
      await tester.pumpAndSettle();
      expect(find.text('Result'), findsOneWidget);
      expect(
        find.text('Server was newer; local title change lost'),
        findsOneWidget,
      );
      expect(find.text('Weekend groceries'), findsOneWidget);
    });

    testWidgets('field merge keeps the local title and the server body', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Resolve'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Field merge'));
      await tester.pumpAndSettle();
      // Changing the strategy clears the old result.
      expect(find.text('Result'), findsNothing);
      await tester.tap(find.text('Resolve'));
      await tester.pumpAndSettle();
      expect(find.text('Merged: local title + server body'), findsOneWidget);
      expect(find.text('Weekend groceries'), findsNWidgets(2));
      expect(find.text('Milk, eggs and bread'), findsNWidgets(2));
    });

    testWidgets('when both sides change the title, merge asks the user', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Field merge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit server title'));
      await tester.pumpAndSettle();
      expect(find.text('Shopping list'), findsOneWidget);
      await tester.tap(find.text('Resolve'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Both changed the title; ask the user.'),
        findsOneWidget,
      );
    });

    testWidgets('a newer local copy wins with last write wins', (tester) async {
      await open(tester);
      // Each local edit moves the local time to 10:23 AM or later.
      await tester.tap(find.text('Edit local title'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resolve'));
      await tester.pumpAndSettle();
      expect(
        find.text('Local was newer; server body change lost'),
        findsOneWidget,
      );
    });

    testWidgets('reset returns to the starting conflict', (tester) async {
      await open(tester);
      await tester.tap(find.text('Edit server title'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resolve'));
      await tester.pumpAndSettle();
      expect(find.text('Result'), findsOneWidget);
      await tester.tap(find.byTooltip('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Result'), findsNothing);
      expect(find.text('Shopping list'), findsNothing);
      expect(find.text('Weekend groceries'), findsOneWidget);
      expect(find.text('10:05 AM'), findsOneWidget);
    });
  });
}
