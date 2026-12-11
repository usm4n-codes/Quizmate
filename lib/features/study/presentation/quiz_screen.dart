import 'package:flutter/material.dart';

import '../../../core/api/quiz_api.dart';
import 'quiz_content.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.quiz});
  final Map<String, dynamic> quiz;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final List<int> _answers;
  int _index = 0;
  bool _submitting = false;
  Map<String, dynamic>? _result;
  List<dynamic> get _questions => widget.quiz['questions'] as List;
  @override
  void initState() {
    super.initState();
    _answers = List.filled(_questions.length, -1);
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final result = await QuizApi().request(
        '/api/quizzes/${widget.quiz['id']}/attempts',
        data: {'answers': _answers},
      );
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => QuizContent(
    quiz: widget.quiz,
    answers: _answers,
    index: _index,
    submitting: _submitting,
    result: _result,
    onSelect: (value) => setState(() => _answers[_index] = value),
    onPrevious: () => setState(() => _index--),
    onNext: () {
      if (_index < _questions.length - 1) {
        setState(() => _index++);
      } else {
        _submit();
      }
    },
  );
}
