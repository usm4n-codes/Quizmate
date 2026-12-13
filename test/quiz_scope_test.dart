import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_mate/core/ui/study_style.dart';
import 'package:quiz_mate/features/study/presentation/subject_content.dart';

void main() {
  testWidgets(
    'Scope changes preserve file choices and topic and gate generation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final focus = TextEditingController(text: 'Mitosis');
      addTearDown(focus.dispose);
      var scope = 'file';
      final selected = <String>{};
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
                {'id': 'bad', 'filename': 'failed.txt', 'status': 'failed'},
              ],
              quizzes: const [],
              loading: false,
              busy: null,
              error: null,
              tab: 1,
              focus: focus,
              documentId: 'one',
              scope: scope,
              documentIds: selected,
              onScope: (value) => update(() => scope = value),
              onToggleDocument: (id) => update(() {
                if (!selected.remove(id)) selected.add(id);
              }),
              onTab: (_) {},
              onUpload: () {},
              onGenerate: () => generated++,
              onOpen: (_) {},
              onRefresh: () async {},
            ),
          ),
        ),
      );
      final create = find.widgetWithText(
        OutlinedButton,
        'Create practice quiz',
      );
      Future<void> chooseScope(String label) async {
        final field = find.byKey(const ValueKey('quiz-scope'));
        await Scrollable.ensureVisible(tester.element(field), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: field,
            matching: find.byType(DropdownButton<String>),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      expect(tester.widget<OutlinedButton>(create).onPressed, isNotNull);
      await chooseScope('Selected files');
      expect(tester.widget<OutlinedButton>(create).onPressed, isNull);
      expect(find.text('failed.txt'), findsNothing);
      final first = find.byKey(const ValueKey('select-one'));
      await Scrollable.ensureVisible(tester.element(first), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: first, matching: find.byType(Checkbox)),
      );
      await tester.pumpAndSettle();
      expect(selected, {'one'});
      expect(tester.widget<OutlinedButton>(create).onPressed, isNotNull);
      await tester.tap(create);
      expect(generated, 1);
      await chooseScope('Whole subject');
      expect(find.byKey(const ValueKey('source-file')), findsNothing);
      expect(tester.widget<OutlinedButton>(create).onPressed, isNotNull);
      await chooseScope('One file');
      expect(find.byKey(const ValueKey('source-file')), findsOneWidget);
      expect(tester.widget<OutlinedButton>(create).onPressed, isNotNull);
      await chooseScope('Selected files');
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(const ValueKey('select-one')))
            .value,
        isTrue,
      );
      expect(focus.text, 'Mitosis');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Whole subject with no ready notes keeps generation unavailable',
    (tester) async {
      final focus = TextEditingController();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: StudyStyle.theme(),
          home: SubjectContent(
            name: 'Biology',
            documents: const [
              {'id': 'bad', 'filename': 'failed.txt', 'status': 'failed'},
            ],
            quizzes: const [],
            loading: false,
            busy: null,
            error: null,
            tab: 1,
            focus: focus,
            scope: 'subject',
            onScope: (_) {},
            onTab: (_) {},
            onUpload: () {},
            onGenerate: () {},
            onOpen: (_) {},
            onRefresh: () async {},
          ),
        ),
      );
      expect(find.text('Create practice quiz'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
