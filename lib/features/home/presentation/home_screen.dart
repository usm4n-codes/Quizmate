import 'package:flutter/material.dart';

import '../../../core/api/quiz_api.dart';
import '../../auth/services/auth_service.dart';
import '../../study/presentation/subject_screen.dart';
import 'home_content.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.email});
  final String email;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = QuizApi();
  List<dynamic> _subjects = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _api.request('/api/subjects');
      if (mounted) setState(() => _subjects = result['subjects'] as List);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    var name = '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New subject'),
        content: TextField(
          autofocus: true,
          maxLength: 80,
          onChanged: (v) => name = v,
          decoration: const InputDecoration(
            labelText: 'Subject name',
            hintText: 'e.g. Human Biology',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (name.trim().isNotEmpty) Navigator.pop(context, name.trim());
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await _api.request('/api/subjects', data: {'name': result});
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    try {
      await AuthService().signOut();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to sign out. Try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => HomeContent(
    email: widget.email,
    subjects: _subjects,
    loading: _loading,
    saving: _saving,
    error: _error,
    onRefresh: _load,
    onAdd: _add,
    onLogout: _logout,
    onOpen: (subject) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => SubjectScreen(subject: subject)),
    ),
  );
}
