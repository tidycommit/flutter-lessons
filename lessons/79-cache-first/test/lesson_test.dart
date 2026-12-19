import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_79_cache_first/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Cache-first';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 79);
    expect(lesson.notesAsset, '79-cache-first.md');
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

  group('79 Cache-first repository', () {
    const second = Duration(seconds: 1);

    Future<void> settleNetwork(WidgetTester tester) async {
      await tester.pump(second);
      await tester.pumpAndSettle();
    }

    test('the fake repository caches and can fail a refresh', () async {
      final repo = InMemoryArticlesRepository();
      expect(await repo.readCache(), isEmpty);
      await repo.writeCache(['a']);
      expect(await repo.readCache(), ['a']);
      final first = await repo.fetchRemote();
      expect(first, hasLength(3));
      final secondFetch = await repo.fetchRemote();
      expect(secondFetch, hasLength(4));
      repo.failNextRefresh = true;
      await expectLater(repo.fetchRemote(), throwsException);
    });

    testWidgets('first launch has an empty cache: spinner, then network', (
      tester,
    ) async {
      await tester.pumpWidget(lessonApp);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await settleNetwork(tester);
      expect(find.text('From network'), findsOneWidget);
      expect(find.text('Getting started with local storage'), findsOneWidget);
      expect(find.text('Designing an offline-first app'), findsOneWidget);
      expect(find.text('Caching basics'), findsOneWidget);
      expect(find.text('New: syncing in the background'), findsNothing);
      expect(find.byTooltip('Refresh'), findsOneWidget);
    });

    testWidgets('reopening shows the cache at once, then fresh data', (
      tester,
    ) async {
      await open(tester);
      await settleNetwork(tester);
      await tester.tap(find.text('Reopen screen'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('From cache · Refreshing…'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Caching basics'), findsOneWidget);
      await settleNetwork(tester);
      expect(find.text('From network'), findsOneWidget);
      expect(find.text('New: syncing in the background'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('a failed refresh keeps the cached copy with a note', (
      tester,
    ) async {
      await open(tester);
      await settleNetwork(tester);
      await tester.tap(find.text('Fail next refresh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reopen screen'));
      await tester.pump();
      await tester.pump();
      expect(find.text('From cache · Refreshing…'), findsOneWidget);
      await settleNetwork(tester);
      expect(find.text('Offline copy — refresh failed'), findsOneWidget);
      expect(find.text('Getting started with local storage'), findsOneWidget);
      expect(find.text('Could not load articles'), findsNothing);
    });

    testWidgets('the AppBar refresh runs the background refresh again', (
      tester,
    ) async {
      await open(tester);
      await settleNetwork(tester);
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await settleNetwork(tester);
      expect(find.text('From network'), findsOneWidget);
      expect(find.text('New: syncing in the background'), findsOneWidget);
    });
  });
}
