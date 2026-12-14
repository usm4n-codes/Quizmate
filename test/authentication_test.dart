import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:quiz_mate/core/ui/study_style.dart';
import 'package:quiz_mate/features/auth/presentation/login_screen.dart';
import 'package:quiz_mate/features/auth/services/auth_service.dart';
import 'package:quiz_mate/features/startup/presentation/startup_screen.dart';

class FakeAuth extends AuthService {
  String? email, password;
  int registrations = 0, signIns = 0, googleLaunches = 0;
  bool confirmationRequired = true, launchSuccess = true;
  bool reject = false;
  Completer<void>? pending;

  @override
  Future<bool> signUp({required String email, required String password}) async {
    registrations++;
    this.email = email;
    this.password = password;
    if (pending != null) await pending!.future;
    if (reject) {
      throw const AuthException('Registration is temporarily unavailable.');
    }
    return confirmationRequired;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signIns++;
    this.email = email;
    this.password = password;
  }

  @override
  Future<bool> signInWithGoogle() async {
    googleLaunches++;
    return launchSuccess;
  }
}

Future<void> mount(
  WidgetTester tester,
  FakeAuth auth, {
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: StudyStyle.theme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: LoginScreen(authService: auth),
    ),
  );
  await tester.pumpAndSettle();
}

Finder key(String name) => find.byKey(ValueKey(name));

Future<void> tap(WidgetTester tester, String name) async {
  await tester.ensureVisible(key(name));
  await tester.pumpAndSettle();
  await tester.tap(key(name));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> signupFields(WidgetTester tester) async {
  await tap(tester, 'switch-auth-mode');
  await tester.enterText(key('auth-email'), 'student@example.com ');
  await tester.enterText(key('auth-password'), 'StudyPass123');
  await tester.enterText(key('auth-confirmation'), 'StudyPass123');
}

void main() {
  testWidgets('Signup validates confirmation and explains email verification', (
    tester,
  ) async {
    final auth = FakeAuth();
    await mount(tester, auth);
    await signupFields(tester);
    await tester.enterText(key('auth-confirmation'), 'different');
    await tap(tester, 'email-auth');
    expect(auth.registrations, 0);
    expect(find.text('Passwords do not match.'), findsOneWidget);
    await tester.enterText(key('auth-confirmation'), 'StudyPass123');
    await tap(tester, 'email-auth');
    expect(auth.registrations, 1);
    expect(auth.email, 'student@example.com');
    expect(find.textContaining('Check your inbox'), findsOneWidget);
    expect(key('auth-confirmation'), findsNothing);
    expect(
      tester.widget<TextFormField>(key('auth-password')).controller!.text,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Email signin preserves existing shorter passwords', (
    tester,
  ) async {
    final auth = FakeAuth();
    await mount(tester, auth);
    await tester.enterText(key('auth-email'), 'student@example.com');
    await tester.enterText(key('auth-password'), 'old123');
    await tap(tester, 'email-auth');
    expect(auth.signIns, 1);
    expect(auth.password, 'old123');
    expect(auth.registrations, 0);
  });

  testWidgets(
    'Google works from both modes and launching is not a signed-in session',
    (tester) async {
      final auth = FakeAuth();
      await mount(tester, auth);
      await tap(tester, 'google-auth');
      expect(auth.googleLaunches, 1);
      expect(
        find.textContaining('Finish signing in with Google'),
        findsOneWidget,
      );
      expect(find.byType(LoginScreen), findsOneWidget);
      await tap(tester, 'switch-auth-mode');
      await tap(tester, 'google-auth');
      expect(auth.googleLaunches, 2);
      expect(auth.registrations, 0);
      expect(key('auth-confirmation'), findsOneWidget);
    },
  );

  testWidgets('Google launch failure is visible and retry remains available', (
    tester,
  ) async {
    final auth = FakeAuth()..launchSuccess = false;
    await mount(tester, auth);
    await tap(tester, 'google-auth');
    expect(find.textContaining('Could not open Google'), findsOneWidget);
    auth.launchSuccess = true;
    await tap(tester, 'google-auth');
    expect(auth.googleLaunches, 2);
    expect(find.textContaining('Could not open Google'), findsNothing);
  });

  testWidgets(
    'Pending signup prevents duplicate actions and failure preserves email',
    (tester) async {
      final auth = FakeAuth()
        ..pending = Completer<void>()
        ..reject = true;
      addTearDown(() {
        if (!auth.pending!.isCompleted) auth.pending!.complete();
      });
      await mount(tester, auth);
      await signupFields(tester);
      await tap(tester, 'email-auth');
      expect(tester.widget<FilledButton>(key('email-auth')).onPressed, isNull);
      expect(
        tester.widget<OutlinedButton>(key('google-auth')).onPressed,
        isNull,
      );
      expect(
        tester.widget<TextButton>(key('switch-auth-mode')).onPressed,
        isNull,
      );
      auth.pending!.complete();
      await tester.pumpAndSettle();
      expect(auth.registrations, 1);
      expect(
        find.text('Registration is temporarily unavailable.'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextFormField>(key('auth-email')).controller!.text.trim(),
        'student@example.com',
      );
    },
  );

  testWidgets(
    'Signup with an immediate session does not claim email was sent',
    (tester) async {
      final auth = FakeAuth()..confirmationRequired = false;
      await mount(tester, auth);
      await signupFields(tester);
      await tap(tester, 'email-auth');
      expect(auth.registrations, 1);
      expect(find.textContaining('Check your inbox'), findsNothing);
    },
  );

  testWidgets('Signup stays usable with large text', (tester) async {
    await mount(tester, FakeAuth(), scale: 2);
    await tap(tester, 'switch-auth-mode');
    await tester.ensureVisible(key('auth-confirmation'));
    await tester.pumpAndSettle();
    expect(key('auth-confirmation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Splash waits for initialization and then opens the app without a timer',
    (tester) async {
      final ready = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          theme: StudyStyle.theme(),
          home: StartupScreen(
            initialize: () => ready.future,
            readyBuilder: (_) => const Text('Ready app'),
          ),
        ),
      );
      expect(find.text('QuizMate'), findsOneWidget);
      expect(find.text('Ready app'), findsNothing);
      ready.complete();
      await tester.pumpAndSettle();
      expect(find.text('Ready app'), findsOneWidget);
    },
  );

  testWidgets('Failed initialization presents retry and can recover', (
    tester,
  ) async {
    var attempts = 0;
    Future<void> initialize() async {
      if (++attempts == 1) throw StateError('test failure');
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: StudyStyle.theme(),
        home: StartupScreen(
          initialize: initialize,
          readyBuilder: (_) => const Text('Ready app'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Ready app'), findsOneWidget);
  });
}
