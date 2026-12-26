# Lesson 86: Implicit animations

**Date:** Dec 23, 2026

Track H is done, so today starts Track I: animations, gestures, and slivers. The easiest way to animate in Flutter is an implicit animation. You don't create or manage an animation yourself. You just give the widget its new target value and a `duration`, and when that target changes, the widget smoothly tweens from the value it is showing now to the new one. `AnimatedContainer` animates size, color, padding, border radius, and more; `AnimatedOpacity` fades its child in and out; and `TweenAnimationBuilder` animates any value you can tween, such as a number, a percentage, or an angle, and hands you the in-between value in its builder.

All you need in your own code is a piece of state and `setState`: flip a boolean, and every implicit widget that depends on it animates. Always give a `duration`, and add an optional `curve` such as `Curves.easeInOut` to control the pacing. With `TweenAnimationBuilder`, you can leave out `begin` and write only `Tween(end: value)`; each rebuild then starts from the value shown last time, so tapping again halfway through reverses smoothly instead of jumping. One small trap: `AnimatedContainer` can't take both `color` and `decoration`, so when you also want rounded corners, put the color inside a `BoxDecoration`, as the demo does. Implicit animations are perfect for simple state changes; for loops or fine-grained control you'll use explicit animations with an `AnimationController` in lesson 88. This lesson uses only the Flutter SDK, so there is no `flutter pub add` command to run.

## Key points

- No controller needed; change state and the widget animates.
- Always give a `duration`; the `curve` is optional.
- `TweenAnimationBuilder(tween: Tween(end: value), …)` animates custom values such as a number.
- `AnimatedContainer` can't take both `color` and `decoration`; put the color in a `BoxDecoration`.
- Good for simple state changes; use explicit animations (lesson 88) for loops or fine control.

This lesson uses only the Flutter SDK, so there is no `flutter pub add` command to run.

## Code

The tip's snippet, verbatim:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const ImplicitAnimApp());

class ImplicitAnimApp extends StatelessWidget {
  const ImplicitAnimApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    home: const ImplicitAnimScreen(),
  );
}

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
      appBar: AppBar(title: const Text('Implicit anim')),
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
                      color: Color.lerp(Colors.indigo, Colors.amber.shade700, value),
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
```

## On screen

The AppBar says "Implicit anim". In the center of the screen, from top to bottom, are a square box with a star icon, a "Details" label, a circular progress ring with a percentage under it, and a "Toggle" button. At first the box is small (120 × 120) and indigo with slightly rounded corners and an outlined star, the "Details" label is invisible, the ring is empty, and the percentage reads "0%". Tapping "Toggle" starts all three animations at once: over 400 ms the box grows to 200 × 200, turns amber, and its corners become more rounded, while the star becomes filled and indigo; over the same 400 ms the "Details" label fades in; and over 600 ms the ring fills clockwise and the percentage counts up to "100%". Tapping "Toggle" again reverses everything: the box shrinks back to indigo, "Details" fades out, and the ring and percentage go back down to "0%". The mockup shows a moment partway through the first tap: the box is mid-grow and a mustard shade between indigo and amber, "Details" is partly faded in, and the ring is about a third full with "33%" under it.

## How it is adapted in this app

- This lesson is its own Flutter project. The snippet's `MaterialApp` is this project's `LessonApp` from the shared `lesson_kit` package, so the info button can find these notes. `main()` is `void main() => runApp(lessonApp);`, and `lessonApp` uses `ImplicitAnimScreen` as home, so the snippet's `ImplicitAnimApp` wrapper is not needed.
- `ImplicitAnimScreen`'s AppBar keeps `title: const Text('Implicit anim')` and gets `actions: const [LessonInfoButton(lessonId: 86)]`. `ImplicitAnimScreen` and its state keep the snippet's names and behavior.

## Example

This is the runnable example in `lib/main.dart`. Run it with `flutter run` in this folder:

```dart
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
```
