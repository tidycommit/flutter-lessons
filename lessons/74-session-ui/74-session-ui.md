# Lesson 74: Session-sensitive UI

**Date:** Dec 3, 2026

Some screens only make sense for a signed-in person, like a profile page. The safe habit is to WATCH the session in build() instead of copying the user into a State field or a local variable. Then when the session changes, the screen updates by itself. If the session is empty, show a friendly logged-out placeholder instead of a crash or stale data.

The second half of the habit: after logout, don't leave a sensitive page on the screen. Clear the session, then pop the route (or send the person home). In this demo, Log in sets a name, Open profile pushes the profile page, and Log out clears the session and pops back.

Add the package first: `flutter pub add flutter_riverpod`

## Key points

- A screen that needs a user should watch the session in `build()`, not copy the user into a `State` field or a local variable.
- When the session changes, a watching screen updates by itself.
- If the session is empty, show a friendly logged-out placeholder instead of a crash or stale data.
- After logout, do not leave a sensitive page on screen: clear the session, then pop the route (or send the person home).

This lesson needs `flutter_riverpod`. Each lesson is its own project, so if it is not already in this folder's `pubspec.yaml`, add it:

```sh
flutter pub add flutter_riverpod
```

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() => runApp(const ProviderScope(child: MaterialApp(home: SessionUi())));

class SessionNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void logIn(String name) => state = name;
  void logOut() => state = null;
}

final sessionProvider =
    NotifierProvider<SessionNotifier, String?>(SessionNotifier.new);

class SessionUi extends ConsumerWidget {
  const SessionUi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Session UI')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user == null ? 'Signed out' : 'Signed in as $user'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: user == null
                  ? () => ref.read(sessionProvider.notifier).logIn('Sam')
                  : null,
              child: const Text('Log in'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProfilePage()),
              ),
              child: const Text('Open profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: user == null
            ? const Text('Please log in to see your profile.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Name: $user'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      ref.read(sessionProvider.notifier).logOut();
                      Navigator.of(context).pop();
                    },
                    child: const Text('Log out'),
                  ),
                ],
              ),
      ),
    );
  }
}
```

## On screen

The first screen has the purple "Session UI" AppBar, the text "Signed out", a "Log in" button and an "Open profile" button. Tapping Log in changes the text to "Signed in as Sam" and disables Log in. Open profile pushes a "Profile" page: signed out it shows "Please log in to see your profile."; signed in it shows "Name: Sam" and a "Log out" button. Log out clears the session and pops back to the first screen, which shows "Signed out" again.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `ProviderScope` and `MaterialApp` become `ProviderScope` around this project's `LessonApp` from the shared `lesson_kit` package, so providers work and the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `SessionUi` as home.
- `SessionUi`'s AppBar keeps `title: const Text('Session UI')` and gets `actions: const [LessonInfoButton(lessonId: 74)]`. `ProfilePage` keeps its snippet AppBar and back arrow, with no info action. `SessionNotifier`, `sessionProvider`, `SessionUi` and `ProfilePage` keep the snippet's names and behavior. Logging out clears the session and pops back with `Navigator.of(context).pop()`.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 74,
  title: 'Session-sensitive UI',
  notesAsset: '74-session-ui.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
///
/// ProviderScope stores the session. It sits above the app so the pushed
/// profile page reads the same session as the first screen.
const lessonApp = ProviderScope(
  child: LessonApp(lesson: lesson, home: SessionUi()),
);

void main() => runApp(lessonApp);

class SessionNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void logIn(String name) => state = name;
  void logOut() => state = null;
}

final sessionProvider = NotifierProvider<SessionNotifier, String?>(
  SessionNotifier.new,
);

class SessionUi extends ConsumerWidget {
  const SessionUi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session UI'),
        actions: const [LessonInfoButton(lessonId: 74)],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user == null ? 'Signed out' : 'Signed in as $user'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: user == null
                  ? () => ref.read(sessionProvider.notifier).logIn('Sam')
                  : null,
              child: const Text('Log in'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProfilePage()),
              ),
              child: const Text('Open profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: user == null
            ? const Text('Please log in to see your profile.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Name: $user'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      ref.read(sessionProvider.notifier).logOut();
                      Navigator.of(context).pop();
                    },
                    child: const Text('Log out'),
                  ),
                ],
              ),
      ),
    );
  }
}
```
