# Lesson 66: Localization basics

**Date:** Nov 24, 2026

Text that users read should not be typed straight into widgets. If you write Text('Add note') everywhere, translating the app later means hunting through every file. Instead, put each string behind a lookup: a key like addNote maps to the right words for the current language. Keep keys stable and meaningful (notesTitle), never the English sentence itself, so changing the wording doesn't break anything.

Today's demo uses a tiny hand-made AppStrings map for English and Spanish, plus a switch that changes the locale and rebuilds the labels. In a real app you would write ARB files and run flutter gen-l10n to generate this code for you. The lesson uses flutter_localizations, which ships with the Flutter SDK. The intl package is optional and not needed here.

This lesson needs `flutter_localizations`. Each lesson is its own project, so if it is not already in this folder's `pubspec.yaml`, add it:

```sh
flutter pub add flutter_localizations --sdk=flutter
```

## Key points

- User-visible strings should come from a lookup (ARB / a simple map), not string literals in widgets.
- Set `MaterialApp(localizationsDelegates: …, supportedLocales: …)`.
- Toggle locale EN/ES and watch labels change.
- Keep keys stable (`notesTitle`), not English sentences as keys.
- Mention `flutter gen-l10n` as the production path.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() => runApp(const L10nDemoApp());

const strings = <String, Map<String, String>>{
  'en': {'title': 'Notes', 'add': 'Add note'},
  'es': {'title': 'Notas', 'add': 'Añadir nota'},
};

class AppStrings {
  AppStrings(this.locale);
  final Locale locale;

  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.localeOf(context));

  String get(String key) => strings[locale.languageCode]![key]!;
  String get notesTitle => get('title');
  String get addNote => get('add');
}

class L10nDemoApp extends StatefulWidget {
  const L10nDemoApp({super.key});

  @override
  State<L10nDemoApp> createState() => _L10nDemoAppState();
}

class _L10nDemoAppState extends State<L10nDemoApp> {
  Locale _locale = const Locale('en');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: _locale,
      supportedLocales: const [Locale('en'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: L10nPage(
        locale: _locale,
        onLocale: (l) => setState(() => _locale = l),
      ),
    );
  }
}

class L10nPage extends StatelessWidget {
  const L10nPage({super.key, required this.locale, required this.onLocale});
  final Locale locale;
  final ValueChanged<Locale> onLocale;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('l10n')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.notesTitle, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            FilledButton(onPressed: () {}, child: Text(s.addNote)),
            const SizedBox(height: 24),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('EN')),
                ButtonSegment(value: 'es', label: Text('ES')),
              ],
              selected: {locale.languageCode},
              onSelectionChanged: (v) => onLocale(Locale(v.first)),
            ),
          ],
        ),
      ),
    );
  }
}
```

## On screen

AppBar "l10n". Centered heading "Notes", a filled button "Add note", and below it an EN | ES toggle with EN selected. Tapping ES switches the heading to "Notas" and the button to "Añadir nota"; tapping EN switches back.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` with `locale`, `supportedLocales`, and `localizationsDelegates` stays, wrapped in `LessonScope` so the info button can find these notes, the same pattern as lesson 24. `main()` is `void main() => runApp(lessonApp);`.
- `L10nPage`'s AppBar keeps `title: const Text('l10n')` and gets `actions: const [LessonInfoButton(lessonId: 66)]`. `strings`, `AppStrings`, `L10nDemoApp`, and `L10nPage` keep the snippet's names and behavior. `SegmentedButton` is not a const call, because its selected set and `onSelectionChanged` are not compile-time constants.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 66,
  title: 'Localization basics',
  notesAsset: '66-localization.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
///
/// The snippet's own [MaterialApp] keeps locale, delegates, and
/// supported locales. A [LessonScope] around it lets the info button
/// find the notes.
const lessonApp = LessonScope(lesson: lesson, child: L10nDemoApp());

void main() => runApp(lessonApp);

const strings = <String, Map<String, String>>{
  'en': {'title': 'Notes', 'add': 'Add note'},
  'es': {'title': 'Notas', 'add': 'Añadir nota'},
};

class AppStrings {
  AppStrings(this.locale);
  final Locale locale;

  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.localeOf(context));

  String get(String key) => strings[locale.languageCode]![key]!;
  String get notesTitle => get('title');
  String get addNote => get('add');
}

class L10nDemoApp extends StatefulWidget {
  const L10nDemoApp({super.key});

  @override
  State<L10nDemoApp> createState() => _L10nDemoAppState();
}

class _L10nDemoAppState extends State<L10nDemoApp> {
  Locale _locale = const Locale('en');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: _locale,
      supportedLocales: const [Locale('en'), Locale('es')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: L10nPage(
        locale: _locale,
        onLocale: (l) => setState(() => _locale = l),
      ),
    );
  }
}

class L10nPage extends StatelessWidget {
  const L10nPage({super.key, required this.locale, required this.onLocale});
  final Locale locale;
  final ValueChanged<Locale> onLocale;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('l10n'),
        actions: const [LessonInfoButton(lessonId: 66)],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.notesTitle,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: () {}, child: Text(s.addNote)),
            const SizedBox(height: 24),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('EN')),
                ButtonSegment(value: 'es', label: Text('ES')),
              ],
              selected: {locale.languageCode},
              onSelectionChanged: (v) => onLocale(Locale(v.first)),
            ),
          ],
        ),
      ),
    );
  }
}
```
