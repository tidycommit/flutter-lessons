import 'package:flutter/material.dart';

import 'package:lesson_kit/lesson_kit.dart';

/// This lesson, as the info button and the notes heading see it.
const lesson = LessonInfo(
  id: 88,
  title: 'Explicit animations with AnimationController',
  notesAsset: '88-explicit-animations.md',
);

/// The whole lesson app; `main` runs it and the tests pump it.
const lessonApp = LessonApp(lesson: lesson, home: ControllerScreen());

void main() => runApp(lessonApp);

class ControllerScreen extends StatefulWidget {
  const ControllerScreen({super.key});

  @override
  State<ControllerScreen> createState() => _ControllerScreenState();
}

class _ControllerScreenState extends State<ControllerScreen>
    with TickerProviderStateMixin {
  // Two controllers, so this State uses TickerProviderStateMixin.
  // SingleTickerProviderStateMixin can drive only one ticker.

  // Pulses on its own: the value goes 0 -> 1 -> 0 -> 1 ... forever.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  // Driven by the buttons: Play, Pause, and Reverse.
  late final AnimationController _bar = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void dispose() {
    // Always dispose controllers, or their tickers keep running.
    _pulse.dispose();
    _bar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Controller'),
        actions: const [LessonInfoButton(lessonId: 88)],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Pulsing circle: scale goes from 1.0 to 1.3 and back.
            // The box is sized for the largest scale so the layout
            // around the circle does not move.
            SizedBox(
              width: 120,
              height: 120,
              child: Center(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) {
                    final t = Curves.easeInOut.transform(_pulse.value);
                    return Transform.scale(scale: 1 + 0.3 * t, child: child);
                  },
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Colors.indigo,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),

            // 2. Progress bar: its fill and the percentage are the
            // controller's value, from 0.0 to 1.0.
            AnimatedBuilder(
              animation: _bar,
              builder: (context, child) {
                final percent = (_bar.value * 100).round();
                return Column(
                  children: [
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: 260,
                      child: LinearProgressIndicator(
                        value: _bar.value,
                        minHeight: 12,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),

            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => _bar.forward(),
                  child: const Text('Play'),
                ),
                OutlinedButton(
                  onPressed: () => _bar.stop(),
                  child: const Text('Pause'),
                ),
                OutlinedButton(
                  onPressed: () => _bar.reverse(),
                  child: const Text('Reverse'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
