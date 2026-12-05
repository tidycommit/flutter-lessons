import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lesson_74_session_ui/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The AppBar title from the lesson's snippet.
const expectedAppBarTitle = 'Session UI';

void main() {
  /// Starts the lesson app. The unused argument keeps the older tests,
  /// which opened a lesson by its title, readable unchanged.
  Future<void> open(WidgetTester tester, [String? _]) async {
    await tester.pumpWidget(lessonApp);
    await tester.pumpAndSettle();
  }

  test('lesson info matches the notes file', () {
    expect(lesson.id, 74);
    expect(lesson.notesAsset, '74-session-ui.md');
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

  group('74 Session-sensitive UI', () {
    testWidgets('starts signed out', (tester) async {
      await open(tester);
      expect(find.text('Signed out'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Open profile'),
        findsOneWidget,
      );
    });

    testWidgets('Log in shows the name and disables Log in', (tester) async {
      await open(tester);
      await tester.tap(find.text('Log in'));
      await tester.pump();
      expect(find.text('Signed in as Sam'), findsOneWidget);
      final login = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Log in'),
      );
      expect(login.onPressed, isNull);
    });

    testWidgets('the profile page shows a placeholder when signed out', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Open profile'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Profile'), findsOneWidget);
      expect(find.text('Please log in to see your profile.'), findsOneWidget);
      expect(find.text('Log out'), findsNothing);
    });

    testWidgets('the profile page shows the name and a Log out button', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Log in'));
      await tester.pump();
      await tester.tap(find.text('Open profile'));
      await tester.pumpAndSettle();
      expect(find.text('Name: Sam'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Log out'), findsOneWidget);
      // The pushed page keeps its back arrow and has no info action.
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byTooltip('Lesson notes'), findsNothing);
    });

    testWidgets('Log out clears the session and pops back', (tester) async {
      await open(tester);
      await tester.tap(find.text('Log in'));
      await tester.pump();
      await tester.tap(find.text('Open profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, expectedAppBarTitle), findsOneWidget);
      expect(find.text('Signed out'), findsOneWidget);
      expect(find.text('Name: Sam'), findsNothing);
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('the profile page watches the session', (tester) async {
      await open(tester);
      await tester.tap(find.text('Open profile'));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProfilePage)),
      );
      container.read(sessionProvider.notifier).logIn('Alex');
      await tester.pump();
      expect(find.text('Name: Alex'), findsOneWidget);
      container.read(sessionProvider.notifier).logOut();
      await tester.pump();
      expect(find.text('Please log in to see your profile.'), findsOneWidget);
    });
  });
}
