import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_mate/core/ui/study_style.dart';
import 'package:quiz_mate/features/auth/presentation/login_screen.dart';
import 'package:quiz_mate/features/startup/presentation/startup_screen.dart';

void main() {
  setUpAll(() async {
    final configFile = File('.dart_tool/package_config.json');
    final config =
        jsonDecode(await configFile.readAsString()) as Map<String, dynamic>;
    final flutter = (config['packages'] as List).firstWhere(
      (p) => p['name'] == 'flutter',
    ) as Map;
    final sdk = Directory.fromUri(
      configFile.uri.resolve(flutter['rootUri'] as String),
    ).parent.parent;
    final folder = '${sdk.path}/bin/cache/artifacts/material_fonts';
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
  });
  testWidgets('Render authentication and splash fixtures', (tester) async {
    final folder = Platform.environment['QUIZMATE_CAPTURE_DIR'];
    if (folder == null) return;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final capture = GlobalKey();
    Future<void> save(String name) async {
      final boundary =
          capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('$folder/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await tester.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: MaterialApp(
          theme: StudyStyle.theme(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(LoginScreen));
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/branding/quizmate_logo.png'),
        context,
      );
      await precacheImage(
        const AssetImage('assets/branding/google_g.png'),
        context,
      );
    });
    await tester.pumpAndSettle();
    await save('signin');
    final switcher = find.byKey(const ValueKey('switch-auth-mode'));
    await tester.ensureVisible(switcher);
    await tester.tap(switcher);
    await tester.pumpAndSettle();
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    await save('signup');
    final pending = Completer<void>();
    await tester.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: MaterialApp(
          theme: StudyStyle.theme(),
          home: StartupScreen(initialize: () => pending.future),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await save('splash');
    await tester.pumpWidget(const SizedBox());
    pending.complete();
  });
}
