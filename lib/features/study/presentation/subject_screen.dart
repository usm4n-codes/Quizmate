import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/api/quiz_api.dart';
import 'quiz_screen.dart';
import 'subject_content.dart';

class SubjectScreen extends StatefulWidget {
  const SubjectScreen({super.key, required this.subject});
  final Map<String, dynamic> subject;
  @override
  State<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends State<SubjectScreen> {
  final _api = QuizApi();
  final _focus = TextEditingController();
  List<dynamic> _documents = [];
  List<dynamic> _quizzes = [];
  bool _loading = true;
  int _tab = 0;
  String? _busy;
  String? _error;
  String get _path => '/api/subjects/${widget.subject['id']}';
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _api.request('$_path/documents'),
        _api.request('$_path/quizzes'),
      ]);
      if (mounted) {
        setState(() {
          _documents = results[0]['documents'] as List;
          _quizzes = results[1]['quizzes'] as List;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = '$e'.replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _upload() async {
    setState(() => _busy = 'Choose your notes…');
    try {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt'],
      );
      if (selection.isEmpty || !mounted) return;
      final file = selection.first;
      if ((file.lengthSync() ?? 0) > 5 * 1024 * 1024) {
        throw Exception('Choose a PDF or TXT file smaller than 5 MiB.');
      }
      final buffer = BytesBuilder(copy: false);
      await for (final chunk in file.readAsByteStream()) {
        if (buffer.length + chunk.length > 5 * 1024 * 1024) {
          throw Exception('Choose a file smaller than 5 MiB.');
        }
        buffer.add(chunk);
      }
      if (!mounted) return;
      setState(() => _busy = 'Reading notes and building your study index…');
      await _api.request(
        '$_path/documents',
        fileBytes: buffer.takeBytes(),
        filename: file.name,
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
        await _load();
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _generate() async {
    if (_focus.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a topic from your notes.')),
      );
      return;
    }
    setState(() => _busy = 'Finding relevant passages and creating your quiz…');
    try {
      final result = await _api.request(
        '$_path/quizzes',
        data: {'focus': _focus.text.trim(), 'count': 5},
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => QuizScreen(
            quiz: Map<String, dynamic>.from(result['quiz'] as Map),
          ),
        ),
      );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _open(String id) async {
    setState(() => _busy = 'Opening your quiz…');
    try {
      final result = await _api.request('/api/quizzes/$id');
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => QuizScreen(
            quiz: Map<String, dynamic>.from(result['quiz'] as Map),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) => SubjectContent(
    name: widget.subject['name'] as String,
    documents: _documents,
    quizzes: _quizzes,
    loading: _loading,
    busy: _busy,
    error: _error,
    tab: _tab,
    focus: _focus,
    onTab: (value) => setState(() => _tab = value),
    onUpload: _upload,
    onGenerate: _generate,
    onOpen: _open,
    onRefresh: _load,
  );
}
