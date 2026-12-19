import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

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
