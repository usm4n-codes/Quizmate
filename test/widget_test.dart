import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_mate/features/study/presentation/quiz_screen.dart';

void main() {
  testWidgets('Quiz preserves choices when moving between questions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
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
    expect(find.text('Question 1 of 2'), findsOneWidget);
    await tester.tap(find.text('A.  Alpha'));
    await tester.pump();
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.text('Question 2 of 2'), findsOneWidget);
    await tester.ensureVisible(find.text('Previous'));
    await tester.tap(find.text('Previous'));
    await tester.pump();
    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'A.  Alpha'),
    );
    expect(button.style!.backgroundColor!.resolve({}), const Color(0xffe0f2eb));
    expect(tester.takeException(), isNull);
  });
}
