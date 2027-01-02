import '../orders/order_repository.dart';

bool _stopped(Order order) =>
    order.status == 'cancelled' || order.status == 'declined';

/// Money received: confirmed by the vendor and not refunded afterwards.
bool _paid(Order order) =>
    order.paymentConfirmedAt != null && !_stopped(order);

DateTime _day(DateTime at) => DateTime(at.year, at.month, at.day);

/// Sales figures worked out from a shop's orders.
class SalesStats {
  SalesStats(List<Order> all, {required DateTime now, int? days}) {
    final today = _day(now);
    final since = days == null
        ? null
        : DateTime(today.year, today.month, today.day - days + 1);
    final orders = [
      for (final order in all)
        if (since == null || !order.placedAt.isBefore(since)) order,
    ];
    count = orders.length;
    for (final order in orders) {
      if (_paid(order)) {
        revenue += order.total;
        paidOrders++;
        for (final line in order.lines) {
          final sold = units[line.name] ?? (0, 0);
          units[line.name] = (
            sold.$1 + line.quantity,
            sold.$2 + line.unitPrice * line.quantity,
          );
        }
      } else if (!_stopped(order)) {
        awaiting += order.total;
      }
      if (order.status == 'delivered') delivered++;
      if (_stopped(order)) stopped++;
    }

    // The trend always covers the last eight weeks, oldest first.
    final byWeekday = List.filled(7, 0);
    for (final order in all) {
      if (_stopped(order)) continue;
      // Counted in calendar days, so a clock change cannot shift one.
      final placed = _day(order.placedAt);
      final age = DateTime.utc(today.year, today.month, today.day)
          .difference(DateTime.utc(placed.year, placed.month, placed.day))
          .inDays;
      if (age < 0 || age >= 56) continue;
      daily[55 - age]++;
      byWeekday[order.placedAt.weekday - 1]++;
    }
    final most = byWeekday.reduce((a, b) => a > b ? a : b);
    bestWeekday = most == 0 ? null : byWeekday.indexOf(most) + 1;
  }

  int count = 0;
  int paidOrders = 0;
  int delivered = 0;
  int stopped = 0;
  int revenue = 0;

  /// Still owed on orders that are going ahead.
  int awaiting = 0;

  /// Units and money by product name, from paid orders.
  final units = <String, (int, int)>{};

  /// Orders on each of the last 56 days, ending today.
  final daily = List.filled(56, 0);

  /// 1 for Monday, or null when there is nothing to go on.
  int? bestWeekday;

  /// The share of finished orders that were delivered.
  double get completion =>
      delivered + stopped == 0 ? 0 : delivered / (delivered + stopped);

  double get perWeek => daily.fold(0, (a, b) => a + b) / 8;

  int get average => paidOrders == 0 ? 0 : revenue ~/ paidOrders;

  /// Best sellers first.
  List<(String, int, int)> get top => [
    for (final entry in units.entries)
      (entry.key, entry.value.$1, entry.value.$2),
  ]..sort((a, b) => b.$2 != a.$2 ? b.$2 - a.$2 : b.$3 - a.$3);

  /// A short report to send to someone.
  String report(String shop, String period) => [
    '$shop sales report ($period)',
    'Money received: ₦$revenue',
    'Orders: $count (delivered $delivered, cancelled or declined $stopped)',
    'Awaiting payment: ₦$awaiting',
    'Average paid order: ₦$average',
    if (units.isNotEmpty) 'Best sellers:',
    for (final (name, sold, money) in top.take(5)) '- $name: $sold (₦$money)',
    'Made with uni+flow',
  ].join('\n');
}
