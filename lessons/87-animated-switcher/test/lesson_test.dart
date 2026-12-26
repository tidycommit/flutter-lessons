import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_87_animated_switcher/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Switcher';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 87);
    expect(lesson.notesAsset, '87-animated-switcher.md');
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(lesson.heading), findsOneWidget);
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.widgetWithText(AppBar, expectedAppBarTitle), findsOneWidget);
  });

  group('87 AnimatedSwitcher state transitions', () {
    // Lets switcher animations (300 ms) finish. Unlike pumpAndSettle, this
    // also works while the loading spinner is on screen.
    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }

    double fadeOf(WidgetTester tester, Finder f) {
      final fades = tester.widgetList<FadeTransition>(
        find.ancestor(of: f, matching: find.byType(FadeTransition)),
      );
      return fades.first.opacity.value;
    }

    testWidgets('starts on Loading with keys on and counter 0', (tester) async {
      await open(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(find.text('Use keys'), findsOneWidget);
      for (final label in ['Loading', 'Loaded', 'Error', '+1']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('status buttons change the display with a cross-fade', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Loaded'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      // Mid-transition both the old and the new child are on screen.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      final mid = fadeOf(tester, find.byIcon(Icons.check_circle));
      expect(mid, greaterThan(0));
      expect(mid, lessThan(1));
      await settle(tester);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.text('Loaded'), findsNWidgets(2)); // button + display

      await tester.tap(find.text('Error'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
      final mid2 = fadeOf(tester, find.text('Something went wrong'));
      expect(mid2, greaterThan(0));
      expect(mid2, lessThan(1));
      await settle(tester);
      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.byIcon(Icons.error), findsOneWidget);
      expect(find.text('Loaded'), findsOneWidget); // only the button
    });

    testWidgets('without keys, same-type states swap instantly', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byType(Switch));
      await settle(tester);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      await tester.tap(find.text('Loaded'));
      await settle(tester);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      // Loaded -> Error: same widget type (Column), no keys: instant swap.
      await tester.tap(find.text('Error'));
      await tester.pump();
      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(fadeOf(tester, find.text('Something went wrong')), 1);

      // Error -> Loaded: also same type, instant.
      await tester.tap(find.text('Loaded'));
      await tester.pump();
      expect(find.text('Something went wrong'), findsNothing);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      // Loaded -> Loading: different runtime type, so the spinner still
      // fades in, but the old child is dropped at once.
      await tester.tap(find.text('Loading'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final mid = fadeOf(tester, find.byType(CircularProgressIndicator));
      expect(mid, greaterThan(0));
      expect(mid, lessThan(1));
      await settle(tester);

      // Turn keys back on: Loaded -> Error cross-fades again.
      await tester.tap(find.byType(Switch));
      await settle(tester);
      await tester.tap(find.text('Loaded'));
      await settle(tester);
      await tester.tap(find.text('Error'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
      await settle(tester);
      expect(find.byIcon(Icons.check_circle), findsNothing);
    });

    testWidgets('+1 increments and slides the new number up', (tester) async {
      await open(tester);
      double dy(String s) => tester.getTopLeft(find.text(s)).dy;
      final rest = dy('0');

      await tester.tap(find.text('+1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('0'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      // Old "0" is moving up, new "1" is coming from below.
      expect(dy('0'), lessThan(rest));
      expect(dy('1'), greaterThan(rest));
      await settle(tester);
      expect(find.text('0'), findsNothing);
      expect(find.text('1'), findsOneWidget);
      expect(dy('1'), rest);

      await tester.tap(find.text('+1'));
      await settle(tester);
      expect(find.text('2'), findsOneWidget);
    });
  });
}
