import 'package:flutter/material.dart';

/// A round picture that falls back to [child]. With [onTap] it shows a camera
/// badge and can be changed.
class PhotoAvatar extends StatelessWidget {
  const PhotoAvatar({
    super.key,
    required this.child,
    this.url,
    this.radius = 26,
    this.onTap,
    this.label,
    this.background,
  });

  final Widget child;
  final String? url;
  final double radius;
  final VoidCallback? onTap;

  /// Describes what tapping does.
  final String? label;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final address = url;
    final picture = CircleAvatar(
      radius: radius,
      backgroundColor: background ?? colors.secondaryContainer,
      foregroundImage: address == null ? null : NetworkImage(address),
      // The fallback underneath shows if the picture cannot load.
      onForegroundImageError: address == null ? null : (_, _) {},
      child: child,
    );
    if (onTap == null) return picture;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            picture,
            Positioned(
              right: -2,
              bottom: -2,
              child: CircleAvatar(
                radius: 11,
                backgroundColor: colors.primary,
                child: Icon(
                  Icons.photo_camera_rounded,
                  size: 13,
                  color: colors.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
