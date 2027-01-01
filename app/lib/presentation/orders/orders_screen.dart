import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import '../../theme/widgets.dart';
import 'order_repository.dart';
import '../../theme/anim.dart';
import '../../theme/status_sheet.dart';
import '../../theme/svg_icon.dart';
import 'receipt_screen.dart';

String _when(DateTime date) {
  final minute = date.minute.toString().padLeft(2, '0');
  return '${date.day}/${date.month} ${date.hour}:$minute';
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, required this.repository, this.shopId});

  final OrderRepository repository;

  /// Set when a vendor is looking at their shop's orders.
  final String? shopId;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<Order>? _orders;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final orders = await widget.repository.orders(shopId: widget.shopId);
      if (mounted) setState(() => _orders = orders);
    } catch (_) {
      if (mounted) {
        setState(() {
          _orders ??= const [];
          _error = 'We could not load orders. Check your connection.';
        });
      }
    }
  }

  /// [action] is a new order status, or a payment step.
  Future<void> _set(Order order, String action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final repository = widget.repository;
    final confirming = action == 'confirm';
    final outcome = await runWithStatus(
      context,
      working: 'Updating the order',
      busy: 'Saving…',
      task: () async {
        await switch (action) {
          'paid' => repository.markPaid(order.id),
          'confirm' => repository.confirmPayment(order.id),
          _ => repository.setStatus(order.id, action),
        };
        if (mounted) await _load();
      },
      successTitle: confirming ? 'Payment confirmed' : null,
      actionLabel: confirming ? 'View receipt' : null,
      failure: 'That did not work. Please try again.',
    );
    if (!mounted) return;
    if (outcome == StatusOutcome.failed) await _load();
    if (!mounted) return;
    setState(() => _busy = false);
    if (outcome == StatusOutcome.action) {
      final updated = _orders!.where((o) => o.id == order.id).firstOrNull;
      if (updated != null) _receipt(updated);
    }
  }

  void _receipt(Order order) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ReceiptScreen(order: order, selling: widget.shopId != null),
      ),
    );
  }

  List<(String, String)> _actions(Order order) {
    final before = order.payBefore;
    final confirmed = order.paymentConfirmedAt != null;
    final flagged = order.buyerPaidAt != null;
    final sent = order.status == 'on_the_way' || order.status == 'delivered';
    // Payment happens first for pay-before, otherwise once the order is out.
    final paymentDue =
        !confirmed && (before ? order.status == 'placed' : sent);
    if (widget.shopId == null) {
      return [
        if (paymentDue && !flagged) ('paid', 'I have paid'),
        if (order.status == 'placed' && !flagged && !confirmed)
          ('cancelled', 'Cancel order'),
      ];
    }
    final waiting = before && !confirmed;
    return [
      if (paymentDue) ('confirm', 'Confirm payment'),
      ...switch (order.status) {
        'placed' => [
          if (!waiting) ('accepted', 'Accept'),
          ('declined', 'Decline'),
        ],
        'accepted' => [('on_the_way', 'Mark on the way')],
        'on_the_way' => [('delivered', 'Mark delivered')],
        _ => const <(String, String)>[],
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final orders = _orders;
    final selling = widget.shopId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(selling ? 'Shop orders' : 'My orders')),
      ),
      body: orders == null
          ? const LogoLoader()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null)
                    orders.isEmpty
                        ? ErrorState(onRetry: _load, message: _error!)
                        : Text(context.tr(_error!)),
                  if (orders.isEmpty && _error == null)
                    EmptyState(
                      context.tr('No orders yet.'),
                      animation: Anim.onTheRoad,
                    ),
                  for (final order in orders)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${selling ? order.zoneName : order.vendorName}'
                              ' · ₦${order.total}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            for (final line in order.lines)
                              Text(
                                '${line.quantity} × ${line.name} (₦${line.unitPrice})',
                              ),
                            Text(
                              '${context.tr('Transport')}: ₦${order.deliveryFee} · ${order.zoneName}',
                            ),
                            if (selling) Text('${order.address} · ${order.phone}'),
                            Text(
                              context.tr(
                                order.payBefore
                                    ? 'Pay before service'
                                    : 'Pay on delivery',
                              ),
                            ),
                            if (!selling &&
                                order.status == 'placed' &&
                                order.payBefore &&
                                order.buyerPaidAt == null &&
                                order.payDetails != null)
                              SelectableText(
                                '${context.tr('Pay')} ₦${order.total}:\n${order.payDetails}',
                              ),
                            if (order.buyerPaidAt != null &&
                                order.paymentConfirmedAt == null &&
                                order.status != 'declined')
                              Chip(
                                avatar: const Icon(
                                  Icons.payments_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  context.tr(
                                    selling
                                        ? 'Student says they paid'
                                        : 'Waiting for the vendor to confirm',
                                  ),
                                ),
                              ),
                            if (selling &&
                                _actions(order).any((a) => a.$1 == 'confirm'))
                              Text(
                                context.tr(
                                  'Check your bank before confirming. Do not rely on screenshots.',
                                ),
                              ),
                            if (order.status == 'declined' &&
                                (order.buyerPaidAt != null ||
                                    order.paymentConfirmedAt != null))
                              Text(
                                context.tr(
                                  selling
                                      ? 'Refund the student.'
                                      : 'Contact the vendor for your refund.',
                                ),
                              ),
                            const SizedBox(height: 12),
                            OrderTimeline(order: order),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final (action, label) in _actions(order))
                                  OutlinedButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _set(order, action),
                                    child: Text(context.tr(label)),
                                  ),
                                if (order.status != 'declined' &&
                                    order.status != 'cancelled')
                                  TextButton.icon(
                                    onPressed: () => _receipt(order),
                                    icon: const SvgIcon('receipt', size: 18),
                                    label: Text(context.tr('Receipt')),
                                  ),
                                if (!selling && order.vendorWhatsapp != null)
                                  TextButton(
                                    onPressed: () => launchUrl(
                                      Uri.parse(
                                        'https://wa.me/${order.vendorWhatsapp}',
                                      ),
                                      mode: LaunchMode.externalApplication,
                                    ),
                                    child: Text(context.tr('Message vendor')),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final stopped = order.status == 'cancelled' || order.status == 'declined';
    final delivered = order.status == 'delivered';
    final payment = <(String, bool, DateTime?)>[
      ('Payment sent', order.buyerPaidAt != null, order.buyerPaidAt),
      (
        'Payment confirmed',
        order.paymentConfirmedAt != null,
        order.paymentConfirmedAt,
      ),
    ];
    final steps = <(String, bool, DateTime?)>[
      ('Order placed', true, order.placedAt),
      if (order.payBefore) ...payment,
      if (stopped) ...[
        if (order.acceptedAt != null)
          ('Accepted', true, order.acceptedAt),
        (
          order.status == 'declined' ? 'Declined by vendor' : 'Cancelled',
          true,
          order.closedAt,
        ),
      ] else ...[
        ('Accepted', order.acceptedAt != null, order.acceptedAt),
        ('On the way', order.sentAt != null, order.sentAt),
        ('Delivered', delivered, delivered ? order.closedAt : null),
        if (!order.payBefore) ...payment,
      ],
    ];
    final colors = Theme.of(context).colorScheme;
    final done = steps.where((step) => step.$2).length;
    final current = steps.lastWhere((step) => step.$2).$1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!stopped) ...[
          Row(
            children: [
              ProgressRing(
                value: done / steps.length,
                label: '$done/${steps.length}',
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(delivered ? 'Completed' : 'In progress'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      delivered
                          ? context.tr(current)
                          : '${context.tr('Expected by')} ${_when(order.expectedBy)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (order.status == 'on_the_way')
          const Center(child: Motion(Anim.onTheRoad, height: 150, times: 2)),
        for (final (index, (label, reached, time)) in steps.indexed) ...[
          Row(
            children: [
              Icon(
                reached ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 20,
                color: reached ? colors.primary : colors.outline,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr(label),
                  style: reached
                      ? Theme.of(context).textTheme.titleMedium
                      : null,
                ),
              ),
              if (time != null) Text(_when(time)),
            ],
          ),
          // The line joining one step to the next.
          if (index < steps.length - 1)
            Container(
              width: 2,
              height: 12,
              margin: const EdgeInsets.only(left: 9, top: 2, bottom: 2),
              color: steps[index + 1].$2 ? colors.primary : colors.outline,
            ),
        ],
      ],
    );
  }
}
