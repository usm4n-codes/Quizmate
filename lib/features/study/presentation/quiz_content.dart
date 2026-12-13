import 'package:flutter/material.dart';

import '../../../core/ui/study_style.dart';

class QuizContent extends StatelessWidget {
  const QuizContent({
    super.key,
    required this.quiz,
    required this.answers,
    required this.index,
    required this.submitting,
    required this.result,
    required this.onSelect,
    required this.onPrevious,
    required this.onNext,
  });
  final Map<String, dynamic> quiz;
  final List<int> answers;
  final int index;
  final bool submitting;
  final Map<String, dynamic>? result;
  final ValueChanged<int> onSelect;
  final VoidCallback onPrevious, onNext;
  List<dynamic> get questions => quiz['questions'] as List;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(result == null ? 'Practice session' : 'Session review'),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 24),
          child: Center(
            child: StatusPill(
              result == null
                  ? '${index + 1} / ${questions.length}'
                  : 'Completed',
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: StudyStyle.line)),
        ),
        child: result != null
            ? FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.check_rounded, size: 19),
                label: const Text('Back to subject'),
              )
            : Row(
                children: [
                  if (index > 0) ...[
                    OutlinedButton(
                      onPressed: submitting ? null : onPrevious,
                      child: const Icon(Icons.arrow_back_rounded, size: 20),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: submitting ? null : onNext,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            submitting
                                ? 'Saving your results…'
                                : index < questions.length - 1
                                ? 'Next question'
                                : 'Finish quiz',
                          ),
                          if (!submitting) ...[
                            const SizedBox(width: 12),
                            Icon(
                              index < questions.length - 1
                                  ? Icons.arrow_forward_rounded
                                  : Icons.check_rounded,
                              size: 18,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 32),
          children: result != null
              ? _results(context)
              : [
                  Text(
                    quiz['title'] as String,
                    style: const TextStyle(
                      fontSize: 13,
                      color: StudyStyle.muted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if ((quiz['source_files'] as List? ?? []).isNotEmpty) ...[
                    Text(
                      'Source: ${(quiz['source_files'] as List).join(', ')}',
                      style: const TextStyle(
                        color: StudyStyle.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: (index + 1) / questions.length,
                      minHeight: 5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Eyebrow('Question ${index + 1} of ${questions.length}'),
                  const SizedBox(height: 15),
                  Text(
                    questions[index]['question'] as String,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontSize: 27, height: 1.3),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Choose the answer that feels right.',
                    style: TextStyle(color: StudyStyle.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 27),
                  for (var i = 0; i < 4; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: Semantics(
                        selected: answers[index] == i,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.all(17),
                            backgroundColor: answers[index] == i
                                ? StudyStyle.mint
                                : Colors.white,
                            side: BorderSide(
                              color: answers[index] == i
                                  ? StudyStyle.green
                                  : StudyStyle.line,
                              width: answers[index] == i ? 1.5 : 1,
                            ),
                          ),
                          onPressed: submitting ? null : () => onSelect(i),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 31,
                                height: 31,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: answers[index] == i
                                      ? StudyStyle.green
                                      : StudyStyle.canvas,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  String.fromCharCode(65 + i),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    color: answers[index] == i
                                        ? Colors.white
                                        : StudyStyle.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  questions[index]['options'][i] as String,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    fontWeight: answers[index] == i
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (answers[index] == i) ...[
                                const SizedBox(width: 10),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: StudyStyle.green,
                                  size: 19,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 17),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: StudyStyle.muted,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Take your time. Unanswered questions count as skipped.',
                          style: TextStyle(
                            fontSize: 11,
                            color: StudyStyle.muted,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
        ),
      ),
    ),
  );

  List<Widget> _results(BuildContext context) {
    final data = result!;
    final score = data['attempt']['score'] as int;
    final total = data['attempt']['total'] as int;
    return [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        decoration: BoxDecoration(
          color: StudyStyle.mint,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          children: [
            const Eyebrow('Practice complete'),
            const SizedBox(height: 24),
            SizedBox(
              width: 116,
              height: 116,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: score / total,
                      strokeWidth: 7,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xffdae4d2),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$score / $total',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                        ),
                      ),
                      const Text(
                        'correct',
                        style: TextStyle(fontSize: 12, color: StudyStyle.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              score == total
                  ? 'That’s a great understanding.'
                  : 'A little wiser than before.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 9),
            const Text(
              'Every answer is a chance to learn.\nLet’s look at what your notes say.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: StudyStyle.muted,
                fontSize: 13,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 29),
      Text('A closer look', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 6),
      const Text(
        'Your answers, explained with your sources.',
        style: TextStyle(color: StudyStyle.muted, fontSize: 12),
      ),
      const SizedBox(height: 20),
      for (var i = 0; i < (data['review'] as List).length; i++)
        _review(
          context,
          i,
          Map<String, dynamic>.from(data['review'][i] as Map),
          data['sources'] as List,
        ),
    ];
  }

  Widget _review(
    BuildContext context,
    int i,
    Map<String, dynamic> q,
    List<dynamic> sources,
  ) {
    final correct = answers[i] == q['answer_index'];
    final accent = correct ? StudyStyle.green : const Color(0xff9d692f);
    final citations = sources.where(
      (s) => (q['source_ids'] as List).contains(s['id']),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(21),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Eyebrow('Question ${i + 1}'),
                  const Spacer(),
                  StatusPill(
                    correct
                        ? 'Correct'
                        : answers[i] == -1
                        ? 'Skipped'
                        : 'Keep practising',
                    color: accent,
                    background: correct
                        ? StudyStyle.mint
                        : const Color(0xfffaf0e3),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Text(
                q['question'] as String,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              if (answers[i] != -1 && !correct) ...[
                const Eyebrow('Your answer'),
                const SizedBox(height: 5),
                Text(
                  q['options'][answers[i]] as String,
                  style: const TextStyle(color: StudyStyle.muted, fontSize: 13),
                ),
                const SizedBox(height: 13),
              ],
              const Eyebrow('Correct answer'),
              const SizedBox(height: 5),
              Text(
                q['options'][q['answer_index']] as String,
                style: const TextStyle(
                  color: StudyStyle.green,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                q['explanation'] as String,
                style: const TextStyle(
                  color: StudyStyle.muted,
                  fontSize: 13,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: StudyStyle.canvas,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.format_quote_rounded,
                          color: StudyStyle.green,
                          size: 20,
                        ),
                        SizedBox(width: 7),
                        Eyebrow('From your notes'),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '“${q['evidence']}”',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.7,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...citations.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '${s['filename']} · page ${s['page']}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: StudyStyle.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
