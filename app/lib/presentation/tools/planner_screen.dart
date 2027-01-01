import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/language.dart';
import '../../theme/anim.dart';
import '../../theme/art.dart';
import '../../theme/widgets.dart';

class StudyTask {
  StudyTask(this.title, {this.due, this.done = false});

  factory StudyTask.fromJson(Map<String, dynamic> json) => StudyTask(
    json['title'] as String,
    due: DateTime.tryParse(json['due'] as String? ?? ''),
    done: json['done'] as bool? ?? false,
  );

  final String title;
  final DateTime? due;
  bool done;

  Map<String, dynamic> toJson() => {
    'title': title,
    'due': due?.toIso8601String(),
    'done': done,
  };
}

/// A to-do list for study, kept on this phone only.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  static const storageKey = 'study_tasks';

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  List<StudyTask>? _tasks;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var tasks = <StudyTask>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(PlannerScreen.storageKey);
      if (saved != null) {
        tasks = [
          for (final item in jsonDecode(saved) as List<dynamic>)
            StudyTask.fromJson(item as Map<String, dynamic>),
        ];
      }
    } catch (error) {
      debugPrint('Could not read tasks: $error');
    }
    if (mounted) setState(() => _tasks = tasks);
  }

  Future<void> _change(VoidCallback change) async {
    setState(change);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      PlannerScreen.storageKey,
      jsonEncode([for (final task in _tasks!) task.toJson()]),
    );
  }

  Future<void> _add() async {
    final task = await showModalBottomSheet<StudyTask>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _NewTask(),
    );
    if (task != null && mounted) await _change(() => _tasks!.add(task));
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _tasks;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Study planner'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: tasks == null ? null : _add,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('Add task')),
      ),
      body: tasks == null
          ? const LogoLoader()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: _content(context, tasks, theme),
                ),
              ),
            ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    List<StudyTask> tasks,
    ThemeData theme,
  ) {
    if (tasks.isEmpty) {
      return [
        EmptyState(
          context.tr('Nothing planned yet. Add your first task.'),
          animation: Anim.reading,
        ),
      ];
    }
    final done = tasks.where((task) => task.done).length;
    final far = DateTime(9999);
    final ordered = [...tasks]
      ..sort((a, b) {
        if (a.done != b.done) return a.done ? 1 : -1;
        return (a.due ?? far).compareTo(b.due ?? far);
      });
    return [
      SoftCard(
        child: Row(
          children: [
            ProgressRing(
              value: done / tasks.length,
              label: '$done/${tasks.length}',
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                context.tr(
                  done == tasks.length ? 'All done. Well done!' : 'Keep going.',
                ),
                style: theme.textTheme.titleLarge,
              ),
            ),
            ExcludeSemantics(
              child: SvgPicture.asset(Pictures.teamwork, height: 90),
            ),
          ],
        ),
      ),
      if (done == tasks.length)
        const Center(child: Motion(Anim.success, height: 120)),
      const SizedBox(height: 10),
      for (final task in ordered)
        Dismissible(
          key: ObjectKey(task),
          onDismissed: (_) => _change(() => _tasks!.remove(task)),
          background: const Icon(Icons.delete_outline_rounded),
          child: Card(
            child: CheckboxListTile(
              value: task.done,
              onChanged: (value) => _change(() => task.done = value ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                task.title,
                style: task.done
                    ? const TextStyle(decoration: TextDecoration.lineThrough)
                    : null,
              ),
              subtitle: task.due == null
                  ? null
                  : Text(
                      '${context.tr('Due')} ${task.due!.day}/${task.due!.month}/${task.due!.year}',
                    ),
            ),
          ),
        ),
      Text(context.tr('Swipe a task to remove it.'), textAlign: TextAlign.center),
    ];
  }
}

class _NewTask extends StatefulWidget {
  const _NewTask();

  @override
  State<_NewTask> createState() => _NewTaskState();
}

class _NewTaskState extends State<_NewTask> {
  final _title = TextEditingController();
  DateTime? _due;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isNotEmpty) Navigator.pop(context, StudyTask(title, due: _due));
  }

  @override
  Widget build(BuildContext context) {
    final due = _due;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            maxLength: 100,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: context.tr('What do you need to do?'),
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: due ?? now,
                firstDate: DateTime(now.year, now.month, now.day),
                lastDate: DateTime(now.year + 2),
              );
              if (picked != null && mounted) setState(() => _due = picked);
            },
            icon: const Icon(Icons.event_rounded),
            label: Text(
              due == null
                  ? context.tr('Add a due date')
                  : '${due.day}/${due.month}/${due.year}',
            ),
          ),
          FilledButton(onPressed: _save, child: Text(context.tr('Save'))),
        ],
      ),
    );
  }
}
