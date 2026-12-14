import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../core/api/quiz_api.dart';
import '../../../core/ui/confirm_delete.dart';
import 'quiz_screen.dart';
import 'subject_content.dart';

class SubjectScreen extends StatefulWidget {
  const SubjectScreen({
    super.key,
    required this.subject,
    this.uploadOnOpen = false,
    this.api,
  });
  final Map<String, dynamic> subject;
  final bool uploadOnOpen;
  final QuizApi? api;
  @override
  State<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends State<SubjectScreen> {
  late final _api = widget.api ?? QuizApi();
  final _focus = TextEditingController();
  List<dynamic> _documents = [];
  List<dynamic> _quizzes = [];
  bool _loading = true;
  int _tab = 0;
  String? _busy;
  String? _error;
  String? _uploadError;
  String? _generationError;
  String? _deleteError;
  String? _documentId;
  int _count = 5;
  String _scope = 'file';
  final Set<String> _documentIds = {};
  String get _path => '/api/subjects/${widget.subject['id']}';
  @override
  void initState() {
    super.initState();
    _load();
    if (widget.uploadOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _upload();
      });
    }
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
      _deleteError = null;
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
          _syncDocumentSelection();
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

  void _syncDocumentSelection() {
    final ready = _documents.where((d) => d['status'] == 'ready');
    _documentIds.removeWhere((id) => !ready.any((d) => d['id'] == id));
    if (!ready.any((d) => d['id'] == _documentId)) {
      _documentId = ready.length == 1 ? ready.first['id'] as String : null;
    }
  }

  Future<void> _delete(Map<String, dynamic> item, {required bool file}) async {
    if (_busy != null || _loading) return;
    setState(() {
      _busy = 'Confirm deletion…';
      _deleteError = null;
    });
    try {
      final label = item[file ? 'filename' : 'title'];
      final confirmed = await confirmDelete(
        context,
        title: file ? 'Delete file?' : 'Delete quiz?',
        message: file
            ? 'Delete "$label" and its study index? Existing quizzes keep their saved source excerpts. This cannot be undone.'
            : 'Delete "$label" and all its attempts? Your uploaded files will remain. This cannot be undone.',
      );
      if (!confirmed || !mounted) return;
      setState(() => _busy = file ? 'Deleting file…' : 'Deleting quiz…');
      await _api.request(
        file ? '$_path/documents/${item['id']}' : '/api/quizzes/${item['id']}',
        method: 'DELETE',
      );
      if (!mounted) return;
      setState(() {
        if (file) {
          _documents = _documents.where((d) => d['id'] != item['id']).toList();
          _syncDocumentSelection();
          _generationError = null;
        } else {
          _quizzes = _quizzes.where((q) => q['id'] != item['id']).toList();
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(file ? 'File deleted.' : 'Quiz deleted.')),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _deleteError = '$e'.replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _upload() async {
    if (_busy != null) return;
    setState(() {
      _uploadError = null;
      _tab = 0;
      _busy = 'Choose your notes...';
    });
    try {
      final selection = await FilePicker.pickFiles(
        // Some Android document providers mislabel PDF/DOCX/TXT MIME types.
        // Let Android show files, then validate the name before reading/uploading.
        type: Platform.isAndroid ? FileType.any : FileType.custom,
        allowedExtensions: Platform.isAndroid ? null : ['pdf', 'txt', 'docx'],
      );
      if (selection.isEmpty || !mounted) return;
      final file = selection.first;
      final name = file.name.toLowerCase();
      if (!name.endsWith('.pdf') &&
          !name.endsWith('.txt') &&
          !name.endsWith('.docx')) {
        throw Exception(
          'This file type is not supported. Choose a PDF, DOCX or TXT file.',
        );
      }
      if ((file.lengthSync() ?? 0) > 5 * 1024 * 1024) {
        throw Exception('Choose a PDF, DOCX or TXT file smaller than 5 MiB.');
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${file.name} added to this subject.')),
      );
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() => _uploadError = '$e'.replaceFirst('Exception: ', ''));
        await _load();
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _generate() async {
    if (_busy != null) return;
    if ((_scope == 'file' && _documentId == null) ||
        (_scope == 'selected' && _documentIds.isEmpty)) {
      setState(
        () => _generationError = 'Choose the source files for this quiz first.',
      );
      return;
    }
    if (_focus.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a topic from your notes.')),
      );
      return;
    }
    setState(() {
      _generationError = null;
      _busy = 'Finding passages in your quiz scope and creating your quiz…';
    });
    try {
      final result = await _api.request(
        '$_path/quizzes',
        data: {
          'focus': _focus.text.trim(),
          'count': _count,
          'scope': _scope,
          if (_scope == 'file') 'document_id': _documentId,
          if (_scope == 'selected') 'document_ids': _documentIds.toList(),
        },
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
        setState(() => _generationError = '$e'.replaceFirst('Exception: ', ''));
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
    error:
        _deleteError ??
        (_uploadError == null
            ? _error
            : 'File was not added: $_uploadError. Tap Add file to retry.'),
    tab: _tab,
    focus: _focus,
    onTab: (value) => setState(() => _tab = value),
    onUpload: _upload,
    onGenerate: _generate,
    documentId: _documentId,
    scope: _scope,
    documentIds: _documentIds,
    onScope: (value) => setState(() {
      _scope = value;
      _generationError = null;
    }),
    onToggleDocument: (id) => setState(() {
      if (!_documentIds.remove(id)) _documentIds.add(id);
      _generationError = null;
    }),
    count: _count,
    generationError: _generationError,
    onDocument: (value) => setState(() {
      _documentId = value;
      _generationError = null;
    }),
    onCount: (value) => setState(() => _count = value),
    onOpen: _open,
    onRefresh: _load,
    onDeleteDocument: (doc) => _delete(doc, file: true),
    onDeleteQuiz: (quiz) => _delete(quiz, file: false),
  );
}
