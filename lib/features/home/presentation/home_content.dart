import 'package:flutter/material.dart';

import '../../../core/ui/study_style.dart';
import '../../../core/ui/quizmate_logo.dart';

class HomeContent extends StatelessWidget {
  const HomeContent({
    super.key,
    required this.email,
    required this.subjects,
    required this.loading,
    required this.saving,
    required this.error,
    required this.onRefresh,
    required this.onAdd,
    required this.onLogout,
    required this.onOpen,
    this.onAddFile,
    this.onDelete,
  });
  final String email;
  final List<dynamic> subjects;
  final bool loading, saving;
  final String? error;
  final Future<void> Function() onRefresh;
  final VoidCallback onAdd, onLogout;
  final VoidCallback? onAddFile;
  final void Function(Map<String, dynamic>) onOpen;
  final void Function(Map<String, dynamic>)? onDelete;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 78,
      titleSpacing: 24,
      title: const Row(
        children: [
          QuizMateLogo(size: 40),
          SizedBox(width: 10),
          Text(
            'QuizMate',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -.7,
            ),
          ),
        ],
      ),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Account',
          onSelected: (_) => onLogout(),
          itemBuilder: (_) => [
            PopupMenuItem(enabled: false, child: Text(email)),
            const PopupMenuItem(value: 'logout', child: Text('Sign out')),
          ],
          child: Padding(
            padding: const EdgeInsets.only(right: 24),
            child: CircleAvatar(
              radius: 19,
              backgroundColor: const Color(0xffeee9df),
              child: Text(
                email.isEmpty ? 'Q' : email[0].toUpperCase(),
                style: const TextStyle(
                  color: StudyStyle.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        child: FilledButton.icon(
          onPressed: saving || loading ? null : onAddFile,
          icon: const Icon(Icons.upload_file_outlined),
          label: const Text('Add file'),
        ),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            children: [
              const Eyebrow('A space for better learning'),
              const SizedBox(height: 13),
              Text(
                'A little focus.\nA lot of progress.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 13),
              const Text(
                'Turn what you read into what you know.',
                style: TextStyle(color: StudyStyle.muted, fontSize: 15),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: StudyStyle.mint,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const StatusPill(
                                'From your notes',
                                background: Colors.white,
                              ),
                              const SizedBox(height: 15),
                              Text(
                                'Your next aha\nstarts here.',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(fontSize: 26),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Bring your notes.\nMake knowledge stick.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: StudyStyle.muted,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const NoteArtwork(),
                      ],
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: saving ? null : onAdd,
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: Text(saving ? 'Working…' : 'Create a subject'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Your subjects',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (!loading)
                    StatusPill('${subjects.length}', background: Colors.white),
                  IconButton(
                    onPressed: saving ? null : onAdd,
                    tooltip: 'New subject',
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const Text(
                'A home for every topic you’re exploring.',
                style: TextStyle(color: StudyStyle.muted, fontSize: 12),
              ),
              const SizedBox(height: 18),
              if (loading)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (error != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Couldn’t load your library',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          error!,
                          style: const TextStyle(color: StudyStyle.muted),
                        ),
                        TextButton.icon(
                          onPressed: onRefresh,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (subjects.isEmpty)
                const Card(
                  child: StudyEmpty(
                    icon: Icons.library_books_outlined,
                    title: 'Room for your first subject',
                    message: 'Create a subject above, then add the notes you want to learn from.',
                  ),
                )
              else
                ...List.generate(subjects.length, (index) {
                  final subject = Map<String, dynamic>.from(
                    subjects[index] as Map,
                  );
                  const colors = [
                    Color(0xffe9efe5),
                    Color(0xfff4ebdf),
                    Color(0xffe9eaf4),
                    Color(0xffe5eff1),
                  ];
                  const icons = [
                    Icons.menu_book_rounded,
                    Icons.lightbulb_outline_rounded,
                    Icons.school_outlined,
                    Icons.science_outlined,
                  ];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: saving ? null : () => onOpen(subject),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              StudyIcon(
                                icons[index % 4],
                                background: colors[index % 4],
                                size: 52,
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      subject['name'] as String,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Notes & practice',
                                      style: TextStyle(
                                        color: StudyStyle.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (onDelete != null)
                                IconButton(
                                  tooltip: 'Delete subject ${subject['name']}',
                                  onPressed: saving
                                      ? null
                                      : () => onDelete!(subject),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 19,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 24),
              const Center(
                child: Text(
                  'Grounded in your notes. Built for understanding.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: StudyStyle.muted, fontSize: 10),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
