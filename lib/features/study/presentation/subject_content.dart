import 'package:flutter/material.dart';

import '../../../core/ui/study_style.dart';

class SubjectContent extends StatelessWidget {
  const SubjectContent({
    super.key,
    required this.name,
    required this.documents,
    required this.quizzes,
    required this.loading,
    required this.busy,
    required this.error,
    required this.tab,
    required this.focus,
    required this.onTab,
    required this.onUpload,
    required this.onGenerate,
    required this.onOpen,
    required this.onRefresh,
    this.documentId,
    this.count = 5,
    this.generationError,
    this.onDocument,
    this.onCount,
    this.scope = 'file',
    this.documentIds = const {},
    this.onScope,
    this.onToggleDocument,
    this.onDeleteDocument,
    this.onDeleteQuiz,
  });
  final String name;
  final String scope;
  final Set<String> documentIds;
  final ValueChanged<String>? onScope, onToggleDocument;
  bool get hasSources =>
      ready &&
      (scope == 'subject' ||
          (scope == 'file' &&
              documents.any(
                (d) => d['status'] == 'ready' && d['id'] == documentId,
              )) ||
          (scope == 'selected' &&
              documentIds.isNotEmpty &&
              documentIds.length <= 10 &&
              documentIds.every(
                (id) => documents.any(
                  (d) => d['status'] == 'ready' && d['id'] == id,
                ),
              )));
  final String? documentId, generationError;
  final int count;
  final ValueChanged<String?>? onDocument;
  final ValueChanged<int>? onCount;
  final List<dynamic> documents, quizzes;
  final bool loading;
  final String? busy, error;
  final int tab;
  final TextEditingController focus;
  final ValueChanged<int> onTab;
  final VoidCallback onUpload, onGenerate;
  final ValueChanged<String> onOpen;
  final Future<void> Function() onRefresh;
  final ValueChanged<Map<String, dynamic>>? onDeleteDocument, onDeleteQuiz;
  bool get ready => documents.any((d) => d['status'] == 'ready');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Files & quizzes'),
      actions: [
        IconButton(
          onPressed: busy == null ? onRefresh : null,
          tooltip: 'Refresh notes and quizzes',
          icon: const Icon(Icons.refresh_rounded),
        ),
        const SizedBox(width: 8),
      ],
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: StudyStyle.line)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: busy == null ? onUpload : null,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(busy == null ? 'Add file' : 'Working on it...'),
            ),
            if (tab == 1 && ready) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy == null && !loading && hasSources
                    ? onGenerate
                    : null,
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Create practice quiz'),
              ),
            ],
          ],
        ),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: RefreshIndicator(
          onRefresh: () async {
            if (busy == null) await onRefresh();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: StudyIcon(Icons.menu_book_rounded, size: 52),
              ),
              const SizedBox(height: 18),
              const Eyebrow('Your subject'),
              const SizedBox(height: 9),
              Text(name, style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 10),
              const Text(
                'One place for your notes and your next breakthrough.',
                style: TextStyle(color: StudyStyle.muted, fontSize: 14),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xffecefe7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < 2; i++)
                      Expanded(
                        child: Semantics(
                          selected: tab == i,
                          button: true,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: busy == null ? () => onTab(i) : null,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: tab == i
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${i == 0 ? 'Notes' : 'Quizzes'}  ${i == 0 ? documents.length : quizzes.length}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: tab == i
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: tab == i
                                      ? StudyStyle.ink
                                      : StudyStyle.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (busy != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          busy!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const LinearProgressIndicator(
                          minHeight: 3,
                          borderRadius: BorderRadius.all(Radius.circular(3)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              if (error != null) ...[
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                TextButton(
                  onPressed: busy == null ? onRefresh : null,
                  child: const Text('Try again'),
                ),
              ],
              if (loading)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (tab == 0) ...[
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: busy == null ? onUpload : null,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const StudyIcon(
                            Icons.cloud_upload_outlined,
                            size: 52,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Add a file to this subject',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Choose a PDF, Word (.docx) or text file to build your\npersonal study library.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: StudyStyle.muted,
                              fontSize: 12,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 15),
                          const StatusPill('PDF, DOCX or TXT · up to 5 MiB'),
                          const SizedBox(height: 12),
                          const Text(
                            'Choose PDF, DOCX or TXT',
                            style: TextStyle(
                              color: StudyStyle.green,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Your material',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Text(
                      '${documents.length} files',
                      style: const TextStyle(
                        color: StudyStyle.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (documents.isEmpty)
                  const StudyEmpty(
                    icon: Icons.description_outlined,
                    title: 'Your notes belong here',
                    message: 'Tap Add file below. Once a file is ready,\nhead to Quizzes to start practising.',
                  )
                else
                  ...documents.map(
                    (doc) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _document(context, doc),
                    ),
                  ),
              ] else ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            StudyIcon(Icons.auto_awesome_outlined, size: 38),
                            SizedBox(width: 12),
                            Eyebrow('A moment of practice'),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'What would you like\nto understand better?',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontSize: 25),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Choose your quiz scope and a topic from your notes.',
                          style: TextStyle(
                            color: StudyStyle.muted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),
                        DropdownButtonFormField<String>(
                          key: const ValueKey('quiz-scope'),
                          initialValue: scope,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Quiz scope',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'file',
                              child: Text('One file'),
                            ),
                            DropdownMenuItem(
                              value: 'selected',
                              child: Text('Selected files'),
                            ),
                            DropdownMenuItem(
                              value: 'subject',
                              child: Text('Whole subject'),
                            ),
                          ],
                          onChanged: busy == null && onScope != null
                              ? (value) => onScope!(value!)
                              : null,
                        ),
                        const SizedBox(height: 16),
                        if (scope == 'file')
                          DropdownButtonFormField<String>(
                            key: const ValueKey('source-file'),
                            initialValue: documentId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Source file',
                            ),
                            hint: const Text('Choose a processed file'),
                            items: documents
                                .where((d) => d['status'] == 'ready')
                                .map(
                                  (d) => DropdownMenuItem<String>(
                                    value: d['id'] as String,
                                    child: Text(
                                      d['filename'] as String,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: busy == null ? onDocument : null,
                          ),
                        if (scope == 'selected') ...[
                          Text(
                            '${documentIds.length} selected · choose up to 10 files',
                            style: const TextStyle(
                              color: StudyStyle.muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 240),
                            child: documents.any((d) => d['status'] == 'ready')
                                ? ListView(
                                    shrinkWrap: true,
                                    children: documents
                                        .where((d) => d['status'] == 'ready')
                                        .map((d) {
                                          final id = d['id'] as String;
                                          final checked = documentIds.contains(
                                            id,
                                          );
                                          return CheckboxListTile(
                                            key: ValueKey('select-$id'),
                                            contentPadding: EdgeInsets.zero,
                                            controlAffinity:
                                                ListTileControlAffinity.leading,
                                            value: checked,
                                            title: Text(
                                              d['filename'] as String,
                                              style: const TextStyle(
                                                fontSize: 13,
                                              ),
                                            ),
                                            onChanged:
                                                busy == null &&
                                                    onToggleDocument != null &&
                                                    (checked ||
                                                        documentIds.length < 10)
                                                ? (_) => onToggleDocument!(id)
                                                : null,
                                          );
                                        })
                                        .toList(),
                                  )
                                : const Text(
                                    'No ready files. Add a file first.',
                                  ),
                          ),
                        ],
                        if (scope == 'subject')
                          const Text(
                            'Searches all ready files in this subject. Only passages matching your topic are used.',
                            style: TextStyle(
                              color: StudyStyle.muted,
                              fontSize: 12,
                            ),
                          ),
                        if (scope == 'selected') ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Only matching passages from these files are used. A quiz may not include every selected lecture.',
                            style: TextStyle(
                              color: StudyStyle.muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          initialValue: count,
                          decoration: const InputDecoration(
                            labelText: 'Question count',
                          ),
                          items: [3, 5, 10]
                              .map(
                                (n) => DropdownMenuItem(
                                  value: n,
                                  child: Text('$n questions'),
                                ),
                              )
                              .toList(),
                          onChanged: busy == null && onCount != null
                              ? (value) => onCount!(value!)
                              : null,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'If the notes support fewer questions, you will receive a shorter quiz.',
                          style: TextStyle(
                            color: StudyStyle.muted,
                            fontSize: 11,
                          ),
                        ),
                        if (generationError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            generationError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        TextField(
                          controller: focus,
                          maxLength: 300,
                          minLines: 2,
                          maxLines: 4,
                          enabled: busy == null && ready,
                          decoration: const InputDecoration(
                            labelText: 'Topic or learning goal',
                            hintText: 'e.g. Stages of cell division',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              ready
                                  ? Icons.verified_outlined
                                  : Icons.info_outline_rounded,
                              color: StudyStyle.green,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                ready
                                    ? 'Includes explanations and references to your notes.'
                                    : 'Add a document first. Your quiz becomes available when it’s ready.',
                                style: const TextStyle(
                                  color: StudyStyle.muted,
                                  fontSize: 11,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Saved practice',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                if (quizzes.isEmpty)
                  const StudyEmpty(
                    icon: Icons.quiz_outlined,
                    title: 'Your next insight is a quiz away',
                    message: 'Choose a topic above and create your first\npractice session.',
                  )
                else
                  ...quizzes.map(
                    (quiz) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 9,
                          ),
                          leading: const StudyIcon(
                            Icons.quiz_outlined,
                            background: Color(0xfff4ebdf),
                          ),
                          title: Text(
                            quiz['title'] as String,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Ready when you are',
                            style: TextStyle(
                              fontSize: 11,
                              color: StudyStyle.muted,
                            ),
                          ),
                          trailing: onDeleteQuiz == null
                              ? const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                )
                              : IconButton(
                                  tooltip: 'Delete quiz ${quiz['title']}',
                                  onPressed: busy == null && !loading
                                      ? () => onDeleteQuiz!(
                                          Map<String, dynamic>.from(
                                            quiz as Map,
                                          ),
                                        )
                                      : null,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                ),
                          onTap: busy == null
                              ? () => onOpen(quiz['id'] as String)
                              : null,
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _document(BuildContext context, dynamic doc) {
    final ready = doc['status'] == 'ready';
    final failed = doc['status'] == 'failed';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StudyIcon(
              doc['filename'].toString().toLowerCase().endsWith('.pdf')
                  ? Icons.picture_as_pdf_outlined
                  : Icons.description_outlined,
              background: const Color(0xfff3eee6),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doc['filename'] as String,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 7),
                  StatusPill(
                    ready
                        ? 'Ready to practise'
                        : failed
                        ? 'Needs attention'
                        : 'Processing',
                    color: failed ? const Color(0xffa35e20) : StudyStyle.green,
                    background: failed
                        ? const Color(0xfffaf0e3)
                        : StudyStyle.mint,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    ready
                        ? 'Available for quiz generation'
                        : doc['error'] as String? ??
                              'Refresh to check progress.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudyStyle.muted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            if (onDeleteDocument != null)
              IconButton(
                tooltip: 'Delete file ${doc['filename']}',
                onPressed: busy == null && !loading
                    ? () => onDeleteDocument!(
                        Map<String, dynamic>.from(doc as Map),
                      )
                    : null,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
          ],
        ),
      ),
    );
  }
}
