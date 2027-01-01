import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'anim.dart';
import 'art.dart';
import 'svg_icon.dart';

enum StatusOutcome { done, action, failed }

/// Runs [task] behind a bottom sheet that shows it in progress, then whether
/// it worked, with a way to try again. Without a [successTitle] the sheet
/// closes by itself on success.
Future<StatusOutcome> runWithStatus(
  BuildContext context, {
  required Future<void> Function() task,
  required String working,
  required String busy,
  String? successTitle,
  String? successMessage,
  String? actionLabel,
  String failure = 'Please check your internet connection and try again.',
}) async {
  final outcome = await showModalBottomSheet<StatusOutcome>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _StatusSheet(
      task: task,
      working: working,
      busy: busy,
      successTitle: successTitle,
      successMessage: successMessage,
      actionLabel: actionLabel,
      failure: failure,
    ),
  );
  return outcome ?? StatusOutcome.failed;
}

enum _Stage { working, success, failure }

class _StatusSheet extends StatefulWidget {
  const _StatusSheet({
    required this.task,
    required this.working,
    required this.busy,
    required this.successTitle,
    required this.successMessage,
    required this.actionLabel,
    required this.failure,
  });

  final Future<void> Function() task;
  final String working;
  final String busy;
  final String? successTitle;
  final String? successMessage;
  final String? actionLabel;
  final String failure;

  @override
  State<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends State<_StatusSheet> {
  var _stage = _Stage.working;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    try {
      await widget.task();
      if (!mounted) return;
      if (widget.successTitle == null) {
        Navigator.pop(context, StatusOutcome.done);
        return;
      }
      setState(() => _stage = _Stage.success);
    } catch (error) {
      debugPrint('Action failed: $error');
      if (mounted) setState(() => _stage = _Stage.failure);
    }
  }

  void _retry() {
    setState(() => _stage = _Stage.working);
    _run();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return PopScope(
      canPop: _stage != _Stage.working,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: colors.onSurface.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    child: Column(
                      key: ValueKey(_stage),
                      children: _content(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // The reference design's near-black pill, inverted on dark.
    final dark = FilledButton.styleFrom(
      backgroundColor: colors.onSurface,
      foregroundColor: colors.surface,
      disabledBackgroundColor: colors.onSurface,
      disabledForegroundColor: colors.surface,
      minimumSize: const Size.fromHeight(54),
      shape: const StadiumBorder(),
    );
    final soft = FilledButton.styleFrom(
      backgroundColor: colors.onSurface.withValues(alpha: .08),
      foregroundColor: colors.onSurface,
      minimumSize: const Size.fromHeight(54),
      shape: const StadiumBorder(),
    );
    Widget title(String text) => Text(
      context.tr(text),
      textAlign: TextAlign.center,
      style: theme.textTheme.titleLarge,
    );
    Widget body(String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        context.tr(text),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium,
      ),
    );
    Widget pair(String label, VoidCallback onPressed) => Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Row(
        children: [
          Expanded(
            child: FilledButton(
              style: soft,
              onPressed: () => Navigator.pop(
                context,
                _stage == _Stage.failure
                    ? StatusOutcome.failed
                    : StatusOutcome.done,
              ),
              child: Text(context.tr('Close')),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              style: dark,
              onPressed: onPressed,
              child: Text(context.tr(label), textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );

    return switch (_stage) {
      _Stage.working => [
        const SizedBox(height: 8),
        const _Plane(),
        const SizedBox(height: 16),
        title(widget.working),
        const SizedBox(height: 22),
        FilledButton(
          style: dark,
          onPressed: null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.tr(widget.busy)),
              const SizedBox(width: 12),
              SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.surface,
                ),
              ),
            ],
          ),
        ),
      ],
      _Stage.success => [
        const Motion(Anim.success, height: 112),
        const SizedBox(height: 10),
        title(widget.successTitle!),
        if (widget.successMessage case final message?) body(message),
        if (widget.actionLabel case final label?)
          pair(label, () => Navigator.pop(context, StatusOutcome.action))
        else
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: FilledButton(
              style: dark,
              onPressed: () => Navigator.pop(context, StatusOutcome.done),
              child: Text(context.tr('Done')),
            ),
          ),
      ],
      _Stage.failure => [
        const Motion(Anim.failed, height: 112, until: .55),
        const SizedBox(height: 10),
        title('There is a problem'),
        body(widget.failure),
        pair('Try again', _retry),
      ],
    };
  }
}

/// The paper plane, gliding in while we work.
class _Plane extends StatelessWidget {
  const _Plane();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.translate(
        offset: Offset(-40 * (1 - t), 24 * (1 - t)),
        child: child,
      ),
      child: Container(
        width: 84,
        height: 84,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFFE7F1FF),
          shape: BoxShape.circle,
        ),
        child: const SvgIcon('paperplane', size: 42, color: Color(0xFF2F80ED)),
      ),
    );
  }
}
