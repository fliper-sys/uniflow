import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// An icon from assets/icons. Takes its size and colour from the surrounding
/// [IconTheme], so it behaves like [Icon].
class SvgIcon extends StatelessWidget {
  const SvgIcon(this.name, {super.key, this.size, this.color});

  static const home = 'home';
  static const user = 'user';
  static const shop = 'shop';
  static const cart = 'shopping_cart';
  static const orders = 'circle_list';
  static const mobile = 'mobile_3';
  static const light = 'light';
  static const dark = 'dark';

  final String name;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    final tint =
        color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: side,
      height: side,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }
}
