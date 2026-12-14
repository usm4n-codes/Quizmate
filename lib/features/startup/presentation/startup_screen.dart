import 'package:flutter/material.dart';

import '../../../core/config/app_initialization.dart';
import '../../../core/ui/quizmate_logo.dart';
import '../../../core/ui/study_style.dart';
import '../../auth/presentation/auth_gate.dart';

class StartupScreen extends StatefulWidget {
  const StartupScreen({
    super.key,
    this.initialize = initializeQuizMate,
    this.readyBuilder,
  });
  final Future<void> Function() initialize;
  final WidgetBuilder? readyBuilder;

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = widget.initialize();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _initialization,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          !snapshot.hasError) {
        return widget.readyBuilder?.call(context) ?? const AuthGate();
      }
      return Scaffold(
        backgroundColor: StudyStyle.canvas,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const QuizMateLogo(size: 150),
                    const SizedBox(height: 18),
                    const Text(
                      'QuizMate',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'From notes to knowledge.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: StudyStyle.muted, fontSize: 16),
                    ),
                    const SizedBox(height: 36),
                    if (snapshot.connectionState == ConnectionState.done &&
                        snapshot.hasError) ...[
                      const Text(
                        'We couldn’t start your study space. Please try again. If this continues, check the app configuration.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => setState(() {
                          _initialization = widget.initialize();
                        }),
                        child: const Text('Retry'),
                      ),
                    ] else ...[
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Opening your study space…',
                        style: TextStyle(color: StudyStyle.muted, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
