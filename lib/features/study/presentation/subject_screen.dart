import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/api/quiz_api.dart';
import 'quiz_screen.dart';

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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.subject['name'] as String)),
    body: RefreshIndicator(
      onRefresh: () async {
        if (_busy == null) await _load();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'A little practice.\nA deeper understanding.',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          if (_busy != null) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
            Text(_busy!),
            const SizedBox(height: 20),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  'Study material',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton.icon(
                onPressed: _busy == null ? _upload : null,
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Upload'),
              ),
            ],
          ),
          const Text('PDF or TXT · up to 5 MiB · selectable text'),
          const SizedBox(height: 12),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null) ...[
            Text(_error!),
            TextButton(
              onPressed: _busy == null ? _load : null,
              child: const Text('Try again'),
            ),
          ] else if (_documents.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Add your first set of notes to start creating source-grounded quizzes.',
                ),
              ),
            )
          else
            ..._documents.map(
              (doc) => Card(
                child: ListTile(
                  leading: Icon(
                    doc['status'] == 'ready'
                        ? Icons.task_alt_rounded
                        : Icons.description_outlined,
                  ),
                  title: Text(doc['filename'] as String),
                  subtitle: Text(
                    doc['status'] == 'ready'
                        ? '${doc['chunk_count']} passages ready'
                        : '${doc['status']}: ${doc['error'] ?? 'Refresh to check progress'}',
                  ),
                ),
              ),
            ),
          const SizedBox(height: 28),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What shall we practise?',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Create 5 questions from relevant passages in your notes.',
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _focus,
                    maxLength: 300,
                    enabled: _busy == null,
                    decoration: const InputDecoration(
                      labelText: 'Topic or learning goal',
                      hintText: 'e.g. Stages of cell division',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                          _busy == null &&
                              _documents.any((d) => d['status'] == 'ready')
                          ? _generate
                          : null,
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('Create practice quiz'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text('Saved quizzes', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (!_loading && _quizzes.isEmpty)
            const Text('Your generated quizzes will appear here.'),
          ..._quizzes.map(
            (quiz) => Card(
              child: ListTile(
                title: Text(quiz['title'] as String),
                subtitle: const Text('Open practice quiz'),
                trailing: const Icon(Icons.arrow_forward),
                onTap: _busy == null ? () => _open(quiz['id'] as String) : null,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

