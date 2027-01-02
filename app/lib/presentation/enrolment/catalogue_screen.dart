import 'package:flutter/material.dart';

import 'catalogue_repository.dart';
import 'enrolment_repository.dart';
import '../../theme/art.dart';

/// Shows the catalogue button only to approved administrators.
class CatalogueEntry extends StatefulWidget {
  const CatalogueEntry({super.key, required this.repository});

  final CatalogueRepository repository;

  @override
  State<CatalogueEntry> createState() => _CatalogueEntryState();
}

class _CatalogueEntryState extends State<CatalogueEntry> {
  late final Future<List<Option>> _institutions = widget.repository
      .adminInstitutions();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Option>>(
      future: _institutions,
      builder: (context, snapshot) {
        final institutions = snapshot.data ?? const <Option>[];
        if (institutions.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final institution in institutions)
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CatalogueScreen(
                        repository: widget.repository,
                        institution: institution,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.library_books_outlined),
                  label: Text(
                    institutions.length == 1
                        ? 'Manage catalogue'
                        : 'Manage ${institution.name}',
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({
    super.key,
    required this.repository,
    required this.institution,
  });

  final CatalogueRepository repository;
  final Option institution;

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  AdminCatalogue? _catalogue;
  bool _busy = false;
  String? _error;

  String get _institutionId => widget.institution.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final catalogue = await widget.repository.load(_institutionId);
      if (mounted) setState(() => _catalogue = catalogue);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'We could not load the catalogue.');
      }
    }
  }

  Future<void> _save(Future<void> Function() change) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await change();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Not saved. Check for a duplicate name and try again.',
        );
      }
    }
    if (!mounted) return;
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _addDepartment() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _NameDialog(title: 'Add department'),
    );
    if (name == null || !mounted) return;
    await _save(
      () => widget.repository.addDepartment(_institutionId, name),
    );
  }

  Future<void> _addProgramme(AdminCatalogue catalogue) async {
    final draft = await showDialog<_ProgrammeDraft>(
      context: context,
      builder: (_) => _ProgrammeDialog(catalogue: catalogue),
    );
    if (draft == null || !mounted) return;
    await _save(
      () => widget.repository.addProgramme(
        institutionId: _institutionId,
        name: draft.name,
        categoryId: draft.categoryId,
        departmentId: draft.departmentId,
        durationYears: draft.durationYears,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = _catalogue;
    final titles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Manage catalogue')),
      body: catalogue == null
          ? Center(
              child: _error == null
                  ? const LogoLoader()
                  : Text(_error!),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(widget.institution.name, style: titles.titleLarge),
                if (_error != null) Text(_error!),
                const SizedBox(height: 16),
                Text('Departments', style: titles.titleMedium),
                for (final department in catalogue.departments)
                  ListTile(title: Text(department.name)),
                OutlinedButton(
                  onPressed: _busy ? null : _addDepartment,
                  child: const Text('Add department'),
                ),
                const SizedBox(height: 24),
                Text('Programmes', style: titles.titleMedium),
                for (final programme in catalogue.programmes)
                  Card(
                    child: ListTile(
                      title: Text(programme.name),
                      subtitle: Text(
                        programme.published ? 'Published' : 'Draft',
                      ),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => _LevelsDialog(
                          repository: widget.repository,
                          programme: programme,
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: _busy
                            ? null
                            : () => _save(
                                () => widget.repository.setPublished(
                                  programme.id,
                                  !programme.published,
                                ),
                              ),
                        child: Text(
                          programme.published ? 'Unpublish' : 'Publish',
                        ),
                      ),
                    ),
                  ),
                if (catalogue.programmes.isNotEmpty)
                  const Text('Tap a programme to manage its levels.'),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy || catalogue.categories.isEmpty
                      ? null
                      : () => _addProgramme(catalogue),
                  child: const Text('Add programme'),
                ),
              ],
            ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title});

  final String title;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _name,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            final name = _name.text.trim();
            if (name.isNotEmpty) Navigator.pop(context, name);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _ProgrammeDraft {
  const _ProgrammeDraft(
    this.name,
    this.categoryId,
    this.departmentId,
    this.durationYears,
  );

  final String name;
  final String categoryId;
  final String? departmentId;
  final int? durationYears;
}

class _ProgrammeDialog extends StatefulWidget {
  const _ProgrammeDialog({required this.catalogue});

  final AdminCatalogue catalogue;

  @override
  State<_ProgrammeDialog> createState() => _ProgrammeDialogState();
}

class _ProgrammeDialogState extends State<_ProgrammeDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _years = TextEditingController();
  String? _categoryId;
  String? _departmentId;

  @override
  void dispose() {
    _name.dispose();
    _years.dispose();
    super.dispose();
  }

  List<DropdownMenuItem<String>> _items(List<Option> options) {
    return [
      for (final option in options)
        DropdownMenuItem(value: option.id, child: Text(option.name)),
    ];
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      _ProgrammeDraft(
        _name.text.trim(),
        _categoryId!,
        _departmentId,
        int.tryParse(_years.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add programme'),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Enter a name' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: _items(widget.catalogue.categories),
              onChanged: (value) => _categoryId = value,
              validator: (value) => value == null ? 'Choose a category' : null,
            ),
            if (widget.catalogue.departments.isNotEmpty)
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Department (optional)',
                ),
                items: _items(widget.catalogue.departments),
                onChanged: (value) => _departmentId = value,
              ),
            TextFormField(
              controller: _years,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Duration in years (optional)',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                final years = int.tryParse(text);
                return years == null || years < 1 || years > 20
                    ? 'Enter a number from 1 to 20'
                    : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class _LevelsDialog extends StatefulWidget {
  const _LevelsDialog({required this.repository, required this.programme});

  final CatalogueRepository repository;
  final AdminProgramme programme;

  @override
  State<_LevelsDialog> createState() => _LevelsDialogState();
}

class _LevelsDialogState extends State<_LevelsDialog> {
  List<Option>? _levels;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run(null);
  }

  Future<void> _run(Future<void> Function()? change) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await change?.call();
      final levels = await widget.repository.levels(widget.programme.id);
      if (mounted) setState(() => _levels = levels);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'That did not work. Year levels need a duration, and level names must be unique.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    final label = await showDialog<String>(
      context: context,
      builder: (_) => const _NameDialog(title: 'Add level'),
    );
    if (label == null || !mounted) return;
    await _run(() => widget.repository.addLevel(widget.programme.id, label));
  }

  @override
  Widget build(BuildContext context) {
    final levels = _levels;
    return AlertDialog(
      title: Text(widget.programme.name),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (levels != null && levels.isEmpty) const Text('No levels yet.'),
          for (final level in levels ?? const <Option>[]) Text(level.name),
          if (_error != null) Text(_error!),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _busy ? null : _add,
            child: const Text('Add level'),
          ),
          if (levels != null && levels.isEmpty)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => widget.repository.generateYearLevels(
                        widget.programme.id,
                      ),
                    ),
              child: const Text('Generate year levels'),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
