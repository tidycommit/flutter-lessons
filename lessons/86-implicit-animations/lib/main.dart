import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 86,
  title: 'Implicit animations',
  notesAsset: '86-implicit-animations.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: ImplicitAnimScreen());

void main() => runApp(lessonApp);

class ImplicitAnimScreen extends StatefulWidget {
  const ImplicitAnimScreen({super.key});

  @override
  State<ImplicitAnimScreen> createState() => _ImplicitAnimScreenState();
}

class _ImplicitAnimScreenState extends State<ImplicitAnimScreen> {
  // The only state this screen has. Changing it makes every
  // implicit animation move toward its new target.
  bool _expanded = false;

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final target = _expanded ? 1.0 : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Implicit anim'),
        actions: const [LessonInfoButton(lessonId: 86)],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. AnimatedContainer: size and color tween automatically.
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              width: _expanded ? 200 : 120,
              height: _expanded ? 200 : 120,
              decoration: BoxDecoration(
                color: _expanded ? Colors.amber : Colors.indigo,
                borderRadius: BorderRadius.circular(_expanded ? 32 : 8),
              ),
              alignment: Alignment.center,
              child: Icon(
                _expanded ? Icons.star : Icons.star_border,
                size: 48,
                color: _expanded ? Colors.indigo : Colors.white,
              ),
            ),
            const SizedBox(height: 24),

            // 2. AnimatedOpacity: fades its child in and out.
            AnimatedOpacity(
              opacity: target,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              child: const Text(
                'Details',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 24),

            // 3. TweenAnimationBuilder: animates any value you can tween.
            // With no "begin", each rebuild starts from the value shown
            // last time, so tapping again mid-way reverses smoothly.
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: target),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOut,
              builder: (context, value, _) => Column(
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: CircularProgressIndicator(
                      value: value,
                      strokeWidth: 8,
                      backgroundColor: Colors.indigo.shade50,
                      color: Color.lerp(
                        Colors.indigo,
                        Colors.amber.shade700,
                        value,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${(value * 100).round()}%',
                    style: const TextStyle(fontSize: 20),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            FilledButton.icon(
              onPressed: _toggle,
              icon: Icon(_expanded ? Icons.unfold_less : Icons.unfold_more),
              label: const Text('Toggle'),
            ),
          ],
        ),
      ),
    );
  }
}
