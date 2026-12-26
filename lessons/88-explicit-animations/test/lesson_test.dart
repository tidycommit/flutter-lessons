import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_88_explicit_animations/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Controller';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    // The circle pulses forever, so pump fixed steps instead of settling.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 88);
    expect(lesson.notesAsset, '88-explicit-animations.md');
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

  group('88 Explicit animations with AnimationController', () {
    double barValue(WidgetTester tester) => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;

    double pulseScale(WidgetTester tester) {
      final transforms = tester.widgetList<Transform>(find.byType(Transform));
      return transforms.first.transform.getMaxScaleOnAxis();
    }

    testWidgets('the bar starts empty with Play, Pause and Reverse', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Play'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Reverse'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(barValue(tester), 0);
    });

    testWidgets('the circle pulses between scale 1.0 and 1.3', (tester) async {
      await open(tester);
      await tester.pump();
      final start = pulseScale(tester);
      await tester.pump(const Duration(milliseconds: 800));
      final peak = pulseScale(tester);
      expect(start, closeTo(1.0, 0.02));
      expect(peak, closeTo(1.3, 0.02));
      await tester.pump(const Duration(milliseconds: 800));
      expect(pulseScale(tester), closeTo(1.0, 0.02));
    });

    testWidgets('Play fills, Pause freezes, Reverse empties', (tester) async {
      await open(tester);

      await tester.tap(find.text('Play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
      final mid = barValue(tester);
      expect(mid, greaterThan(0.3));
      expect(mid, lessThan(0.7));

      await tester.tap(find.text('Pause'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(barValue(tester), closeTo(mid, 0.001));

      await tester.tap(find.text('Play'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(barValue(tester), 1);
      expect(find.text('100%'), findsOneWidget);

      await tester.tap(find.text('Reverse'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(barValue(tester), 0);
      expect(find.text('0%'), findsOneWidget);
    });

    testWidgets('leaving the screen disposes both controllers', (tester) async {
      await open(tester);
      await tester.tap(find.text('Play'));
      await tester.pump();
      // Replacing the app disposes the screen while animations run. A
      // controller that was not disposed would keep its ticker alive.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  });
}
