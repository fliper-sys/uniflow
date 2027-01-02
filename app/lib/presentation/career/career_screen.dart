import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import '../../theme/cover.dart';
import '../../theme/status_sheet.dart';
import '../campus/campus_repository.dart';
import '../campus/form_kit.dart';
import 'job_forms.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String shortDate(DateTime day) => '${day.day} ${_months[day.month - 1]}';

const _kindColors = {
  'Part-time': Color(0xFF4C7DDB),
  'Internship': Color(0xFF8C62D9),
  'Full-time': Color(0xFF2E9E62),
  'Gig': Color(0xFFE9803B),
  'Volunteer': Color(0xFFD9597A),
};

/// UniCareer: open jobs, what the student applied for and what they posted.
class CareerScreen extends StatefulWidget {
  const CareerScreen({
    super.key,
    required this.repository,
    this.email,
    this.now,
    this.onSeen,
  });

  /// Called once the student is looking, to clear the badge.
  final Future<void> Function()? onSeen;

  final CampusRepository repository;
  final String? email;

  /// Fixed in tests.
  final DateTime? now;

  @override
  State<CareerScreen> createState() => _CareerScreenState();
}

class _CareerScreenState extends State<CareerScreen> {
  List<Job>? _jobs;
  List<JobApplication> _mine = const [];
  bool _admin = false;
  bool _failed = false;
  int _tab = 0;
  String? _kind;
  String _query = '';

  DateTime get _now => widget.now ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    widget.onSeen?.call();
    _load();
  }

  Future<void> _load() async {
    try {
      final jobs = await widget.repository.jobs();
      final mine = await widget.repository.myApplications();
      var admin = false;
      try {
        admin = await widget.repository.isAdmin();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _jobs = jobs;
        _mine = mine;
        _admin = admin;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await _load();
  }

  Future<void> _act(Future<void> Function() task) async {
    await runWithStatus(
      context,
      working: 'Saving',
      busy: 'Saving…',
      task: task,
    );
    if (mounted) await _load();
  }

  void _open(Job job) => _push(
    JobScreen(
      repository: widget.repository,
      job: job,
      application: _mine.where((a) => a.jobId == job.id).firstOrNull,
      email: widget.email,
      now: _now,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final jobs = _jobs;
    return Scaffold(
      appBar: AppBar(title: const Text('UniCareer')),
      floatingActionButton: jobs == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () =>
                  _push(PostJobScreen(repository: widget.repository)),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('Post a job')),
            ),
      body: jobs == null
          ? _failed
                ? ErrorState(onRetry: _load)
                : const LogoLoader()
          : RefreshIndicator(
              onRefresh: _load,
              child: PageColumn(children: _content(context, jobs)),
            ),
    );
  }

  List<Widget> _content(BuildContext context, List<Job> jobs) {
    final me = widget.repository.userId;
    final review = [
      for (final job in jobs)
        if (job.status == 'pending' && job.posterId != me) job,
    ];
    final tabs = [
      'Jobs',
      'Applied',
      'My posts',
      if (_admin) 'Review',
    ];
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BrandCover(
          height: 150,
          fadeTo: Colors.black87,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('Find your next opportunity'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: displayFont,
                    fontWeight: FontWeight.w600,
                    fontSize: 24,
                  ),
                ),
                Text(
                  context.tr('Jobs, internships and gigs for students.'),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        children: [
          for (final (index, label) in tabs.indexed)
            ChoiceChip(
              showCheckmark: false,
              label: Text(
                index == 3 && review.isNotEmpty
                    ? '${context.tr(label)} (${review.length})'
                    : context.tr(label),
              ),
              selected: _tab == index,
              onSelected: (_) => setState(() => _tab = index),
            ),
        ],
      ),
      const SizedBox(height: 12),
      ...switch (_tab) {
        0 => _browse(context, jobs),
        1 => _applied(context, jobs),
        2 => _posts(context, jobs),
        _ => _review(context, review),
      },
      // Room for the button.
      const SizedBox(height: 70),
    ];
  }

  List<Widget> _browse(BuildContext context, List<Job> jobs) {
    final query = _query.trim().toLowerCase();
    final open = [
      for (final job in jobs)
        if (job.isOpen(_now) &&
            (_kind == null || job.kind == _kind) &&
            '${job.title} ${job.organisation} ${job.location}'
                .toLowerCase()
                .contains(query))
          job,
    ];
    return [
      TextField(
        onChanged: (value) => setState(() => _query = value),
        decoration: InputDecoration(
          hintText: context.tr('Search jobs'),
          prefixIcon: const Icon(Icons.search_rounded),
        ),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final kind in jobKinds)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(context.tr(kind)),
                  selected: _kind == kind,
                  onSelected: (on) => setState(() => _kind = on ? kind : null),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      if (open.isEmpty)
        EmptyState(context.tr('No open jobs right now. Check back soon.')),
      for (final job in open) _JobCard(job: job, onTap: () => _open(job)),
    ];
  }

  List<Widget> _applied(BuildContext context, List<Job> jobs) => [
    if (_mine.isEmpty)
      EmptyState(context.tr('Jobs you apply for appear here.')),
    for (final application in _mine)
      Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          title: Text(application.jobTitle ?? context.tr('Job')),
          subtitle: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: StatusPill(application.status),
            ),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () {
            final job = jobs.where((j) => j.id == application.jobId);
            if (job.isNotEmpty) _open(job.first);
          },
        ),
      ),
  ];

  List<Widget> _posts(BuildContext context, List<Job> jobs) {
    final mine = [
      for (final job in jobs)
        if (job.posterId == widget.repository.userId) job,
    ];
    return [
      if (mine.isEmpty) EmptyState(context.tr('Jobs you post appear here.')),
      for (final job in mine)
        _JobCard(
          job: job,
          showStatus: true,
          onTap: () => _open(job),
          actions: [
            FilledButton.tonalIcon(
              onPressed: () => _push(
                ApplicantsScreen(repository: widget.repository, job: job),
              ),
              icon: const Icon(Icons.people_alt_rounded, size: 18),
              label: Text(context.tr('Applicants')),
            ),
            if (job.status == 'approved')
              TextButton(
                onPressed: () =>
                    _act(() => widget.repository.closeJob(job.id)),
                child: Text(context.tr('Close job')),
              ),
          ],
        ),
    ];
  }

  List<Widget> _review(BuildContext context, List<Job> pending) => [
    if (pending.isEmpty) const Text('No jobs are waiting for approval.'),
    for (final job in pending)
      _JobCard(
        job: job,
        onTap: () => _open(job),
        actions: [
          OutlinedButton(
            onPressed: () => _act(
              () => widget.repository.reviewJob(job.id, approve: false),
            ),
            child: const Text('Reject'),
          ),
          FilledButton(
            onPressed: () => _act(
              () => widget.repository.reviewJob(job.id, approve: true),
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
  ];
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.onTap,
    this.showStatus = false,
    this.actions = const [],
  });

  final Job job;
  final VoidCallback onTap;
  final bool showStatus;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _kindColors[job.kind] ?? theme.colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      job.organisation.characters.first.toUpperCase(),
                      style: TextStyle(
                        color: color,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(job.title, style: theme.textTheme.titleMedium),
                        Text(
                          '${job.organisation} · ${job.location}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    context.tr(job.kind),
                    style: TextStyle(color: color, fontWeight: FontWeight.w800),
                  ),
                  if (job.pay case final pay?) Text(pay),
                  Text(
                    '${context.tr('Closes')} ${shortDate(job.deadline)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (showStatus) StatusPill(job.status),
                ],
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
