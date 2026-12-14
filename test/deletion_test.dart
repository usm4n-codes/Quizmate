import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_mate/core/api/quiz_api.dart';
import 'package:quiz_mate/core/ui/study_style.dart';
import 'package:quiz_mate/features/home/presentation/home_screen.dart';
import 'package:quiz_mate/features/study/presentation/subject_screen.dart';

class FakeApi extends QuizApi {
  final deleted = <String>[];
  String? failure;
  Completer<void>? pending;

  @override
  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? data,
    List<int>? fileBytes,
    String? filename,
    String? method,
  }) async {
    if (method == 'DELETE') {
      deleted.add(path);
      if (pending != null) await pending!.future;
      if (failure != null) throw Exception(failure);
      return {'deleted': true};
    }
    if (path == '/api/subjects') {
      return {
        'subjects': [
          {'id': 's', 'name': 'Biology'},
        ],
      };
    }
    if (path.endsWith('/documents')) {
      return {
        'documents': [
          {'id': 'd', 'filename': 'notes.txt', 'status': 'ready'},
          {'id': 'failed', 'filename': 'broken.txt', 'status': 'failed'},
        ],
      };
    }
    if (path.endsWith('/quizzes')) {
      return {
        'quizzes': [
          {'id': 'q', 'title': 'Water cycle'},
        ],
      };
    }
    throw StateError('Unexpected request: $method $path');
  }
}

Future<void> showSubject(WidgetTester tester, FakeApi api) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: StudyStyle.theme(),
      home: SubjectScreen(
        subject: const {'id': 's', 'name': 'Biology'},
        api: api,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).first;
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(finder, 250, scrollable: scrollable);
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  // A confirmation leaves an indeterminate busy indicator behind the modal.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('File delete requires confirmation and clears source selection', (
    tester,
  ) async {
    final api = FakeApi();
    await showSubject(tester, api);
    await tapVisible(tester, find.byTooltip('Delete file notes.txt'));
    expect(find.text('Delete file?'), findsOneWidget);
    expect(
      find.textContaining('Existing quizzes keep their saved source excerpts'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.deleted, isEmpty);
    expect(find.text('notes.txt'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Delete file notes.txt'));
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(api.deleted, ['/api/subjects/s/documents/d']);
    expect(find.text('notes.txt'), findsNothing);
    expect(find.text('broken.txt'), findsOneWidget);
    await tapVisible(tester, find.text('Quizzes  1'));
    expect(find.text('Create practice quiz'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Water cycle'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Water cycle'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Failed file delete keeps material and supports retry', (
    tester,
  ) async {
    final api = FakeApi()..failure = 'Storage unavailable. Retry.';
    await showSubject(tester, api);
    await tapVisible(tester, find.byTooltip('Delete file notes.txt'));
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsOneWidget);
    expect(find.text('Storage unavailable. Retry.'), findsOneWidget);
    api.failure = null;
    await tapVisible(tester, find.byTooltip('Delete file notes.txt'));
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsNothing);
    expect(api.deleted.length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quiz deletion removes saved practice without deleting notes', (
    tester,
  ) async {
    final api = FakeApi();
    await showSubject(tester, api);
    await tapVisible(tester, find.text('Quizzes  1'));
    await tapVisible(tester, find.byTooltip('Delete quiz Water cycle'));
    expect(find.textContaining('all its attempts'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(api.deleted, ['/api/quizzes/q']);
    expect(find.text('Water cycle'), findsNothing);
    await tapVisible(tester, find.text('Notes  2'));
    await tester.scrollUntilVisible(
      find.text('notes.txt'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('notes.txt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Subject delete confirms cascading loss and cancel leaves data', (
    tester,
  ) async {
    final api = FakeApi();
    await tester.pumpWidget(
      MaterialApp(
        theme: StudyStyle.theme(),
        home: HomeScreen(email: 'student@example.com', api: api),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Delete subject Biology'));
    expect(
      find.textContaining('all its files, quizzes and attempts'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.deleted, isEmpty);
    await tapVisible(tester, find.byTooltip('Delete subject Biology'));
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(api.deleted, ['/api/subjects/s']);
    expect(find.text('Biology'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('In-flight delete disables repeated deletes and generation', (
    tester,
  ) async {
    final api = FakeApi()..pending = Completer<void>();
    addTearDown(() {
      if (!api.pending!.isCompleted) api.pending!.complete();
    });
    await showSubject(tester, api);
    await tapVisible(tester, find.byTooltip('Delete file notes.txt'));
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    for (final name in ['notes.txt', 'broken.txt']) {
      final button = find.ancestor(
        of: find.byTooltip('Delete file $name'),
        matching: find.byType(IconButton),
      );
      expect(tester.widget<IconButton>(button).onPressed, isNull);
    }
    expect(api.deleted.length, 1);
    api.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
