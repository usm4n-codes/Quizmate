import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_mate/core/ui/study_style.dart';
import 'package:quiz_mate/features/home/presentation/home_content.dart';
import 'package:quiz_mate/features/study/presentation/subject_content.dart';
import 'package:quiz_mate/features/study/presentation/quiz_content.dart';

final _capture = GlobalKey();
const _question = {
  'question': 'What happens to chromosomes during metaphase?',
  'options': [
    'They line up at the middle of the cell.',
    'They move to opposite poles.',
    'They become invisible.',
    'They form new nuclear envelopes.',
  ],
  'answer_index': 0,
  'explanation': 'During metaphase, chromosomes align at the cell’s centre, ready for separation in anaphase.',
  'source_ids': ['source-1'],
  'evidence':
      'During metaphase, chromosomes line up at the middle of the cell.',
};
const _quiz = {
  'id': 'quiz-1',
  'title': 'Stages of cell division',
  'questions': [_question, _question],
};

Future<void> _mount(
  WidgetTester tester,
  Widget screen, {
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _capture,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: StudyStyle.theme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _snapshot(WidgetTester tester, String name) async {
  final folder = Platform.environment['QUIZMATE_CAPTURE_DIR'];
  if (folder == null) return;
  final boundary =
      _capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$folder/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

SubjectContent _subject({
  int tab = 0,
  List<dynamic> documents = const [],
  VoidCallback? upload,
  TextEditingController? focus,
}) => SubjectContent(
  name: 'Cell biology',
  documents: documents,
  quizzes: const [],
  loading: false,
  busy: null,
  error: null,
  tab: tab,
  focus: focus!,
  onTab: (_) {},
  onUpload: upload ?? () {},
  onGenerate: () {},
  onOpen: (_) {},
  onRefresh: () async {},
);

void main() {
  setUpAll(() async {
    final configFile = File('.dart_tool/package_config.json');
    final config =
        jsonDecode(await configFile.readAsString()) as Map<String, dynamic>;
    final flutter = (config['packages'] as List).firstWhere(
      (p) => p['name'] == 'flutter',
    ) as Map;
    final package = Directory.fromUri(
      configFile.uri.resolve(flutter['rootUri'] as String),
    );
    final sdk = package.parent.parent;
    final folder =
        Platform.environment['QUIZMATE_FONT_DIR'] ??
        '${sdk.path}/bin/cache/artifacts/material_fonts';
    if (Directory(folder).existsSync()) {
      final loader = FontLoader('Roboto');
      for (final file in [
        'roboto-regular.ttf',
        'roboto-medium.ttf',
        'roboto-bold.ttf',
      ]) {
        loader.addFont(
          File('$folder/$file').readAsBytes().then(ByteData.sublistView),
        );
      }
      await loader.load();
      final icons = FontLoader('MaterialIcons');
      icons.addFont(
        File('$folder/materialicons-regular.otf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
      await icons.load();
    }
  });
  testWidgets('Dashboard lays out real subjects on a phone', (tester) async {
    var uploads = 0;
    await _mount(
      tester,
      HomeContent(
        email: 'student@example.com',
        subjects: const [
          {'name': 'Cell biology'},
          {'name': 'Organic chemistry'},
        ],
        loading: false,
        saving: false,
        error: null,
        onRefresh: () async {},
        onAdd: () {},
        onAddFile: () => uploads++,
        onLogout: () {},
        onOpen: (_) {},
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Add file'));
    expect(uploads, 1);
    await _snapshot(tester, 'dashboard');
    await tester.scrollUntilVisible(find.text('Cell biology'), 180);
    expect(find.text('Cell biology'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Add notes stays reachable after scrolling an empty subject', (
    tester,
  ) async {
    final focus = TextEditingController();
    addTearDown(focus.dispose);
    var uploads = 0;
    await _mount(tester, _subject(focus: focus, upload: () => uploads++));
    await _snapshot(tester, 'notes');
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add file'));
    expect(uploads, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Quiz setup explains missing notes and offers upload instead of a dead action',
    (tester) async {
      final focus = TextEditingController();
      addTearDown(focus.dispose);
      var uploads = 0;
      await _mount(
        tester,
        _subject(tab: 1, focus: focus, upload: () => uploads++),
      );
      await tester.tap(find.text('Add file'));
      expect(uploads, 1);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Ready notes enable the topic field with larger accessibility text',
    (tester) async {
      final focus = TextEditingController(text: 'Stages of cell division');
      addTearDown(focus.dispose);
      await _mount(
        tester,
        _subject(
          tab: 1,
          focus: focus,
          documents: const [
            {'id': 'doc-1', 'filename': 'biology.txt', 'status': 'ready'},
          ],
        ),
        scale: 1.3,
      );
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      expect(find.text('Create practice quiz'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _snapshot(tester, 'quiz-setup');
    },
  );

  testWidgets(
    'Quiz and result layouts support long answers and source references',
    (tester) async {
      await _mount(
        tester,
        QuizContent(
          quiz: _quiz,
          answers: const [0, -1],
          index: 0,
          submitting: false,
          result: null,
          onSelect: (_) {},
          onPrevious: () {},
          onNext: () {},
        ),
      );
      expect(tester.takeException(), isNull);
      await _snapshot(tester, 'quiz');
      await _mount(
        tester,
        QuizContent(
          quiz: _quiz,
          answers: const [0, -1],
          index: 0,
          submitting: false,
          result: const {
            'attempt': {'score': 1, 'total': 2},
            'review': [_question, _question],
            'sources': [
              {'id': 'source-1', 'filename': 'biology_test.txt', 'page': 1},
            ],
          },
          onSelect: (_) {},
          onPrevious: () {},
          onNext: () {},
        ),
      );
      expect(find.text('1 / 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _snapshot(tester, 'results');
    },
  );
}
