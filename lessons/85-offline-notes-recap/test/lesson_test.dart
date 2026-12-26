import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_85_offline_notes_recap/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Offline notes';

/// Lets the fake network delays (700 ms each) and short animations finish.
Future<void> settleNetwork(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pumpAndSettle();
}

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
    // Let the cache load and the background refresh finish. The thin
    // progress bar animates while refreshing, so pump fixed steps.
    await settleNetwork(tester);
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 85);
    expect(lesson.notesAsset, '85-offline-notes-recap.md');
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
    await settleNetwork(tester);
    expect(find.text(lesson.heading), findsOneWidget);
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await settleNetwork(tester);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.widgetWithText(AppBar, expectedAppBarTitle), findsOneWidget);
  });

  group('85 Track H recap: offline-ready notes', () {
    Future<void> addNote(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.text('Add'));
      await tester.pump();
    }

    bool done(WidgetTester tester, String title) => tester
        .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, title))
        .value!;

    test('versioned JSON decode and migration', () {
      expect(decodeNotes(null), isEmpty);
      expect(decodeNotes('not json'), isEmpty);
      final v1 = decodeNotes(
        '{"schemaVersion":1,"notes":[{"id":"a","title":"Old"}]}',
      );
      expect(v1.single.title, 'Old');
      expect(v1.single.done, isFalse);
      final v2 = decodeNotes(
        '{"schemaVersion":2,"notes":[{"id":"a","title":"New","done":true,'
        '"updatedAt":"2026-12-21T18:00:00.000"}]}',
      );
      expect(v2.single.done, isTrue);
      expect(decodeNotes('{"schemaVersion":9,"notes":[]}'), isEmpty);
      expect(encodeNotes(v1), contains('"schemaVersion":2'));
    });

    test('last write wins keeps pending local notes', () {
      final t1 = DateTime(2026, 12, 21, 18);
      final t2 = DateTime(2026, 12, 22, 9);
      final local = [
        Note(id: 'a', title: 'A', done: true, updatedAt: t1, pending: true),
        Note(id: 'b', title: 'B', done: false, updatedAt: t1),
        Note(id: 'c', title: 'Local only', done: false, updatedAt: t1),
      ];
      final server = [
        Note(id: 'a', title: 'A', done: false, updatedAt: t2),
        Note(id: 'b', title: 'B', done: true, updatedAt: t2),
      ];
      final merged = mergeLastWriteWins(local, server);
      expect(merged.map((n) => n.id), ['a', 'b', 'c']);
      // Pending local change is kept even though the server copy is newer.
      expect(merged[0].done, isTrue);
      // Otherwise the newer server copy wins.
      expect(merged[1].done, isTrue);
    });

    testWidgets('cached notes show before the server refresh finishes', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(lessonApp);
      await tester.pump();
      await tester.pump();
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('From cache · Refreshing…'), findsOneWidget);
      await settleNetwork(tester);
      expect(find.text('Synced with server'), findsOneWidget);
    });

    testWidgets('starts synced with three cached notes', (tester) async {
      await open(tester);
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Book dentist appointment'), findsOneWidget);
      expect(find.text('Water the plants'), findsOneWidget);
      expect(done(tester, 'Book dentist appointment'), isTrue);
      expect(find.text('Simulate offline'), findsOneWidget);
      expect(find.text('Fail next save'), findsOneWidget);
      expect(find.text('Pending: 0'), findsOneWidget);
      expect(find.text('Saved locally: 3 notes, schema v2'), findsOneWidget);
      expect(find.byTooltip('Refresh'), findsOneWidget);
    });

    testWidgets('an online add is optimistic, then confirmed', (tester) async {
      await open(tester);
      await addNote(tester, 'Online note');
      expect(
        find.widgetWithText(CheckboxListTile, 'Online note'),
        findsOneWidget,
      );
      expect(find.text('pending'), findsOneWidget);
      await settleNetwork(tester);
      expect(find.text('pending'), findsNothing);
      expect(find.text('Saved locally: 4 notes, schema v2'), findsOneWidget);
    });

    testWidgets('offline adds and toggles are queued, then flushed', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Simulate offline'));
      await settleNetwork(tester);
      expect(find.textContaining("You're offline"), findsOneWidget);
      expect(find.text('Offline copy'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.refresh))
            .onPressed,
        isNull,
      );

      await addNote(tester, 'Water plants');
      await addNote(tester, 'Read chapter 3');
      await settleNetwork(tester);
      expect(find.text('pending'), findsNWidgets(2));
      expect(find.text('Pending: 2'), findsOneWidget);
      await tester.tap(find.text('Buy milk'));
      await settleNetwork(tester);
      expect(find.text('pending'), findsNWidgets(3));
      expect(find.text('Pending: 3'), findsOneWidget);
      expect(find.text('Saved locally: 5 notes, schema v2'), findsOneWidget);

      // Back online: the queue flushes, then the server refresh runs.
      await tester.tap(find.text('Simulate offline'));
      await tester.pump();
      await settleNetwork(tester);
      await settleNetwork(tester);
      expect(find.text('pending'), findsNothing);
      expect(find.text('Pending: 0'), findsOneWidget);
      expect(find.textContaining("You're offline"), findsNothing);
      expect(find.text('Synced with server'), findsOneWidget);
      expect(done(tester, 'Buy milk'), isTrue);
      expect(find.text('Water plants'), findsOneWidget);
      expect(find.text('Read chapter 3'), findsOneWidget);
    });

    testWidgets('a failed optimistic toggle rolls back with a message', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Fail next save'));
      await settleNetwork(tester);
      await tester.tap(find.text('Water the plants'));
      await tester.pump();
      expect(done(tester, 'Water the plants'), isTrue);
      await settleNetwork(tester);
      expect(done(tester, 'Water the plants'), isFalse);
      expect(
        find.text('Could not save "Water the plants"; change undone'),
        findsOneWidget,
      );
    });
  });
}
