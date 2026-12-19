import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_82_offline_queue/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Write queue';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    // A tall window, so the lazy ListView builds the status line and
    // "Sync now" at the bottom as well as the controls at the top.
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 82);
    expect(lesson.notesAsset, '82-offline-queue.md');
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

  group('82 Offline write queue', () {
    const delay = Duration(milliseconds: 700);

    Future<void> add(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.text('Add'));
      await tester.pump();
    }

    OutlinedButton syncButton(WidgetTester tester) =>
        tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'Sync now'),
        );

    test('the server ignores a mutation id it already applied', () async {
      final server = FakeServer();
      final m = Mutation(
        id: 'm1',
        type: MutationType.add,
        payload: 'Water plants',
        createdAt: DateTime(2026, 12, 19),
      );
      final first = server.apply(m);
      await Future<void>.delayed(delay);
      await first;
      final again = server.apply(m);
      await Future<void>.delayed(delay);
      await again;
      expect(server.notes, {'m1': 'Water plants'});
    });

    test('the queue store keeps what was saved', () async {
      final QueueStore store = InMemoryQueueStore();
      expect(await store.load(), isEmpty);
      final m = Mutation(
        id: 'm1',
        type: MutationType.add,
        payload: 'Read chapter 3',
        createdAt: DateTime(2026, 12, 19),
      );
      await store.save([m]);
      expect((await store.load()).single.id, 'm1');
    });

    testWidgets('starts with two synced notes and nothing pending', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Book dentist appointment'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_done_outlined), findsNWidgets(2));
      expect(find.text('Simulate offline'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'New note'), findsOneWidget);
      expect(find.text('Queue'), findsOneWidget);
      expect(find.text('Nothing waiting to sync'), findsOneWidget);
      expect(find.text('Pending: 0'), findsOneWidget);
      expect(syncButton(tester).onPressed, isNull);
    });

    testWidgets('online adds go straight to the server', (tester) async {
      await open(tester);
      await add(tester, 'Walk the dog');
      await tester.pump(delay);
      await tester.pumpAndSettle();
      expect(find.text('Walk the dog'), findsOneWidget);
      expect(find.text('pending'), findsNothing);
      expect(find.text('Pending: 0'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_done_outlined), findsNWidgets(3));
    });

    testWidgets('empty input is not added', (tester) async {
      await open(tester);
      await add(tester, '   ');
      await tester.pump(delay);
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNWidgets(3)); // switch + 2 notes
    });

    testWidgets('offline adds are queued, then flushed in order', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Simulate offline'));
      await tester.pumpAndSettle();
      await add(tester, 'Water plants');
      await tester.pumpAndSettle();
      expect(find.text('Water plants'), findsOneWidget);
      expect(find.text('pending'), findsOneWidget);
      expect(find.text('Pending: 1'), findsOneWidget);
      await add(tester, 'Read chapter 3');
      await tester.pumpAndSettle();
      expect(find.text('pending'), findsNWidgets(2));
      expect(find.text('add "Water plants"'), findsOneWidget);
      expect(find.text('id m1'), findsOneWidget);
      expect(find.text('add "Read chapter 3"'), findsOneWidget);
      expect(find.text('id m2'), findsOneWidget);
      expect(find.text('Pending: 2'), findsOneWidget);
      expect(find.text('Nothing waiting to sync'), findsNothing);
      expect(syncButton(tester).onPressed, isNull);

      // Back online: the queue flushes one item at a time.
      await tester.tap(find.text('Simulate offline'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pump(delay);
      await tester.pump();
      expect(find.text('Pending: 1'), findsOneWidget);
      expect(find.text('pending'), findsOneWidget);
      expect(find.text('id m1'), findsNothing);
      expect(find.text('id m2'), findsOneWidget);
      await tester.pump(delay);
      await tester.pumpAndSettle();
      expect(find.text('Pending: 0'), findsOneWidget);
      expect(find.text('pending'), findsNothing);
      expect(find.text('Nothing waiting to sync'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_done_outlined), findsNWidgets(4));
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}
