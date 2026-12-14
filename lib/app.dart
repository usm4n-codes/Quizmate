import 'package:flutter/material.dart';

import 'core/ui/study_style.dart';
import 'features/startup/presentation/startup_screen.dart';

class QuizMateApp extends StatelessWidget {
  const QuizMateApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'QuizMate',
    debugShowCheckedModeBanner: false,
    theme: StudyStyle.theme(),
    home: const StartupScreen(),
  );
}
