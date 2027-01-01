import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/anim.dart';
import '../../theme/art.dart';
import '../../theme/widgets.dart';

/// A countdown for one study session or break.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  static const _choices = [(25, 'Focus'), (50, 'Long focus'), (5, 'Break')];

  int _minutes = 25;
  Duration _left = const Duration(minutes: 25);

  /// Set while running, so time still counts if the phone sleeps.
  DateTime? _endsAt;
  Timer? _timer;
  int _finished = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pick(int minutes) {
    _timer?.cancel();
    setState(() {
      _minutes = minutes;
      _left = Duration(minutes: minutes);
      _endsAt = null;
    });
  }

  void _toggle() {
    if (_endsAt != null) {
      _timer?.cancel();
      setState(() => _endsAt = null);
      return;
    }
    if (_left == Duration.zero) _left = Duration(minutes: _minutes);
    setState(() => _endsAt = DateTime.now().add(_left));
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final left = _endsAt!.difference(DateTime.now());
    setState(() {
      if (left <= Duration.zero) {
        _timer?.cancel();
        _left = Duration.zero;
        _endsAt = null;
        if (_minutes > 5) _finished++;
      } else {
        _left = left;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final seconds = (_left.inMilliseconds / 1000).ceil();
    final clock =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final running = _endsAt != null;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Focus timer'))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_left == Duration.zero)
                const Motion(Anim.success, height: 190)
              else
                const Motion(Anim.teamwork, height: 190, times: 2),
              const SizedBox(height: 12),
              ProgressRing(
                value: 1 - seconds / (_minutes * 60),
                label: clock,
                size: 190,
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                children: [
                  for (final (minutes, label) in _choices)
                    ChoiceChip(
                      showCheckmark: false,
                      label: Text('${context.tr(label)} · $minutes'),
                      selected: _minutes == minutes,
                      onSelected: (_) => _pick(minutes),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _toggle,
                icon: Icon(
                  running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
                label: Text(context.tr(running ? 'Pause' : 'Start')),
              ),
              TextButton(
                onPressed: () => _pick(_minutes),
                child: Text(context.tr('Reset')),
              ),
              Text('${context.tr('Sessions finished')}: $_finished'),
              Text(
                context.tr('Keep this screen open while you focus.'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
