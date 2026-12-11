import 'package:flutter/material.dart';

import 'core/ui/study_style.dart';
import 'features/auth/presentation/auth_gate.dart';

class QuizMateApp extends StatelessWidget {
  const QuizMateApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'QuizMate',
    debugShowCheckedModeBanner: false,
    theme: StudyStyle.theme(),
    home: const AuthGate(),
  );
}
