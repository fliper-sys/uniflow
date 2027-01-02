import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import '../../theme/status_sheet.dart';
import '../campus/campus_repository.dart';
import '../campus/form_kit.dart';
import 'career_screen.dart' show shortDate;

final _phone = RegExp(r'^[0-9]{10,15}$');
String _digits(String input) => input.replaceAll(RegExp(r'[^0-9]'), '');

/// One job, with the button to apply.
class JobScreen extends StatelessWidget {
  const JobScreen({
    super.key,
    required this.repository,
    required this.job,
    this.application,
    this.email,
    this.now,
  });

  final CampusRepository repository;
  final Job job;

  /// The user's application, if they sent one.
  final JobApplication? application;
  final String? email;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mine = job.posterId == repository.userId;
    final sent = application;
    Widget part(String title, String body) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Text(context.tr(title), style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(body, style: theme.textTheme.bodyLarge),
      ],
    );
    return Scaffold(
      appBar: AppBar(),
      body: PageColumn(
        children: [
          Text(job.title, style: theme.textTheme.headlineMedium),
          Text('${job.organisation} · ${job.location}'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text(context.tr(job.kind))),
              if (job.pay case final pay?) Chip(label: Text(pay)),
              Chip(
                label: Text(
                  '${context.tr('Closes')} ${shortDate(job.deadline)}',
                ),
              ),
            ],
          ),
          part('About the job', job.description),
          if (job.requirements case final needs?) part('Requirements', needs),
          const SizedBox(height: 18),
          Text(
            context.tr(
              'Never pay anyone to get a job. Meet in a safe, public place.',
            ),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          if (sent != null)
            Row(
              children: [
                Text('${context.tr('Your application')}: '),
                StatusPill(sent.status),
              ],
            )
          else if (!mine && job.isOpen(now ?? DateTime.now()))
            FilledButton.icon(
              onPressed: () async {
                final done = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => ApplyScreen(
                      repository: repository,
                      job: job,
                      email: email,
                    ),
                  ),
                );
                if (done == true && context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.send_rounded, size: 18),
              label: Text(context.tr('Apply now')),
            ),
        ],
      ),
    );
  }
}

/// The application form.
class ApplyScreen extends StatefulWidget {
  const ApplyScreen({
    super.key,
    required this.repository,
    required this.job,
    this.email,
  });

  final CampusRepository repository;
  final Job job;
  final String? email;

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phoneNumber = TextEditingController();
  late final _email = TextEditingController(text: widget.email);
  final _course = TextEditingController();
  final _level = TextEditingController();
  final _about = TextEditingController();
  final _experience = TextEditingController();
  final _link = TextEditingController();
  bool _truthful = false;

