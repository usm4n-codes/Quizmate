import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../home/presentation/home_screen.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _authService = AuthService();
  late final Stream<AuthState> _authChanges;

  @override
  void initState() {
    super.initState();
    _authChanges = _authService.authStateChanges;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authChanges,
      builder: (context, snapshot) {
        final session = snapshot.hasData
            ? snapshot.data!.session
            : _authService.currentSession;

        if (session == null) {
          return LoginScreen(
            callbackError: snapshot.hasError
                ? 'Sign-in could not be completed. Please try again.'
                : null,
          );
        }

        return HomeScreen(email: session.user.email ?? 'QuizMate user');
      },
    );
  }
}
