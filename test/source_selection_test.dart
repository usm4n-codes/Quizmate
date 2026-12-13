import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_mate/core/ui/study_style.dart';
import 'package:quiz_mate/features/study/presentation/subject_content.dart';

void main() {
  testWidgets('A ready file must be selected before generation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final focus = TextEditingController(text: 'Mitosis');
    addTearDown(focus.dispose);
    String? selected;
    var generated = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: StudyStyle.theme(),
        home: StatefulBuilder(
          builder: (context, update) => SubjectContent(
            name: 'Biology',
            documents: const [
              {'id': 'one', 'filename': 'cells.txt', 'status': 'ready'},
              {'id': 'two', 'filename': 'genetics.pdf', 'status': 'ready'},
              {'id': 'three', 'filename': 'failed.txt', 'status': 'failed'},
            ],
            quizzes: const [],
            loading: false,
            busy: null,
            error: null,
            tab: 1,
            focus: focus,
            documentId: selected,
            onDocument: (value) => update(() => selected = value),
            onTab: (_) {},
            onUpload: () {},
            onGenerate: () => generated++,
            onOpen: (_) {},
            onRefresh: () async {},
          ),
        ),
      ),
    );
    final create = find.widgetWithText(OutlinedButton, 'Create practice quiz');
    expect(tester.widget<OutlinedButton>(create).onPressed, isNull);
    await Scrollable.ensureVisible(
      tester.element(find.text('Choose a processed file')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('source-file')),
        matching: find.byType(DropdownButton<String>),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('failed.txt'), findsNothing);
    await tester.tap(find.text('genetics.pdf').last);
    await tester.pumpAndSettle();
    expect(selected, 'two');
    expect(tester.widget<OutlinedButton>(create).onPressed, isNotNull);
    await tester.tap(create);
    expect(generated, 1);
    expect(tester.takeException(), isNull);
  });
}
