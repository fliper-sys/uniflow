import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import '../orders/order_repository.dart';
import 'sales_stats.dart';

const _limit = 500;
const _accent = Color(0xFFFFA443);
const _hot = Color(0xFFFF5A0A);
const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Sales reports for one shop.
class ShopStatsView extends StatefulWidget {
  const ShopStatsView({
    super.key,
    required this.orders,
    required this.shopId,
    required this.shopName,
    this.now,
  });

  final OrderRepository orders;
  final String shopId;
  final String shopName;

  /// Fixed in tests.
  final DateTime? now;

  @override
  State<ShopStatsView> createState() => _ShopStatsViewState();
}

class _ShopStatsViewState extends State<ShopStatsView> {
  late Future<List<Order>> _orders = _load();
  int? _days = 30;

  Future<List<Order>> _load() =>
      widget.orders.orders(shopId: widget.shopId, limit: _limit);

  Future<void> _share(SalesStats stats, String period) async {
    final text = stats.report(widget.shopName, period);
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.tr('Copied'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Order>>(
    future: _orders,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return ErrorState(onRetry: () => setState(() => _orders = _load()));
      }
      final orders = snapshot.data;
      if (orders == null) return const LogoLoader();
      return _report(context, orders);
    },
  );

  Widget _report(BuildContext context, List<Order> orders) {
    final stats = SalesStats(
      orders,
      now: widget.now ?? DateTime.now(),
      days: _days,
    );
    final titles = Theme.of(context).textTheme;
    final period = _days == null ? 'All time' : 'Last $_days days';
    final peak = stats.daily.reduce(math.max);
    final top = stats.top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final (days, label) in const [
              (7, '7 days'),
              (30, '30 days'),
              (null, 'All time'),
            ])
              ChoiceChip(
                showCheckmark: false,
                label: Text(context.tr(label)),
                selected: _days == days,
                onSelected: (_) => setState(() => _days = days),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Gauge(
                style: _GaugeStyle.ticks,
                value: stats.count == 0 ? 0 : stats.paidOrders / stats.count,
                text: _short(stats.revenue),
                icon: Icons.payments_rounded,
                label: context.tr('Received'),
              ),
            ),
            Expanded(
              child: _Gauge(
                style: _GaugeStyle.fill,
                value: stats.completion,
                text: '${(stats.completion * 100).round()}%',
                icon: Icons.local_shipping_rounded,
                label: context.tr('Delivered'),
              ),
            ),
            Expanded(
              child: _Gauge(
                style: _GaugeStyle.arc,
                value: stats.count == 0 ? 0 : 1 - stats.stopped / stats.count,
                text: '${stats.count}',
                icon: Icons.receipt_long_rounded,
                label: context.tr('Orders'),
              ),
            ),
          ],
        ),
        const Divider(height: 36),
        Text(
          context.tr('Trend for the last 8 weeks'),
          style: titles.titleLarge,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Tile(
                context.tr('Top product'),
                top.isEmpty ? '—' : top.first.$1,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Tile(
                context.tr('Best day'),
                stats.bestWeekday == null
                    ? '—'
                    : context.tr(_weekdays[stats.bestWeekday! - 1]),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Tile(
                context.tr('Per week'),
                stats.perWeek.toStringAsFixed(1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Panel(
          child: Semantics(
            label: context.tr('Orders on each day for eight weeks'),
            child: Column(
              children: [
                for (var week = 0; week < 8; week++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        for (var day = 0; day < 7; day++)
                          Expanded(
                            child: Container(
                              height: 14,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: _heat(
                                  context,
                                  stats.daily[week * 7 + day],
                                  peak,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _Tile(
                context.tr('Awaiting payment'),
                '₦${stats.awaiting}',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Tile(context.tr('Average order'), '₦${stats.average}'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(context.tr('Best sellers'), style: titles.titleLarge),
        const SizedBox(height: 8),
        if (top.isEmpty)
          Text(context.tr('Nothing sold yet in this period.'))
        else
          _Panel(
            child: Column(
              children: [
                for (final (name, sold, money) in top.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(name, style: titles.titleMedium),
                            ),
                            Text('$sold × · ₦$money'),
                          ],
                        ),
                        const SizedBox(height: 5),
                        LinearProgressIndicator(
                          value: sold / top.first.$2,
                          minHeight: 6,
                          color: _accent,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => _share(stats, period),
          icon: const Icon(Icons.ios_share_rounded, size: 18),
          label: Text(context.tr('Share sales report')),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(
            orders.length >= _limit
                ? 'Based on your latest 500 orders. Money counts once you confirm it.'
                : 'Money counts once you confirm the payment.',
          ),
          textAlign: TextAlign.center,
          style: titles.bodyMedium,
        ),
      ],
    );
  }

  static String _short(int naira) => naira >= 1000000
      ? '₦${(naira / 1000000).toStringAsFixed(1)}m'
      : naira >= 10000
      ? '₦${(naira / 1000).toStringAsFixed(1)}k'
      : '₦$naira';

  static Color _heat(BuildContext context, int count, int peak) {
    final idle = Theme.of(context).colorScheme.onSurface.withValues(alpha: .1);
    if (count == 0) return idle;
    return count == peak && peak > 1
        ? _hot
        : _accent.withValues(alpha: .45 + .55 * count / peak);
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => _Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    ),
  );
}

enum _GaugeStyle { ticks, fill, arc }

class _Gauge extends StatelessWidget {
  const _Gauge({
    required this.style,
    required this.value,
    required this.text,
    required this.icon,
    required this.label,
  });

  final _GaugeStyle style;
  final double value;
  final String text;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        SizedBox.square(
          dimension: 92,
          child: CustomPaint(
            painter: _GaugePainter(
              style,
              value.clamp(0, 1),
              colors.onSurface.withValues(alpha: .14),
              colors.primary,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: colors.onSurfaceVariant),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter(this.style, this.value, this.track, this.color);

  final _GaugeStyle style;
  final double value;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 3;
    final circle = Rect.fromCircle(center: center, radius: radius);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3
      ..color = track;
    switch (style) {
      case _GaugeStyle.ticks:
        const ticks = 40;
        for (var i = 0; i < ticks; i++) {
          final angle = -math.pi / 2 + 2 * math.pi * i / ticks;
          final direction = Offset(math.cos(angle), math.sin(angle));
          canvas.drawLine(
            center + direction * (radius - 7),
            center + direction * radius,
            line
              ..strokeWidth = 2
              ..color = i < value * ticks ? color : track,
          );
        }
      case _GaugeStyle.fill:
        canvas.save();
        canvas.clipPath(Path()..addOval(circle));
        final level = circle.bottom - circle.height * value;
        final wave = Path()..moveTo(circle.left, level);
        for (var x = circle.left; x <= circle.right; x += 2) {
          wave.lineTo(x, level + 4 * math.sin((x - circle.left) / 11));
        }
        wave
          ..lineTo(circle.right, circle.bottom)
          ..lineTo(circle.left, circle.bottom)
          ..close();
        canvas.drawPath(
          wave,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xCCFFA443), Color(0x66FF5A0A)],
            ).createShader(circle),
        );
        canvas.restore();
        canvas.drawOval(circle, line..strokeWidth = 2);
      case _GaugeStyle.arc:
        canvas.drawOval(circle, line);
        canvas.drawArc(
          circle,
          -math.pi / 2,
          2 * math.pi * value,
          false,
          line
            ..strokeWidth = 5
            ..color = _accent,
        );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.track != track || old.color != color;
}