  @override
  void dispose() {
    for (final c in [
      _name, _phoneNumber, _email, _course, _level, _about, //
      _experience, _link,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    String? optional(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final application = JobApplication(
      fullName: _name.text.trim(),
      phone: _digits(_phoneNumber.text),
      email: _email.text.trim(),
      course: _course.text.trim(),
      level: _level.text.trim(),
      about: _about.text.trim(),
      experience: optional(_experience),
      link: optional(_link),
    );
    final outcome = await runWithStatus(
      context,
      working: 'Sending your application',
      busy: 'Sending…',
      successTitle: 'Application sent',
      successMessage: 'You can follow it under Applied.',
      task: () => widget.repository.apply(widget.job.id, application),
    );
    if (outcome != StatusOutcome.failed && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Application'))),
    body: Form(
      key: _form,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${widget.job.title} · ${widget.job.organisation}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                FormSection(
                  step: 1,
                  title: 'About you',
                  children: [
                    AppField(_name, 'Full name', min: 3),
                    AppField(
                      _phoneNumber,
                      'Phone number',
                      keyboard: TextInputType.phone,
                      check: (v) => _phone.hasMatch(_digits(v))
                          ? null
                          : 'Enter a valid number',
                    ),
                    AppField(
                      _email,
                      'Email',
                      max: 120,
                      keyboard: TextInputType.emailAddress,
                      check: (v) => v.contains('@') && v.length >= 5
                          ? null
                          : 'Enter a valid email',
                    ),
                  ],
                ),
                FormSection(
                  step: 2,
                  title: 'Your studies',
                  children: [
                    AppField(_course, 'Department or programme', min: 2),
                    AppField(_level, 'Level (for example ND1)', max: 20),
                  ],
                ),
                FormSection(
                  step: 3,
                  title: 'Your application',
                  children: [
                    AppField(
                      _about,
                      'Why should they choose you?',
                      min: 20,
                      max: 1000,
                      lines: 4,
                    ),
                    AppField(
                      _experience,
                      'Skills and experience (optional)',
                      min: 0,
                      max: 1000,
                      lines: 3,
                    ),
                    AppField(
                      _link,
                      'Link to your CV or work (optional)',
                      min: 0,
                      max: 200,
                      keyboard: TextInputType.url,
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _truthful,
                  onChanged: (v) => setState(() => _truthful = v ?? false),
                  title: Text(
                    context.tr(
                      'These details are true, and the person who posted the job may see them.',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _truthful ? _send : null,
                  child: Text(context.tr('Send application')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Posting a job. It appears once an admin approves it.
class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key, required this.repository});

  final CampusRepository repository;

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _organisation = TextEditingController();
  final _location = TextEditingController();
  final _pay = TextEditingController();
  final _description = TextEditingController();
  final _requirements = TextEditingController();
  List<(String, String)> _institutions = const [];
  String? _institution;
  String _kind = jobKinds.first;
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.repository.institutions();
      if (!mounted) return;
      setState(() {
        _institutions = list;
        _institution ??= list.firstOrNull?.$1;
      });
    } catch (_) {
      // Sending explains that an institution is needed.
    }
  }

  @override
  void dispose() {
    for (final c in [
      _title, _organisation, _location, _pay, _description, _requirements,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final day = await showDatePicker(
      context: context,
      initialDate: _deadline ?? today.add(const Duration(days: 14)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
    );
    if (day != null && mounted) setState(() => _deadline = day);
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final institution = _institution;
    final deadline = _deadline;
    if (institution == null || deadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Choose a closing date.'))),
      );
      return;
    }
    String? optional(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final job = Job(
      institutionId: institution,
      title: _title.text.trim(),
      organisation: _organisation.text.trim(),
      kind: _kind,
      location: _location.text.trim(),
      pay: optional(_pay),
      description: _description.text.trim(),
      requirements: optional(_requirements),
      deadline: deadline,
    );
    final outcome = await runWithStatus(
      context,
      working: 'Posting your job',
      busy: 'Sending…',
      successTitle: 'Job sent for approval',
      successMessage: 'Students see it once an admin approves it.',
      task: () => widget.repository.postJob(job),
    );
    if (outcome != StatusOutcome.failed && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Post a job'))),
    body: Form(
      key: _form,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: Art('creator', height: 110)),
                const SizedBox(height: 12),
                FormSection(
                  step: 1,
                  title: 'The job',
                  children: [
                    AppField(_title, 'Job title', min: 3),
                    AppField(_organisation, 'Your name or business', min: 2),
                    DropdownButtonFormField<String>(
                      initialValue: _kind,
                      decoration: InputDecoration(
                        labelText: context.tr('Type'),
                      ),
                      items: [
                        for (final kind in jobKinds)
                          DropdownMenuItem(
                            value: kind,
                            child: Text(context.tr(kind)),
                          ),
                      ],
                      onChanged: (v) => _kind = v ?? _kind,
                    ),
                    AppField(_location, 'Location', min: 2),
                    AppField(_pay, 'Pay (optional)', min: 0, max: 60),
                  ],
                ),
                FormSection(
                  step: 2,
                  title: 'Details',
                  children: [
                    AppField(
                      _description,
                      'What will they do?',
                      min: 20,
                      max: 2000,
                      lines: 4,
                    ),
                    AppField(
                      _requirements,
                      'Requirements (optional)',
                      min: 0,
                      max: 1000,
                      lines: 3,
                    ),
                    if (_institutions.length > 1)
                      DropdownButtonFormField<String>(
                        initialValue: _institution,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.tr('Institution'),
                        ),
                        items: [
                          for (final (id, name) in _institutions)
                            DropdownMenuItem(value: id, child: Text(name)),
                        ],
                        onChanged: (v) => _institution = v,
                      ),
                    OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Text(
                        _deadline == null
                            ? context.tr('Choose closing date')
                            : '${context.tr('Closes')} ${shortDate(_deadline!)}',
                      ),
                    ),
                  ],
                ),
                FilledButton(
                  onPressed: _send,
                  child: Text(context.tr('Send for approval')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Who applied to one of the user's jobs.
class ApplicantsScreen extends StatefulWidget {
  const ApplicantsScreen({
    super.key,
    required this.repository,
    required this.job,
  });

  final CampusRepository repository;
  final Job job;

  @override
  State<ApplicantsScreen> createState() => _ApplicantsScreenState();
}

class _ApplicantsScreenState extends State<ApplicantsScreen> {
  List<JobApplication>? _applications;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.repository.applicants(widget.job.id);
      if (mounted) {
        setState(() {
          _applications = list;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _answer(JobApplication application, String answer) async {
    await runWithStatus(
      context,
      working: 'Saving',
      busy: 'Saving…',
      task: () =>
          widget.repository.answerApplication(application.id, answer),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final applications = _applications;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.job.title)),
      body: applications == null
          ? _failed
                ? ErrorState(onRetry: _load)
                : const LogoLoader()
          : PageColumn(
              children: [
                if (applications.isEmpty)
                  EmptyState(context.tr('No applications yet.')),
                for (final a in applications)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ExpansionTile(
                      title: Text(a.fullName),
                      subtitle: Text('${a.course} · ${a.level}'),
                      trailing: StatusPill(a.status),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.about, style: theme.textTheme.bodyLarge),
                        if (a.experience case final experience?) ...[
                          const SizedBox(height: 10),
                          Text(experience),
                        ],
                        const SizedBox(height: 10),
                        SelectableText(
                          [a.phone, a.email, ?a.link].join('\n'),
                        ),
                        const SizedBox(height: 8),
                        ContactButtons(phone: a.phone),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final (answer, label) in const [
                              ('shortlisted', 'Shortlist'),
                              ('accepted', 'Accept'),
                              ('declined', 'Decline'),
                            ])
                              if (a.status != answer)
                                FilledButton.tonal(
                                  onPressed: () => _answer(a, answer),
                                  child: Text(context.tr(label)),
                                ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
