import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';
import 'order_repository.dart';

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
    try {
      final repository = widget.repository;
      await switch (action) {
        'paid' => repository.markPaid(order.id),
        'confirm' => repository.confirmPayment(order.id),
        _ => repository.setStatus(order.id, action),
      };
    } catch (_) {
      _error = 'That did not work. Please try again.';
    }
    if (!mounted) return;
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  List<(String, String)> _actions(Order order) {
    final unpaid = order.payBefore && order.paymentConfirmedAt == null;
    if (widget.shopId == null) {
      if (order.status != 'placed') return const [];
      final sent = order.buyerPaidAt != null || !unpaid;
      return [
        if (order.payBefore && !sent) ('paid', 'I have paid'),
        if (order.buyerPaidAt == null && order.paymentConfirmedAt == null)
          ('cancelled', 'Cancel order'),
      ];
    }
    return switch (order.status) {
      'placed' => [
        if (unpaid) ('confirm', 'Payment received'),
        if (!unpaid) ('accepted', 'Accept'),
        ('declined', 'Decline'),
      ],
      'accepted' => [('on_the_way', 'Mark on the way')],
      'on_the_way' => [('delivered', 'Mark delivered')],
      _ => const [],
    };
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
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null) Text(context.tr(_error!)),
                  if (orders.isEmpty && _error == null)
                    Text(context.tr('No orders yet.')),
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
                            if (selling && order.payBefore && order.status == 'placed')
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
    final steps = <(String, bool, DateTime?)>[
      ('Order placed', true, order.placedAt),
      if (order.payBefore) ...[
        ('Payment sent', order.buyerPaidAt != null, order.buyerPaidAt),
        (
          'Payment confirmed',
          order.paymentConfirmedAt != null,
          order.paymentConfirmedAt,
        ),
      ],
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
      ],
    ];
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, done, time) in steps)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(
                  done ? Icons.check_circle_rounded : Icons.circle_outlined,
                  size: 20,
                  color: done ? colors.primary : colors.outline,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(context.tr(label))),
                if (time != null) Text(_when(time)),
              ],
            ),
          ),
        if (!stopped && !delivered)
          Text('${context.tr('Expected by')} ${_when(order.expectedBy)}'),
      ],
    );
  }
}
