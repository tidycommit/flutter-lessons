import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_83_connectivity_ui/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Offline banner';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    // A tall window, so the whole screen is built, including the rows
    // and status lines at the bottom.
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 83);
    expect(lesson.notesAsset, '83-connectivity-ui.md');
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

  group('83 Connectivity-aware UI', () {
    const banner = "You're offline — some actions are unavailable";

    FilledButton refresh(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    OutlinedButton add(WidgetTester tester) =>
        tester.widget<OutlinedButton>(find.byType(OutlinedButton));

    test('the fake reports changes on its stream', () async {
      final fake = FakeConnectivity();
      final seen = <bool>[];
      final sub = fake.onlineChanges.listen(seen.add);
      fake.setOnline(false);
      fake.setOnline(false); // no change, so no event
      fake.setOnline(true);
      await Future<void>.delayed(Duration.zero);
      expect(seen, [false, true]);
      expect(fake.isOnline, isTrue);
      await sub.cancel();
      fake.dispose();
    });

    testWidgets('starts online with two synced notes', (tester) async {
      await open(tester);
      expect(find.text(banner), findsNothing);
      expect(find.text('Simulate offline'), findsOneWidget);
      expect(find.text('Status: online'), findsOneWidget);
      expect(refresh(tester).onPressed, isNotNull);
      expect(add(tester).onPressed, isNotNull);
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Book dentist appointment'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_done_outlined), findsNWidgets(2));
    });

    testWidgets('an online add is synced right away', (tester) async {
      await open(tester);
      await tester.tap(find.text('Add note (queued)'));
      await tester.pumpAndSettle();
      expect(find.text('Note 1'), findsOneWidget);
      expect(find.text('pending'), findsNothing);
      expect(find.byIcon(Icons.cloud_done_outlined), findsNWidgets(3));
    });

    testWidgets('offline shows the banner, disables refresh, queues adds', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Simulate offline'));
      await tester.pumpAndSettle();
      expect(find.text(banner), findsOneWidget);
      expect(find.byType(MaterialBanner), findsOneWidget);
      expect(find.text('Status: offline'), findsOneWidget);
      expect(refresh(tester).onPressed, isNull);
      expect(add(tester).onPressed, isNotNull);

      await tester.tap(find.text('Add note (queued)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add note (queued)'));
      await tester.pumpAndSettle();
      expect(find.text('Note 1'), findsOneWidget);
      expect(find.text('Note 2'), findsOneWidget);
      expect(find.text('pending'), findsNWidgets(2));

      // Back online: the banner goes, but pending notes stay until refresh.
      await tester.tap(find.text('Simulate offline'));
      await tester.pumpAndSettle();
      expect(find.text(banner), findsNothing);
      expect(find.text('Status: online'), findsOneWidget);
      expect(refresh(tester).onPressed, isNotNull);
      expect(find.text('pending'), findsNWidgets(2));

      await tester.tap(find.text('Refresh from server'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('pending'), findsNothing);
      expect(find.byIcon(Icons.cloud_done_outlined), findsNWidgets(4));
    });
  });
}
