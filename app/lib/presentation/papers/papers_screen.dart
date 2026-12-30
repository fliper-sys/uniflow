import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../unibot/unibot_repository.dart';
import '../unibot/unibot_screen.dart';
import 'papers_repository.dart';

class PapersScreen extends StatefulWidget {
  const PapersScreen({super.key, required this.repository, this.unibot});

  final PapersRepository repository;
  final UniBotRepository? unibot;

  @override
  State<PapersScreen> createState() => _PapersScreenState();
}

class _PapersScreenState extends State<PapersScreen> {
  late Future<List<PastPaper>> _papers = widget.repository.papers();
  String _query = '';

  Future<void> _view(String path) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final link = await widget.repository.fileLink(path);
      if (!await launchUrl(link)) throw StateError('Not opened');
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('We could not open this paper.')),
      );
    }
  }

  void _ask(UniBotRepository unibot, PastPaper paper) {
    final history = <ChatMessage>[];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(),
          body: UniBotScreen(
            repository: unibot,
            history: history,
            paperId: paper.id,
            paperTitle: '${paper.courseCode} ${paper.year}',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unibot = widget.unibot;
    return Scaffold(
      appBar: AppBar(title: const Text('Past questions')),
      body: FutureBuilder<List<PastPaper>>(
        future: _papers,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: FilledButton(
                onPressed: () => setState(() {
                  _papers = widget.repository.papers();
                }),
                child: const Text('Try again'),
              ),
            );
          }
          final all = snapshot.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final query = _query.toLowerCase();
          final shown = [
            for (final paper in all)
              if ('${paper.courseCode} ${paper.courseTitle} ${paper.year}'
                  .toLowerCase()
                  .contains(query))
                paper,
          ];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'Search course code, title or year',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              if (shown.isEmpty) const Text('No papers found.'),
              for (final paper in shown)
                Card(
                  child: ExpansionTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text('${paper.courseCode} · ${paper.year}'),
                    subtitle: Text(
                      [paper.courseTitle, ?paper.levelLabel].join(' · '),
                    ),
                    childrenPadding: const EdgeInsets.all(12),
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: paper.filePath == null
                                ? null
                                : () => _view(paper.filePath!),
                            child: const Text('View paper'),
                          ),
                          FilledButton(
                            onPressed: unibot == null || !paper.hasText
                                ? null
                                : () => _ask(unibot, paper),
                            child: const Text('Ask UniBot'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
