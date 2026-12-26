import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
