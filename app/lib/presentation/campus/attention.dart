import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'campus_repository.dart';

/// Keeps the counts behind the badges up to date while the app is open.
class AttentionController extends ChangeNotifier {
  AttentionController(this.repository);

  final CampusRepository repository;
  Attention value = const Attention();
  Timer? _timer;
  bool _disposed = false;

  static const _orders = 'seen_orders';
  static const _career = 'seen_career';

  void start() {
    refresh();
    _timer ??= Timer.periodic(const Duration(seconds: 60), (_) => refresh());
  }

  Future<void> refresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      Future<DateTime> seen(String key) async {
        final stored = DateTime.tryParse(prefs.getString(key) ?? '');
        if (stored != null) return stored;
        // Nothing older than the first look counts as news.
        final now = DateTime.now();
        await prefs.setString(key, now.toIso8601String());
        return now;
      }

      final next = await repository.attention(
        await seen(_orders),
        await seen(_career),
      );
      if (_disposed) return;
      value = next;
      notifyListeners();
    } catch (error) {
      // The badges keep their last counts.
      debugPrint('Could not check for updates: $error');
    }
  }

  /// The user has looked at their orders and bookings.
  Future<void> sawOrders() => _saw(_orders);

  /// The user has looked at their applications.
  Future<void> sawCareer() => _saw(_career);

  Future<void> _saw(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, DateTime.now().toIso8601String());
    await refresh();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}

/// A red count on the corner of [child] that bounces when it goes up.
class AttentionBadge extends StatefulWidget {
  const AttentionBadge({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  State<AttentionBadge> createState() => _AttentionBadgeState();
}

class _AttentionBadgeState extends State<AttentionBadge>
    with SingleTickerProviderStateMixin {
  late final _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    if (widget.count > 0) _bounce.forward();
  }

  @override
  void didUpdateWidget(AttentionBadge old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count) _bounce.forward(from: 0);
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.count <= 0) return widget.child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned(
          top: -7,
          right: -9,
          child: AnimatedBuilder(
            animation: _bounce,
            builder: (context, badge) {
              // Three hops, then rest.
              final t = _bounce.value * 3;
              final hop = _bounce.isAnimating ? (t - t.floor()) : 0.0;
              return Transform.scale(
                scale: 1 + .45 * (hop < .5 ? hop : 1 - hop) * 2,
                child: badge,
              );
            },
            child: Semantics(
              label: '${widget.count} new',
              excludeSemantics: true,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: const ShapeDecoration(
                  color: Color(0xFFE5484D),
                  shape: StadiumBorder(),
                ),
                child: Text(
                  widget.count > 9 ? '9+' : '${widget.count}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
