import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_89_hero_transitions/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Hero';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 89);
    expect(lesson.notesAsset, '89-hero-transitions.md');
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

  group('89 Hero transitions', () {
    testWidgets('lists four places, each with its own hero tag', (
      tester,
    ) async {
      await open(tester);
      for (final name in ['Forest', 'Ocean', 'Desert', 'City']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.byType(Hero), findsNWidgets(4));
      final tags = tester
          .widgetList<Hero>(find.byType(Hero))
          .map((h) => h.tag)
          .toSet();
      expect(tags, {
        'place-forest',
        'place-ocean',
        'place-desert',
        'place-city',
      });
      expect(tester.getSize(find.byType(PlaceBlock).first), const Size(56, 56));
    });

    testWidgets('tapping a row opens detail with the same hero tag', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Ocean'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      // Mid-flight, the hero is animating between the two screens.
      expect(find.byType(Hero), findsWidgets);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Ocean'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      expect(
        find.text(
          'Open water, rolling waves, and a horizon that never seems to end.',
        ),
        findsOneWidget,
      );
      final heroes = tester.widgetList<Hero>(find.byType(Hero)).toList();
      expect(heroes.any((h) => h.tag == 'place-ocean'), isTrue);
      final banner = tester.getSize(find.byType(PlaceBlock).last);
      expect(banner.height, 220);
    });

    testWidgets('back returns to the list', (tester) async {
      await open(tester);
      await tester.tap(find.text('City'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'City'), findsOneWidget);
      expect(
        find.text(
          'Busy streets, bright windows, and a skyline that lights up after dark.',
        ),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Hero'), findsOneWidget);
      expect(find.text('Forest'), findsOneWidget);
      expect(find.byType(Hero), findsNWidgets(4));
      expect(find.byType(BackButton), findsNothing);
    });
  });
}
