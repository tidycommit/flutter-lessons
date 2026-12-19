# Lesson 77: Secure token storage mindset

**Date:** Dec 14, 2026

Some data is a secret: login tokens, refresh credentials, PINs. Those do not belong in shared_preferences, which is plain, readable storage. On a phone, use the platform keychain or keystore through the flutter_secure_storage package. Better still, hide it behind a small SecureTokenStore interface, so your UI and auth code never import the plugin and your tests can use a fake.

A few habits go with it: never log or print token values (show them masked in the UI), clear secure storage on logout, and keep plugin calls out of widget tests. One caveat: on the web, "secure" storage is really browser storage, so don't treat it as a vault there. Today's demo uses an in-memory fake and needs no packages. In a real app, run: flutter pub add flutter_secure_storage, and use the commented sketch.

## Key points

- Interface: `read(key)`, `write(key, value)`, `delete(key)`, `deleteAll()`.
- Never log or print token values; show them masked in the UI.
- Clear secure storage on logout.
- Fake store in tests; no plugin calls in widget tests.

This lesson needs no packages. In a real app, add `flutter_secure_storage` and put it behind `SecureTokenStore`:

```sh
flutter pub add flutter_secure_storage
```

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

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

void main() => runApp(const MaterialApp(home: SecureStorePage()));

class SecureStorePage extends StatefulWidget {
  const SecureStorePage({super.key});
  @override
  State<SecureStorePage> createState() => _SecureStorePageState();
}

class _SecureStorePageState extends State<SecureStorePage> {
  final SecureTokenStore store = InMemorySecureTokenStore();
  String? token;
  bool reveal = false;

  String get masked =>
      '\u2022' * 8 + token!.substring(token!.length - 4);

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
      appBar: AppBar(title: const Text('Secure store')),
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
```

## On screen

The AppBar says "Secure store". Centered are a status line ("No token"), then three buttons: "Log in", "Reveal" and "Log out" (the last two are disabled until you log in). Below is a comparison card: "shared_preferences: plain settings" and "secure storage: secrets". Tapping Log in stores the fake token and the status becomes "Stored securely" with "Token: ••••••••1234"; Reveal shows "demo-token-1234" (and the button turns into Hide); Log out clears the store and returns to "No token".

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `SecureStorePage` as home.
- `SecureStorePage`'s AppBar keeps `title: const Text('Secure store')` and gets `actions: const [LessonInfoButton(lessonId: 77)]`. `SecureTokenStore`, `InMemorySecureTokenStore` and `SecureStorePage` keep the snippet's names and behavior.
- The store is the in-memory `InMemorySecureTokenStore`, so the lesson runs on the web and on phones without a plugin. `flutter_secure_storage` is not added; the commented sketch shows the real `FlutterSecureStorage().write(...)` call. The token is only ever shown on screen, never printed.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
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
```
