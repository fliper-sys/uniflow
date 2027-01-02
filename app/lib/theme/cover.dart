import 'package:flutter/material.dart';

const brandPattern = 'assets/brand/wallpaper.jpg';

/// The serif used for shop names.
const displayFont = 'Playfair';

/// The uni+flow pattern, fading into the page below it. It stands in for a
/// cover picture.
class BrandCover extends StatelessWidget {
  const BrandCover({super.key, required this.height, this.fadeTo, this.child});

  final double height;
  final Color? fadeTo;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final end = fadeTo ?? Theme.of(context).scaffoldBackgroundColor;
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Image(
            image: AssetImage(brandPattern),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, .45, 1],
                colors: [
                  Colors.black54,
                  Colors.black.withValues(alpha: .35),
                  end,
                ],
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

/// A round see-through button that sits on a cover.
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: selected
          ? Colors.white
          : Colors.black.withValues(alpha: .4),
      foregroundColor: selected ? Colors.black : Colors.white,
      disabledForegroundColor: Colors.white54,
      side: BorderSide(color: Colors.white.withValues(alpha: .25)),
      fixedSize: const Size(44, 44),
    ),
    icon: Icon(icon, size: 20),
  );
}

/// A big number over a small label.
class StatColumn extends StatelessWidget {
  const StatColumn(this.value, this.label, {super.key, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        value,
        style: TextStyle(
          color: color ?? Theme.of(context).colorScheme.onSurface,
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color:
              color?.withValues(alpha: .7) ??
              Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 12,
        ),
      ),
    ],
  );
}
