import 'package:flutter/material.dart';

class QuizMateLogo extends StatelessWidget {
  const QuizMateLogo({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/branding/quizmate_logo.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    semanticLabel: 'QuizMate logo',
  );
}
