import 'package:flutter/material.dart';

import '../../../core/api/quiz_api.dart';
import '../../../core/ui/confirm_delete.dart';
import '../../auth/services/auth_service.dart';
import '../../study/presentation/subject_screen.dart';
import 'home_content.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.email, this.api});
  final String email;
  final QuizApi? api;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _api = widget.api ?? QuizApi();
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

  Future<void> _add({bool uploadAfter = false}) async {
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
      final created = await _api.request(
        '/api/subjects',
        data: {'name': result},
      );
      if (!mounted) return;
      await _openSubject(
        Map<String, dynamic>.from(created['subject'] as Map),
        upload: uploadAfter,
      );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteSubject(Map<String, dynamic> subject) async {
    if (_saving || _loading) return;
    setState(() => _saving = true);
    try {
      final confirmed = await confirmDelete(
        context,
        title: 'Delete subject?',
        message:
            'Delete "${subject['name']}" and all its files, quizzes and attempts? This cannot be undone.',
      );
      if (!confirmed || !mounted) return;
      await _api.request('/api/subjects/${subject['id']}', method: 'DELETE');
      if (!mounted) return;
      setState(() => _subjects.removeWhere((s) => s['id'] == subject['id']));
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Subject deleted.')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'.replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openSubject(
    Map<String, dynamic> subject, {
    bool upload = false,
  }) => Navigator.push<void>(
    context,
    MaterialPageRoute<void>(
      builder: (_) => SubjectScreen(subject: subject, uploadOnOpen: upload),
    ),
  );

  Future<void> _addFile() async {
    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .75,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Where should this file go?',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose a subject, then select a PDF, DOCX or TXT file (up to 5 MiB).',
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.create_new_folder_outlined),
                title: const Text('Create a new subject'),
                onTap: () => Navigator.pop(sheetContext, <String, dynamic>{}),
              ),
              for (final subject in _subjects)
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(subject['name'] as String),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(
                    sheetContext,
                    Map<String, dynamic>.from(subject as Map),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    if (selected.isEmpty) {
      await _add(uploadAfter: true);
    } else {
      await _openSubject(selected, upload: true);
      if (mounted) await _load();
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
    onRefresh: () async {
      if (!_saving) await _load();
    },
    onAdd: _add,
    onAddFile: _addFile,
    onLogout: _logout,
    onOpen: (subject) => _openSubject(subject),
    onDelete: _deleteSubject,
  );
}
