import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

abstract class SecureTokenStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

class InMemorySecureTokenStore implements SecureTokenStore {
  final _data = <String, String>{};
  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> write(String key, String value) async => _data[key] = value;
  @override
  Future<void> delete(String key) async => _data.remove(key);
  @override
  Future<void> deleteAll() async => _data.clear();
}

// Real app (needs: flutter pub add flutter_secure_storage):
// final storage = FlutterSecureStorage();
// await storage.write(key: 'auth_token', value: token);

const tokenKey = 'auth_token';

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 77,
  title: 'Secure token storage mindset',
  notesAsset: '77-secure-storage.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: SecureStorePage());

void main() => runApp(lessonApp);

class SecureStorePage extends StatefulWidget {
  const SecureStorePage({super.key});
  @override
  State<SecureStorePage> createState() => _SecureStorePageState();
}

class _SecureStorePageState extends State<SecureStorePage> {
  final SecureTokenStore store = InMemorySecureTokenStore();
  String? token;
  bool reveal = false;

  String get masked => '\u2022' * 8 + token!.substring(token!.length - 4);

  Future<void> _logIn() async {
    await store.write(tokenKey, 'demo-token-1234');
    final t = await store.read(tokenKey);
    setState(() => token = t);
  }

  Future<void> _logOut() async {
    await store.deleteAll();
    setState(() {
      token = null;
      reveal = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure store'),
        actions: const [LessonInfoButton(lessonId: 77)],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(token == null ? 'No token' : 'Stored securely'),
            if (token != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text('Token: ${reveal ? token : masked}'),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(onPressed: _logIn, child: const Text('Log in')),
                OutlinedButton(
                  onPressed: token == null
                      ? null
                      : () => setState(() => reveal = !reveal),
                  child: Text(reveal ? 'Hide' : 'Reveal'),
                ),
                OutlinedButton(
                  onPressed: token == null ? null : _logOut,
                  child: const Text('Log out'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('shared_preferences: plain settings'),
                    SizedBox(height: 4),
                    Text('secure storage: secrets'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
