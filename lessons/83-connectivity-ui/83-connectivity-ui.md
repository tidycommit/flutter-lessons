# Lesson 83: Connectivity-aware UI

**Date:** Dec 20, 2026

When a phone loses its connection, the app shouldn't just fail silently or show a confusing error. It should tell the user what's going on, and then decide, action by action, what still works. Some actions need the server right now, like refreshing a list, so they should be disabled while offline. Other actions can be done locally and sent later, like adding a note, so they stay enabled and the new item is marked as pending. That's the write queue idea from lesson 82, now with a clear signal to the user.

To keep this tidy, hide the source of connectivity behind a small interface, ConnectivityService, that exposes the current value and a Stream<bool> of changes. The demo and its tests drive a FakeConnectivity with a "Simulate offline" switch, so nothing depends on real hardware and the app builds for web. A real app could implement the same interface with the connectivity_plus package. One caution: connectivity_plus reports the network type (Wi-Fi, mobile, none), not whether the internet actually works, so a device can say "connected" while requests still fail. The result of a real request is the final truth. In Riverpod, a Notifier<bool> listens to the stream and mirrors it, and the UI simply watches that provider. To add Riverpod, run: flutter pub add flutter_riverpod

## Key points

- `abstract interface class ConnectivityService` with `isOnline` and `Stream<bool> get onlineChanges`.
- A `Notifier<bool>` (`OnlineStatus`) mirrors the stream; the UI watches it.
- Offline: show a banner, disable actions that need the server, and allow actions that can be queued.
- `connectivity_plus` reports the network type, not reachability; a failed request is the final truth.

This lesson needs `flutter_riverpod`. Each lesson is its own project, so if it is not already in this folder's `pubspec.yaml`, add it:

```sh
flutter pub add flutter_riverpod
```

In a real app, `connectivity_plus` can implement `ConnectivityService`; it is not added here, because the demo uses the web-safe `FakeConnectivity`.

## Code

The tip's snippet, verbatim:

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ---- Connectivity behind an interface ----

/// The app only needs to know "online or not". A real app could implement
/// this with connectivity_plus; the demo and tests use the fake below.
abstract interface class ConnectivityService {
  bool get isOnline;
  Stream<bool> get onlineChanges;
}

/// In-memory, web-safe fake driven by the "Simulate offline" switch.
class FakeConnectivity implements ConnectivityService {
  final _controller = StreamController<bool>.broadcast();
  bool _online = true;

  @override
  bool get isOnline => _online;

  @override
  Stream<bool> get onlineChanges => _controller.stream;

  void setOnline(bool value) {
    if (value == _online) return;
    _online = value;
    _controller.add(value);
  }

  void dispose() => _controller.close();
}

final connectivityProvider = Provider<ConnectivityService>((ref) {
  final service = FakeConnectivity();
  ref.onDispose(service.dispose);
  return service;
});

/// Mirrors the connectivity stream into Riverpod state the UI can watch.
class OnlineStatus extends Notifier<bool> {
  @override
  bool build() {
    final service = ref.watch(connectivityProvider);
    final sub = service.onlineChanges.listen((value) => state = value);
    ref.onDispose(sub.cancel);
    return service.isOnline;
  }
}

final onlineStatusProvider = NotifierProvider<OnlineStatus, bool>(
  OnlineStatus.new,
);

// ---- Notes ----

class Note {
  const Note({required this.text, this.pending = false});

  final String text;
  final bool pending;
}

class NotesNotifier extends Notifier<List<Note>> {
  int _next = 1;

  @override
  List<Note> build() => const [
    Note(text: 'Buy milk'),
    Note(text: 'Book dentist appointment'),
  ];

  /// Adds a note locally. Offline, it is marked "pending" so it can be
  /// sent later (the write queue from lesson 82).
  void addQueued() {
    final online = ref.read(onlineStatusProvider);
    state = [
      ...state,
      Note(text: 'Note ${_next++}', pending: !online),
    ];
  }

  /// Needs the server, so the button is disabled while offline.
  Future<void> refresh() async {
    if (!ref.read(onlineStatusProvider)) return;
    await Future<void>.delayed(const Duration(milliseconds: 600));
    // Back from the server: every note is now synced.
    state = [for (final n in state) Note(text: n.text)];
  }
}

