import 'package:flutter/material.dart';

import 'review_repository.dart';
import '../../theme/art.dart';

/// Shows the review button only to approved administrators.
class ReviewEntry extends StatefulWidget {
  const ReviewEntry({super.key, required this.repository});

  final ReviewRepository repository;

  @override
  State<ReviewEntry> createState() => _ReviewEntryState();
}

class _ReviewEntryState extends State<ReviewEntry> {
  late final Future<bool> _isAdmin = widget.repository.isAdmin();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isAdmin,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReviewScreen(repository: widget.repository),
              ),
            ),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Review requests'),
          ),
        );
      },
    );
  }
}

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.repository});

  final ReviewRepository repository;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<PendingRequest>? _requests;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final requests = await widget.repository.pending();
      if (mounted) setState(() => _requests = requests);
    } catch (_) {
      if (mounted) {
        setState(() {
          _requests = const [];
          _error = 'We could not load requests. Check your connection.';
        });
      }
    }
  }

  Future<void> _review(PendingRequest request, bool approve) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(approve ? 'Approve request?' : 'Reject request?'),
        content: Text('${request.studentName}: ${request.programmeName}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.review(request.id, approve: approve);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'The decision was not saved. Please try again.');
      }
    }
    if (!mounted) return;
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final requests = _requests;
    return Scaffold(
      appBar: AppBar(title: const Text('Review requests')),
      body: requests == null
          ? const LogoLoader()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) Text(_error!),
                if (requests.isEmpty && _error == null)
                  const Text('No requests are waiting.'),
                for (final request in requests)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request.studentName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            [
                              request.programmeName,
                              ?request.levelLabel,
                            ].join(' · '),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            children: [
                              FilledButton(
                                onPressed: _busy
                                    ? null
                                    : () => _review(request, true),
                                child: const Text('Approve'),
                              ),
                              OutlinedButton(
                                onPressed: _busy
                                    ? null
                                    : () => _review(request, false),
                                child: const Text('Reject'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
