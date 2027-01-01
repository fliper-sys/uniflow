import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

typedef NavItem = ({String label, Widget Function(bool selected) icon});

/// A floating bar with the middle destination raised in a circle.
class FloatingNav extends StatelessWidget {
  const FloatingNav({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.dark = false,
  });

  final List<NavItem> items;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final middle = items.length ~/ 2;
    final bar = dark ? const Color(0xFF1E1E1E) : AppColors.green;
    final accent = dark ? AppColors.zing : AppColors.canvas;
    return SizedBox(
      height: 86,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 66,
            child: Material(
              color: bar,
              shape: const StadiumBorder(),
              child: Row(
                children: [
                  for (final (index, item) in items.indexed)
                    Expanded(
                      child: index == middle
                          ? const SizedBox()
                          : _item(index, item, accent),
                    ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Semantics(
              button: true,
              selected: selected == middle,
              label: items[middle].label,
              child: Material(
                color: dark ? AppColors.zing : AppColors.peach,
                shape: CircleBorder(side: BorderSide(color: bar, width: 5)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSelected(middle),
                  child: SizedBox.square(
                    dimension: 64,
                    child: IconTheme.merge(
                      data: const IconThemeData(color: AppColors.ink, size: 28),
                      child: Center(
                        child: items[middle].icon(selected == middle),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(int index, NavItem item, Color accent) {
    final active = index == selected;
    final color = active ? accent : Colors.white70;
    return InkWell(
      onTap: () => onSelected(index),
      customBorder: const StadiumBorder(),
      child: Semantics(
        selected: active,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: active ? 1.18 : 1,
              duration: const Duration(milliseconds: 200),
              child: IconTheme.merge(
                data: IconThemeData(color: color, size: 22),
                child: item.icon(active),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
