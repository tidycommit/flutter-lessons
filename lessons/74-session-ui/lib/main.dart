import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
