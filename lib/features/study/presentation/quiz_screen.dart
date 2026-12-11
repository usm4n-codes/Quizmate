import 'package:flutter/material.dart';

import '../../../core/api/quiz_api.dart';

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
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: Text(result == null ? 'Practice' : 'Your results')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: result != null
            ? [
                Text(
                  '${result['attempt']['score']} / ${result['attempt']['total']}',
                  style: Theme.of(context).textTheme.displayMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Every attempt moves you forward.',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 24),
                for (var i = 0; i < (result['review'] as List).length; i++)
                  _review(
                    i,
                    Map<String, dynamic>.from(result['review'][i] as Map),
                    result['sources'] as List,
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to subject'),
                ),
              ]
            : [
                Text(
                  widget.quiz['title'] as String,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 20),
                LinearProgressIndicator(
                  value: (_index + 1) / _questions.length,
                ),
                const SizedBox(height: 12),
                Text('Question ${_index + 1} of ${_questions.length}'),
                const SizedBox(height: 24),
                Text(
                  _questions[_index]['question'] as String,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 24),
                for (var i = 0; i < 4; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.all(18),
                        backgroundColor: _answers[_index] == i
                            ? const Color(0xffe0f2eb)
                            : Colors.white,
                        side: BorderSide(
                          color: _answers[_index] == i
                              ? const Color(0xff16776d)
                              : const Color(0xffdce4e0),
                        ),
                      ),
                      onPressed: _submitting
                          ? null
                          : () => setState(() => _answers[_index] = i),
                      child: Text(
                        '${String.fromCharCode(65 + i)}.  ${_questions[_index]['options'][i]}',
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (_index > 0)
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => setState(() => _index--),
                        child: const Text('Previous'),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: _submitting
                          ? null
                          : _index < _questions.length - 1
                          ? () => setState(() => _index++)
                          : _submit,
                      child: Text(
                        _submitting
                            ? 'Submitting…'
                            : _index < _questions.length - 1
                            ? 'Next'
                            : 'Finish quiz',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Unanswered questions count as skipped.'),
              ],
      ),
    );
  }

  Widget _review(int index, Map<String, dynamic> q, List<dynamic> sources) {
    final correct = _answers[index] == q['answer_index'];
    final citations = sources.where(
      (s) => (q['source_ids'] as List).contains(s['id']),
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  correct ? Icons.check_circle_outline : Icons.info_outline,
                  color: correct
                      ? const Color(0xff16776d)
                      : const Color(0xffa35e20),
                ),
                const SizedBox(width: 8),
                Text(
                  correct
                      ? 'Correct'
                      : _answers[index] == -1
                      ? 'Skipped'
                      : 'Keep practising',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              q['question'] as String,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (_answers[index] != -1)
              Text('Your answer: ${q['options'][_answers[index]]}'),
            Text('Correct answer: ${q['options'][q['answer_index']]}'),
            const SizedBox(height: 12),
            Text(q['explanation'] as String),
            const SizedBox(height: 16),
            const Text(
              'FROM YOUR NOTES',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '“${q['evidence']}”',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
            ...citations.map(
              (s) => Text(
                '${s['filename']} · page ${s['page']}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