final notesProvider = NotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
);

// ---- UI ----

void main() => runApp(const ProviderScope(child: OfflineBannerApp()));

class OfflineBannerApp extends StatelessWidget {
  const OfflineBannerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF673AB7)),
    home: const OfflineBannerScreen(),
  );
}

class OfflineBannerScreen extends ConsumerWidget {
  const OfflineBannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(onlineStatusProvider);
    final notes = ref.watch(notesProvider);
    final notesNotifier = ref.read(notesProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Offline banner')),
      body: Column(
        children: [
          if (!online)
            MaterialBanner(
              backgroundColor: const Color(0xFFFFF3C4),
              leading: const Icon(Icons.cloud_off, color: Color(0xFF7A5B00)),
              content: const Text(
                "You're offline — some actions are unavailable",
                style: TextStyle(color: Color(0xFF5A4300)),
              ),
              actions: const [SizedBox.shrink()],
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Simulate offline'),
                  value: !online,
                  onChanged: (offline) =>
                      (ref.read(connectivityProvider) as FakeConnectivity)
                          .setOnline(!offline),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: online ? notesNotifier.refresh : null,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh from server'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: notesNotifier.addQueued,
                  icon: const Icon(Icons.add),
                  label: const Text('Add note (queued)'),
                ),
                const SizedBox(height: 8),
                Text(
                  online ? 'Status: online' : 'Status: offline',
                  style: theme.textTheme.bodyMedium,
                ),
                const Divider(height: 24),
                for (final note in notes)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.sticky_note_2_outlined),
                    title: Text(note.text),
                    trailing: note.pending
                        ? Chip(
                            label: const Text('pending'),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: theme.colorScheme.tertiaryContainer,
                          )
                        : const Icon(Icons.cloud_done_outlined),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

## On screen

The AppBar says "Offline banner". At first the app is online: there is no banner, the "Simulate offline" switch is off, the "Refresh from server" button is enabled, the "Add note (queued)" button is enabled, a status line reads "Status: online", and the list shows two synced notes, "Buy milk" and "Book dentist appointment", each with a small cloud-done icon. Tapping "Add note (queued)" while online adds "Note 1" as a synced note with a cloud-done icon. Tapping "Refresh from server" briefly reloads from the fake server and clears any pending chips. Turning on "Simulate offline" makes a yellow banner appear just under the AppBar with a cloud-off icon and the text "You're offline — some actions are unavailable". The "Refresh from server" button greys out, while "Add note (queued)" stays enabled, and the status line changes to "Status: offline". Each tap on "Add note (queued)" while offline adds a new note, "Note 1", then "Note 2", with a pink "pending" chip on the right. Turning "Simulate offline" off hides the banner, re-enables "Refresh from server", and sets the status back to "Status: online"; the pending chips stay until you tap "Refresh from server", which marks every note as synced. The mockup shows the offline moment: the yellow banner is visible, the switch is on, "Refresh from server" is greyed out, the status reads "Status: offline", and "Note 1" and "Note 2" carry "pending" chips.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `ProviderScope` and `MaterialApp` become `ProviderScope` around this project's `LessonApp` from the shared `lesson_kit` package, so providers work and the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `OfflineBannerScreen` as home, so the snippet's `OfflineBannerApp` wrapper is not needed. The app uses the series' shared indigo theme instead of the snippet's purple seed.
- `OfflineBannerScreen`'s AppBar keeps `title: const Text('Offline banner')` and gets `actions: const [LessonInfoButton(lessonId: 83)]`. `ConnectivityService`, `FakeConnectivity`, `OnlineStatus`, `NotesNotifier` and `OfflineBannerScreen` keep the snippet's names and behavior.
- Connectivity comes from the in-memory `FakeConnectivity` behind the `ConnectivityService` interface, driven by the "Simulate offline" switch, so the lesson builds for the web without a plugin.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
// ---- Connectivity behind an interface ----

/// The app only needs to know "online or not". A real app could implement
/// this with connectivity_plus; the demo and tests use the fake below.
abstract interface class ConnectivityService {
  bool get isOnline;
  Stream<bool> get onlineChanges;
}

/// In-memory, web-safe fake driven by the "Simulate offline" switch.
class FakeConnectivity implements ConnectivityService {
  final _controller = StreamController<bool>.broadcast();
  bool _online = true;

  @override
  bool get isOnline => _online;

  @override
  Stream<bool> get onlineChanges => _controller.stream;

  void setOnline(bool value) {
    if (value == _online) return;
    _online = value;
    _controller.add(value);
  }

  void dispose() => _controller.close();
}

final connectivityProvider = Provider<ConnectivityService>((ref) {
  final service = FakeConnectivity();
  ref.onDispose(service.dispose);
  return service;
});

/// Mirrors the connectivity stream into Riverpod state the UI can watch.
class OnlineStatus extends Notifier<bool> {
  @override
  bool build() {
    final service = ref.watch(connectivityProvider);
    final sub = service.onlineChanges.listen((value) => state = value);
    ref.onDispose(sub.cancel);
    return service.isOnline;
  }
}

final onlineStatusProvider = NotifierProvider<OnlineStatus, bool>(
  OnlineStatus.new,
);

// ---- Notes ----

class Note {
  const Note({required this.text, this.pending = false});

  final String text;
  final bool pending;
}

class NotesNotifier extends Notifier<List<Note>> {
  int _next = 1;

  @override
  List<Note> build() => const [
    Note(text: 'Buy milk'),
    Note(text: 'Book dentist appointment'),
  ];

  /// Adds a note locally. Offline, it is marked "pending" so it can be
  /// sent later (the write queue from lesson 82).
  void addQueued() {
    final online = ref.read(onlineStatusProvider);
    state = [...state, Note(text: 'Note ${_next++}', pending: !online)];
  }

  /// Needs the server, so the button is disabled while offline.
  Future<void> refresh() async {
    if (!ref.read(onlineStatusProvider)) return;
    await Future<void>.delayed(const Duration(milliseconds: 600));
    // Back from the server: every note is now synced.
    state = [for (final n in state) Note(text: n.text)];
  }
}

final notesProvider = NotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
);

// ---- UI ----

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 83,
  title: 'Connectivity-aware UI',
  notesAsset: '83-connectivity-ui.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = ProviderScope(
  child: LessonApp(lesson: lesson, home: OfflineBannerScreen()),
);

void main() => runApp(lessonApp);

class OfflineBannerScreen extends ConsumerWidget {
  const OfflineBannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(onlineStatusProvider);
    final notes = ref.watch(notesProvider);
    final notesNotifier = ref.read(notesProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline banner'),
        actions: const [LessonInfoButton(lessonId: 83)],
      ),
      body: Column(
        children: [
          if (!online)
            MaterialBanner(
              backgroundColor: const Color(0xFFFFF3C4),
              leading: const Icon(Icons.cloud_off, color: Color(0xFF7A5B00)),
              content: const Text(
                "You're offline — some actions are unavailable",
                style: TextStyle(color: Color(0xFF5A4300)),
              ),
              actions: const [SizedBox.shrink()],
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Simulate offline'),
                  value: !online,
                  onChanged: (offline) =>
                      (ref.read(connectivityProvider) as FakeConnectivity)
                          .setOnline(!offline),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: online ? notesNotifier.refresh : null,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh from server'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: notesNotifier.addQueued,
                  icon: const Icon(Icons.add),
                  label: const Text('Add note (queued)'),
                ),
                const SizedBox(height: 8),
                Text(
                  online ? 'Status: online' : 'Status: offline',
                  style: theme.textTheme.bodyMedium,
                ),
                const Divider(height: 24),
                for (final note in notes)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.sticky_note_2_outlined),
                    title: Text(note.text),
                    trailing: note.pending
                        ? Chip(
                            label: const Text('pending'),
                            visualDensity: VisualDensity.compact,
                            backgroundColor:
                                theme.colorScheme.tertiaryContainer,
                          )
                        : const Icon(Icons.cloud_done_outlined),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```
