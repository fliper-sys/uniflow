import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Sage panel on light screens, deep moss panel on dark ones.
Color sageOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? AppColors.sage
    : AppColors.nightCard;

/// A rounded panel that dips slightly while pressed.
class SoftCard extends StatefulWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.gradient,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradient;
  final EdgeInsets padding;

  @override
  State<SoftCard> createState() => _SoftCardState();
}

class _SoftCardState extends State<SoftCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return AnimatedScale(
      scale: _down ? .97 : 1,
      duration: const Duration(milliseconds: 120),
      child: Material(
        color: widget.gradient != null
            ? Colors.transparent
            : widget.color ?? sageOf(context),
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: widget.gradient),
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) => setState(() => _down = value),
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// An icon in a soft circle.
class IconBubble extends StatelessWidget {
  const IconBubble(this.icon, {super.key, this.size = 40});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
      child: Icon(icon, size: size * .5, color: colors.primary),
    );
  }
}

/// A square shortcut with an icon over a label.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.onPrimary : colors.onSurface;
    return SoftCard(
      onTap: onTap,
      color: selected ? colors.primary : colors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Column(
        children: [
          IconTheme.merge(
            data: IconThemeData(color: foreground),
            child: icon,
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              height: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// A ring that sweeps round to [value], with a short label in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.label,
    this.size = 84,
  });

  final double value;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, shown, _) => SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: size - 8,
              child: CircularProgressIndicator(
                value: shown,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                color: colors.primary,
                backgroundColor: colors.outline,
              ),
            ),
            Text(label, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

/// A full-width menu row: icon bubble, label and arrow.
class MenuTile extends StatelessWidget {
  const MenuTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        onTap: onTap,
        color: Theme.of(context).colorScheme.surface,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: sageOf(context),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: IconTheme.merge(
                data: IconThemeData(
                  size: 22,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                child: icon,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.titleMedium),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
