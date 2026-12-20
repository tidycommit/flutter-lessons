import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_77_secure_storage/main.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Secure store';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 77);
    expect(lesson.notesAsset, '77-secure-storage.md');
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

  group('77 Secure token storage mindset', () {
    const masked = 'Token: \u2022\u2022\u2022\u2022\u2022\u2022\u2022\u20221234';

    OutlinedButton button(WidgetTester tester, String label) =>
        tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label));

    test('InMemorySecureTokenStore writes, reads and clears', () async {
      final SecureTokenStore store = InMemorySecureTokenStore();
      expect(await store.read(tokenKey), isNull);
      await store.write(tokenKey, 'demo-token-1234');
      expect(await store.read(tokenKey), 'demo-token-1234');
      await store.delete(tokenKey);
      expect(await store.read(tokenKey), isNull);
      await store.write(tokenKey, 'a');
      await store.write('pin', 'b');
      await store.deleteAll();
      expect(await store.read(tokenKey), isNull);
      expect(await store.read('pin'), isNull);
    });

    testWidgets('starts with no token and Reveal and Log out disabled', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('No token'), findsOneWidget);
      expect(find.text('Stored securely'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
      expect(button(tester, 'Reveal').onPressed, isNull);
      expect(button(tester, 'Log out').onPressed, isNull);
      expect(find.text('shared_preferences: plain settings'), findsOneWidget);
      expect(find.text('secure storage: secrets'), findsOneWidget);
    });

    testWidgets('Log in stores the token and shows it masked', (tester) async {
      await open(tester);
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Stored securely'), findsOneWidget);
      expect(find.text('No token'), findsNothing);
      expect(find.text(masked), findsOneWidget);
      expect(find.text('Token: demo-token-1234'), findsNothing);
      expect(button(tester, 'Reveal').onPressed, isNotNull);
      expect(button(tester, 'Log out').onPressed, isNotNull);
    });

    testWidgets('Reveal shows the token and Hide masks it again', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reveal'));
      await tester.pumpAndSettle();
      expect(find.text('Token: demo-token-1234'), findsOneWidget);
      expect(find.text('Hide'), findsOneWidget);
      await tester.tap(find.text('Hide'));
      await tester.pumpAndSettle();
      expect(find.text(masked), findsOneWidget);
      expect(find.text('Reveal'), findsOneWidget);
    });

    testWidgets('Log out clears the token and returns to the start', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reveal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('No token'), findsOneWidget);
      expect(find.text('Stored securely'), findsNothing);
      expect(find.textContaining('Token:'), findsNothing);
      expect(find.text('Reveal'), findsOneWidget);
      expect(button(tester, 'Reveal').onPressed, isNull);
      expect(button(tester, 'Log out').onPressed, isNull);
    });
  });
}
