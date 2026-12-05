import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_71_design_system_checklist/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'UI checklist';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 71);
    expect(lesson.notesAsset, '71-design-system-checklist.md');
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

  group('71 Design-system checklist', () {
    testWidgets('lists the five checks, all off, with 0 of 5 done', (
      tester,
    ) async {
      await open(tester);
      expect(find.byType(SwitchListTile), findsNWidgets(5));
      for (final item in [
        'Uses shared button/field wrappers',
        'Colors/spacing from tokens or theme',
        'Errors via alert pattern; success via toast',
        'Semantics labels on icon-only controls',
        'Layout checked at compact + expanded widths',
      ]) {
        expect(find.text(item), findsOneWidget);
      }
      for (final tile in tester.widgetList<SwitchListTile>(
        find.byType(SwitchListTile),
      )) {
        expect(tile.value, isFalse);
      }
      expect(find.text('0 of 5 done'), findsOneWidget);
    });

    testWidgets('flipping switches updates the counter up to 5 of 5', (
      tester,
    ) async {
      await open(tester);
      final tiles = find.byType(SwitchListTile);
      await tester.tap(tiles.at(0));
      await tester.pump();
      expect(find.text('1 of 5 done'), findsOneWidget);
      await tester.tap(tiles.at(1));
      await tester.pump();
      expect(find.text('2 of 5 done'), findsOneWidget);
      for (var i = 2; i < 5; i++) {
        await tester.tap(tiles.at(i));
        await tester.pump();
      }
      expect(find.text('5 of 5 done'), findsOneWidget);
      await tester.tap(tiles.at(0));
      await tester.pump();
      expect(find.text('4 of 5 done'), findsOneWidget);
    });

    testWidgets('the checks reset when the screen is opened again', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byType(SwitchListTile).first);
      await tester.pump();
      expect(find.text('1 of 5 done'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(find.text('0 of 5 done'), findsOneWidget);
    });
  });
}
