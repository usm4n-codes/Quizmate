import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/ui/quizmate_logo.dart';
import '../../../core/ui/study_style.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.authService, this.callbackError});
  final AuthService? authService;
  final String? callbackError;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  late final _auth = widget.authService ?? AuthService();
  bool _signUp = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _switchMode() {
    if (_busy) return;
    setState(() {
      _signUp = !_signUp;
      _password.clear();
      _confirmation.clear();
      _error = null;
      _notice = null;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      if (_signUp) {
        final confirmEmail = await _auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (!mounted) return;
        if (confirmEmail) {
          setState(() {
            _signUp = false;
            _password.clear();
            _confirmation.clear();
            _notice = 'Check your inbox for a confirmation email. Open the link on this device, then return to QuizMate to sign in.';
          });
        }
      } else {
        await _auth.signIn(email: _email.text.trim(), password: _password.text);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Unable to continue. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final launched = await _auth.signInWithGoogle();
      if (!mounted) return;
      setState(() {
        if (launched) {
          _notice = 'Finish signing in with Google in your browser. You will return here automatically. If you cancelled, you can try again.';
        } else {
          _error = 'Could not open Google sign-in. Please try again.';
        }
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to start Google sign-in. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        QuizMateLogo(size: 52),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'QuizMate',
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Eyebrow(
                      _signUp
                          ? 'Your next chapter starts here'
                          : 'A fresh page awaits',
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _signUp
                          ? 'Make room\nfor discovery.'
                          : 'Good to have\nyou back.',
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(fontSize: 38),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _signUp
                          ? 'Create your account. Turn your notes into knowledge.'
                          : 'Your notes. Your pace. A clearer way to learn.',
                      style: const TextStyle(
                        color: StudyStyle.muted,
                        fontSize: 15,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _signUp
                                  ? 'Create your study space'
                                  : 'Sign in to your study space',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 22),
                            OutlinedButton.icon(
                              key: const ValueKey('google-auth'),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xff1f1f1f),
                                side: const BorderSide(
                                  color: Color(0xff747775),
                                ),
                                textStyle: const TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: _busy ? null : _google,
                              icon: Image.asset(
                                'assets/branding/google_g.png',
                                width: 20,
                                height: 20,
                                excludeFromSemantics: true,
                              ),
                              label: const Text('Continue with Google'),
                            ),
                            const SizedBox(height: 18),
                            const Row(
                              children: [
                                Expanded(child: Divider()),
                                Flexible(
                                  flex: 3,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      'or use email',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: StudyStyle.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(child: Divider()),
                              ],
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              key: const ValueKey('auth-email'),
                              controller: _email,
                              enabled: !_busy,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                              decoration: const InputDecoration(
                                labelText: 'Email address',
                                prefixIcon: Icon(
                                  Icons.alternate_email_rounded,
                                  size: 19,
                                ),
                              ),
                              validator: (value) =>
                                  RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                      .hasMatch(value?.trim() ?? '')
                                  ? null
                                  : 'Enter a valid email address.',
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              key: const ValueKey('auth-password'),
                              controller: _password,
                              enabled: !_busy,
                              obscureText: _hidePassword,
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: _signUp
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              autofillHints: [
                                _signUp
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              onFieldSubmitted: _signUp
                                  ? null
                                  : (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                helperText: _signUp
                                    ? 'Use at least 8 characters.'
                                    : null,
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 19,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: _hidePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  onPressed: _busy
                                      ? null
                                      : () => setState(
                                          () => _hidePassword = !_hidePassword,
                                        ),
                                  icon: Icon(
                                    _hidePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 19,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Enter your password.';
                                }
                                if (_signUp && value.length < 8) {
                                  return 'Use at least 8 characters.';
                                }
                                return null;
                              },
                            ),
                            if (_signUp) ...[
                              const SizedBox(height: 18),
                              TextFormField(
                                key: const ValueKey('auth-confirmation'),
                                controller: _confirmation,
                                enabled: !_busy,
                                obscureText: _hidePassword,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: const InputDecoration(
                                  labelText: 'Confirm password',
                                  prefixIcon: Icon(
                                    Icons.lock_outline_rounded,
                                    size: 19,
                                  ),
                                ),
                                validator: (value) => value == _password.text
                                    ? null
                                    : 'Passwords do not match.',
                              ),
                            ],
                            if (_error != null ||
                                widget.callbackError != null) ...[
                              const SizedBox(height: 16),
                              Text(
                                _error ?? widget.callbackError!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                            if (_notice != null) ...[
                              const SizedBox(height: 16),
                              Text(
                                _notice!,
                                style: const TextStyle(
                                  color: StudyStyle.green,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            FilledButton(
                              key: const ValueKey('email-auth'),
                              onPressed: _busy ? null : _submit,
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _signUp ? 'Create account' : 'Sign in',
                                    ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              key: const ValueKey('switch-auth-mode'),
                              onPressed: _busy ? null : _switchMode,
                              child: Text(
                                _signUp
                                    ? 'Already have an account? Sign in'
                                    : 'New to QuizMate? Create an account',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'A little curiosity goes a long way.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: StudyStyle.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
