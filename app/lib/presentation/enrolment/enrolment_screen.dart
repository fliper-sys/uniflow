import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import 'enrolment_repository.dart';
import '../../theme/art.dart';
import '../../theme/anim.dart';
import '../../theme/status_sheet.dart';

class EnrolmentScreen extends StatefulWidget {
  const EnrolmentScreen({super.key, required this.repository});

  final EnrolmentRepository repository;

  @override
  State<EnrolmentScreen> createState() => _EnrolmentScreenState();
}

class _EnrolmentScreenState extends State<EnrolmentScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;

  Enrolment? _enrolment;
  List<Option> _institutions = const [];
  Catalogue? _catalogue;
  List<Option> _levels = const [];

  String? _institutionId;
  String? _departmentId;
  String? _programmeId;
  String? _levelId;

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
      final enrolment = await widget.repository.currentEnrolment();
      final institutions = await widget.repository.institutions();
      if (!mounted) return;
      setState(() {
        _enrolment = enrolment;
        _institutions = institutions;
        _loading = false;
      });
      if (institutions.length == 1) {
        await _selectInstitution(institutions.first.id);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'We could not load your details. Check your connection.';
        });
      }
    }
  }

  Future<void> _selectInstitution(String? id) async {
    setState(() {
      _institutionId = id;
      _catalogue = null;
      _departmentId = null;
      _programmeId = null;
      _levelId = null;
      _levels = const [];
      _error = null;
    });
    if (id == null) return;
    try {
      final catalogue = await widget.repository.catalogue(id);
      // Ignore a slow reply for a choice the student has since changed.
      if (mounted && _institutionId == id) {
        setState(() => _catalogue = catalogue);
      }
    } catch (_) {
      if (mounted && _institutionId == id) {
        setState(() {
          _institutionId = null;
          _error = 'We could not load programmes. Choose the institution again.';
        });
      }
    }
  }

  Future<void> _selectProgramme(String? id) async {
    setState(() {
      _programmeId = id;
      _levelId = null;
      _levels = const [];
      _error = null;
    });
    if (id == null) return;
    try {
      final levels = await widget.repository.levels(id);
      if (mounted && _programmeId == id) setState(() => _levels = levels);
    } catch (_) {
      if (mounted && _programmeId == id) {
        setState(() {
          _programmeId = null;
          _error = 'We could not load levels. Choose the programme again.';
        });
      }
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    await runWithStatus(
      context,
      working: 'Sending your request',
      busy: 'Sending…',
      task: () async {
        await widget.repository.submit(
          institutionId: _institutionId!,
          programmeId: _programmeId!,
          levelId: _levelId,
        );
        if (mounted) await _load();
      },
      successTitle: 'Request sent',
      successMessage: 'An administrator will review your programme.',
      failure:
          'We could not submit your programme. You may already have a request open.',
    );
    if (!mounted) return;
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Your programme'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: _loading
              ? const LogoLoader()
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(24),
                  children: _content(context),
                ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final enrolment = _enrolment;
    final catalogue = _catalogue;
    final programmes = [
      for (final programme in catalogue?.programmes ?? const <Programme>[])
        if (_departmentId == null || programme.departmentId == _departmentId)
          programme,
    ];
    final levelMissing = _levels.isNotEmpty && _levelId == null;

    return [
      if (enrolment != null) ...[
        const Center(child: Motion(Anim.profiles, height: 180, times: 2)),
        Text(
          enrolment.programmeName,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(switch (enrolment.status) {
          'approved' => context.tr('Your enrolment is approved.'),
          'rejected' => context.tr('Your request was not approved. You can send a new one.'),
          'suspended' => context.tr('Your enrolment is suspended.'),
          _ => context.tr('Your request is waiting for review.'),
        }),
        const SizedBox(height: 20),
      ],
      if (enrolment == null || enrolment.status == 'rejected') ...[
        _picker(
          label: context.tr('Institution'),
          value: _institutionId,
          options: _institutions,
          onChanged: _selectInstitution,
        ),
        if (catalogue != null && catalogue.programmes.isEmpty)
          EmptyState(
            context.tr('No programmes have been published for this institution yet.'),
            animation: Anim.profiles,
          ),
        if (catalogue != null && catalogue.programmes.isNotEmpty) ...[
          if (catalogue.departments.isNotEmpty)
            _picker(
              label: context.tr('Department (optional filter)'),
              value: _departmentId,
              options: catalogue.departments,
              onChanged: (id) {
                _departmentId = id;
                _selectProgramme(null);
              },
            ),
          _picker(
            key: ValueKey('programme-$_departmentId'),
            label: context.tr('Programme'),
            value: _programmeId,
            options: programmes,
            onChanged: _selectProgramme,
          ),
          if (_levels.isNotEmpty)
            _picker(
              key: ValueKey('level-$_programmeId'),
              label: context.tr('Level'),
              value: _levelId,
              options: _levels,
              onChanged: (id) => setState(() => _levelId = id),
            ),
          FilledButton(
            onPressed: _busy || _programmeId == null || levelMissing
                ? null
                : _submit,
            child: Text(context.tr('Submit for review')),
          ),
        ],
      ],
      if (_error != null) ...[
        const SizedBox(height: 14),
        Text(context.tr(_error!), style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        if (_institutions.isEmpty)
          TextButton(onPressed: _load, child: Text(context.tr('Try again'))),
      ],
    ];
  }

  Widget _picker({
    Key? key,
    required String label,
    required String? value,
    required List<Option> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        key: key ?? ValueKey(label),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: [
          for (final option in options)
            DropdownMenuItem(
              value: option.id,
              child: Text(option.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _busy ? null : onChanged,
      ),
    );
  }
}
