# Lesson 78: JSON serialization and schema versioning

**Date:** Dec 15, 2026

Saved JSON outlives the code that wrote it. An older version of your app may have saved a note without a field you just added, and a newer version may add fields your current code has never heard of. So write fromJson defensively: give missing fields a default, ignore unknown fields, and store a schemaVersion number so you can migrate old data step by step when you load it.

A few habits help. jsonDecode returns Object?, so check the type before you cast (use as bool? and a ?? default). Write schemaVersion: 2 whenever you save. And never let one bad record crash the app: catch the FormatException and fall back to defaults. Today's demo needs no packages, because dart:convert is part of the SDK.

## Key points

- `jsonDecode` returns `Object?`; check types before casting.
- `(json['pinned'] as bool?) ?? false` for new optional fields.
- Store `'schemaVersion': 2`; migrate v1 → v2 when loading.
- Never crash on one bad record; skip it or fall back to defaults.

This lesson needs no packages, because `dart:convert` is part of the SDK.

## Code

The tip's snippet, verbatim:

```dart
import 'dart:convert';

import 'package:flutter/material.dart';

class Note {
  const Note({required this.title, this.pinned = false, this.tags = const []});
  final String title;
  final bool pinned;
  final List<String> tags;

  factory Note.fromJson(Map<String, Object?> json) {
    final version = (json['schemaVersion'] as int?) ?? 1;
    final tags =
        (json['tags'] as List?)?.whereType<String>().toList() ?? <String>[];
    return Note(
      title: (json['title'] as String?) ?? '(untitled)',
      pinned: version >= 2 ? (json['pinned'] as bool?) ?? false : false,
      tags: tags,
    );
  }

  Map<String, Object?> toJson() => {
        'schemaVersion': 2,
        'title': title,
        'pinned': pinned,
        'tags': tags,
      };
}

const samples = {
  'v1 (old)': '{"title":"Buy milk"}',
  'v2 (current)':
      '{"schemaVersion":2,"title":"Plan trip","pinned":true,"tags":["travel"]}',
  'Unknown fields':
      '{"schemaVersion":2,"title":"Read","pinned":false,"tags":[],"color":"red"}',
  'Corrupt JSON': '{"title": "Oops"',
};

void main() => runApp(const MaterialApp(home: JsonSchemaPage()));

class JsonSchemaPage extends StatefulWidget {
  const JsonSchemaPage({super.key});
  @override
  State<JsonSchemaPage> createState() => _JsonSchemaPageState();
}

class _JsonSchemaPageState extends State<JsonSchemaPage> {
  String raw = '';
  Note? note;
  bool migrated = false;
  String? error;

  void _load(String source) {
    Note? result;
    String? err;
    var wasV1 = false;
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, Object?>) throw const FormatException();
      wasV1 = decoded['schemaVersion'] == null;
      result = Note.fromJson(decoded);
    } on FormatException {
      err = 'Could not read saved note; using defaults';
    }
    setState(() {
      raw = source;
      note = result;
      migrated = wasV1;
      error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('JSON schema')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final e in samples.entries)
                OutlinedButton(
                  onPressed: () => _load(e.value),
                  child: Text(e.key),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade300,
            child: Text(
              raw.isEmpty ? 'Pick a sample' : raw,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
          const SizedBox(height: 12),
          if (error != null) Text(error!),
          if (note != null)
            Card(
              child: ListTile(
                title: Text(note!.title),
                subtitle: Text(
                  'pinned: ${note!.pinned}\n'
                  'tags: ${note!.tags.isEmpty ? "none" : note!.tags.join(", ")}'
                  '${migrated ? "\nMigrated from v1" : ""}',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
```

## On screen

The AppBar says "JSON schema". Four buttons sit at the top: "v1 (old)", "v2 (current)", "Unknown fields" and "Corrupt JSON". Below them is a grey monospace box with the chosen raw JSON (it starts with "Pick a sample"), then a card with the decoded note. Tapping "v1 (old)" shows "Buy milk", pinned: false, tags: none, and "Migrated from v1". "v2 (current)" shows "Plan trip", pinned: true, tags: travel. "Unknown fields" decodes "Read" and quietly ignores the extra color field. "Corrupt JSON" shows the friendly message "Could not read saved note; using defaults" instead of crashing.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `JsonSchemaPage` as home.
- `JsonSchemaPage`'s AppBar keeps `title: const Text('JSON schema')` and gets `actions: const [LessonInfoButton(lessonId: 78)]`. `Note`, `samples` and `JsonSchemaPage` keep the snippet's names and behavior.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
class Note {
  const Note({required this.title, this.pinned = false, this.tags = const []});
  final String title;
  final bool pinned;
  final List<String> tags;

  factory Note.fromJson(Map<String, Object?> json) {
    final version = (json['schemaVersion'] as int?) ?? 1;
    final tags =
        (json['tags'] as List?)?.whereType<String>().toList() ?? <String>[];
    return Note(
      title: (json['title'] as String?) ?? '(untitled)',
      pinned: version >= 2 ? (json['pinned'] as bool?) ?? false : false,
      tags: tags,
    );
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': 2,
    'title': title,
    'pinned': pinned,
    'tags': tags,
  };
}

const samples = {
  'v1 (old)': '{"title":"Buy milk"}',
  'v2 (current)':
      '{"schemaVersion":2,"title":"Plan trip","pinned":true,"tags":["travel"]}',
  'Unknown fields': '{"schemaVersion":2,"title":"Read","pinned":false,"tags":[],"color":"red"}',
  'Corrupt JSON': '{"title": "Oops"',
};

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 78,
  title: 'JSON serialization and schema versioning',
  notesAsset: '78-json-schema-versioning.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: JsonSchemaPage());

void main() => runApp(lessonApp);

class JsonSchemaPage extends StatefulWidget {
  const JsonSchemaPage({super.key});
  @override
  State<JsonSchemaPage> createState() => _JsonSchemaPageState();
}

class _JsonSchemaPageState extends State<JsonSchemaPage> {
  String raw = '';
  Note? note;
  bool migrated = false;
  String? error;

  void _load(String source) {
    Note? result;
    String? err;
    var wasV1 = false;
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, Object?>) throw const FormatException();
      wasV1 = decoded['schemaVersion'] == null;
      result = Note.fromJson(decoded);
    } on FormatException {
      err = 'Could not read saved note; using defaults';
    }
    setState(() {
      raw = source;
      note = result;
      migrated = wasV1;
      error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON schema'),
        actions: const [LessonInfoButton(lessonId: 78)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final e in samples.entries)
                OutlinedButton(
                  onPressed: () => _load(e.value),
                  child: Text(e.key),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade300,
            child: Text(
              raw.isEmpty ? 'Pick a sample' : raw,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
          const SizedBox(height: 12),
          if (error != null) Text(error!),
          if (note != null)
            Card(
              child: ListTile(
                title: Text(note!.title),
                subtitle: Text(
                  'pinned: ${note!.pinned}\n'
                  'tags: ${note!.tags.isEmpty ? "none" : note!.tags.join(", ")}'
                  '${migrated ? "\nMigrated from v1" : ""}',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
```
