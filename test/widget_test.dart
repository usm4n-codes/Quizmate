import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_mate/features/study/presentation/quiz_screen.dart';
import 'package:quiz_mate/core/ui/study_style.dart';

void main() {
  testWidgets('Quiz preserves choices when moving between questions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: StudyStyle.theme(),
        home: QuizScreen(
          quiz: {
            'id': 'test',
            'title': 'Cell biology',
            'questions': [
              {
                'question': 'First question?',
                'options': ['Alpha', 'Beta', 'Gamma', 'Delta'],
              },
              {
                'question': 'Second question?',
                'options': ['One', 'Two', 'Three', 'Four'],
              },
            ],
          },
        ),
      ),
    );
    expect(find.text('QUESTION 1 OF 2'), findsOneWidget);
    await tester.tap(find.text('Alpha'));
    await tester.pump();
    await tester.ensureVisible(find.text('Next question'));
    await tester.tap(find.text('Next question'));
    await tester.pump();
    expect(find.text('QUESTION 2 OF 2'), findsOneWidget);
    await tester.ensureVisible(find.byIcon(Icons.arrow_back_rounded));
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pump();
    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Alpha'),
    );
    expect(button.style!.backgroundColor!.resolve({}), StudyStyle.mint);
    expect(tester.takeException(), isNull);
  });
}
