import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import '../../theme/widgets.dart';
import '../campus/campus_repository.dart';
import '../campus/delivery.dart';
import '../campus/form_kit.dart';
import 'order_repository.dart';
import '../../theme/app_theme.dart';
import '../market/market_screen.dart';
import 'cart_controller.dart';
import 'cart_screen.dart';
import '../../theme/anim.dart';
import '../../theme/status_sheet.dart';
import '../../theme/svg_icon.dart';
import 'receipt_screen.dart';
import 'report_sheet.dart';

String _when(DateTime date) {
  final minute = date.minute.toString().padLeft(2, '0');
  return '${date.day}/${date.month} ${date.hour}:$minute';
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({
    super.key,
    required this.repository,
    this.shopId,
    this.cart,
    this.campus,
  });

  /// For deliveries; the cart's is used when this is not set.
  final CampusRepository? campus;

  /// Lets a student shop and order again from here.
  final CartController? cart;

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
  _Filter _filter = _Filter.all;
  bool _searching = false;
  String _query = '';

  Set<String> _reported = const {};
  Map<String, OrderDelivery> _deliveries = const {};

  CampusRepository? get _campus => widget.campus ?? widget.cart?.campus;

  /// Orders the user has opened or closed, over the default.
  final _open = <String, bool>{};

  @override
  void initState() {
    super.initState();
    if (widget.shopId == null) widget.cart?.onSawOrders?.call();
    _load();
  }

  Future<void> _loadDeliveries() async {
    try {
      final list = await _campus?.orderDeliveries();
      if (list == null || !mounted) return;
      final byOrder = <String, OrderDelivery>{};
      for (final delivery in list) {
        // A live request wins over an old, declined one.
        if (delivery.active || !byOrder.containsKey(delivery.orderId)) {
          byOrder[delivery.orderId] = delivery;
        }
      }
      setState(() => _deliveries = byOrder);
    } catch (_) {
      // Orders work without deliveries.
    }
  }

  Future<void> _cancelDelivery(OrderDelivery delivery) async {
    await runWithStatus(
      context,
      working: 'Saving',
      busy: 'Saving…',
      task: () => _campus!.setDeliveryStatus(delivery.id, 'cancelled'),
    );
    if (mounted) await _load();
  }

  Future<void> _load() async {
    try {
      final orders = await widget.repository.orders(shopId: widget.shopId);
      if (mounted) setState(() => _orders = orders);
      await _loadDeliveries();
      await _loadReported();
    } catch (_) {
      if (mounted) {
        setState(() {
          _orders ??= const [];
          _error = 'We could not load orders. Check your connection.';
        });
      }
    }
  }

  Future<void> _loadReported() async {
    try {
      final reported = await widget.repository.reportedOrders();
      if (mounted) setState(() => _reported = reported);
    } catch (_) {
      // Reporting still works; the button just stays available.
    }
  }

  Future<void> _report(Order order) async {
    final report = await showReportSheet(context, aboutVendor: !_selling);
    if (report == null || !mounted) return;
    await runWithStatus(
      context,
      working: 'Sending your report',
      busy: 'Sending…',
      task: () async {
        await widget.repository.report(order.id, report.$1, report.$2);
        if (mounted) setState(() => _reported = {..._reported, order.id});
      },
      successTitle: 'Report sent',
      successMessage: 'An admin will look into it.',
      failure: 'That did not work. Please try again.',
    );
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

  bool get _selling => widget.shopId != null;

  /// Orders needing this user come first, then those still moving.
  int _rank(Order order) {
    if (_actions(order).any((a) => a.$1 != 'cancelled')) return 0;
    return _isActive(order) ? 1 : 2;
  }

  List<Order> _shown(List<Order> orders) {
    final query = _query.trim().toLowerCase();
    final shown = [
      for (final order in orders)
        if (_filter.matches(order) &&
            (query.isEmpty ||
                [
                  order.vendorName,
                  order.zoneName,
                  orderCode(order.id),
                  for (final line in order.lines) line.name,
                ].join(' ').toLowerCase().contains(query)))
          order,
    ];
    return shown..sort((a, b) {
      final rank = _rank(a).compareTo(_rank(b));
      return rank != 0 ? rank : b.placedAt.compareTo(a.placedAt);
    });
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _load();
  }

  Future<void> _reorder(Order order) async {
    final cart = widget.cart!;
    var added = 0;
    final outcome = await runWithStatus(
      context,
      working: 'Finding your items',
      busy: 'Adding…',
      task: () async {
        final onSale = {
          for (final product in await cart.catalog!.products())
            product.id: product,
        };
        for (final line in order.lines) {
          final product = onSale[line.productId];
          if (product == null) continue;
          for (var i = 0; i < line.quantity; i++) {
            cart.add(product);
          }
          added++;
        }
        if (added == 0) throw StateError('Nothing on sale');
      },
      successTitle: 'Added to cart',
      successMessage: 'Check your cart before placing the order.',
      actionLabel: 'Open cart',
      failure: 'These items are not available right now.',
    );
    if (outcome == StatusOutcome.action && mounted) {
      await _push(CartScreen(cart: cart));
    }
  }

  void _explain() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: SvgPicture.asset(Pictures.onTheRoad, height: 160),
              ),
              Text(
                context.tr('How tracking works'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final (icon, text) in const [
                ('shop', 'Each vendor gets a separate order, tracked on its own.'),
                ('circle_list', 'The vendor accepts it, sends it and marks it delivered.'),
                ('badge_dollar', 'You pay the vendor directly. They confirm it here.'),
                ('receipt', 'Every order has its own receipt you can share.'),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: SvgIcon(icon),
                  title: Text(context.tr(text)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = _orders;
    final shown = orders == null ? const <Order>[] : _shown(orders);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(_selling ? 'Shop orders' : 'My orders')),
        actions: [
          IconButton(
            tooltip: context.tr('Search'),
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
            }),
            icon: Icon(
              _searching ? Icons.close_rounded : Icons.search_rounded,
            ),
          ),
          IconButton(
            tooltip: context.tr('Refresh'),
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: context.tr('How tracking works'),
            onPressed: _explain,
            icon: const Icon(Icons.help_outline_rounded),
          ),
        ],
      ),
      body: orders == null
          ? const LogoLoader()
          : RefreshIndicator(
              onRefresh: _load,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: _list(context, orders, shown),
                  ),
                ),
              ),
            ),
    );
  }

  List<Widget> _list(
    BuildContext context,
    List<Order> orders,
    List<Order> shown,
  ) {
    if (orders.isEmpty && _error != null) {
      return [ErrorState(onRetry: _load, message: _error!)];
    }
    final cart = widget.cart;
    return [
      if (_searching) ...[
        TextField(
          autofocus: true,
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: context.tr('Search vendor, item or order ID'),
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 12),
      ],
      _Summary(orders: orders, selling: _selling),
      if (!_selling && cart != null) ...[
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (cart.catalog case final catalog?) ...[
                Expanded(
                  child: ActionTile(
                    icon: const SvgIcon(SvgIcon.shop),
                    label: context.tr('Market'),
                    selected: true,
                    onTap: () => _push(
                      Theme(
                        data: AppTheme.marketOf(context),
                        child: Scaffold(
                          appBar: AppBar(),
                          body: MarketScreen(repository: catalog, cart: cart),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ListenableBuilder(
                  listenable: cart,
                  builder: (context, _) => ActionTile(
                    icon: const SvgIcon(SvgIcon.cart),
                    label: '${context.tr('Cart')} (${cart.count})',
                    onTap: () => _push(CartScreen(cart: cart)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ActionTile(
                  icon: const SvgIcon('receipt'),
                  label: context.tr('Completed'),
                  onTap: () => setState(() => _filter = _Filter.completed),
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          for (final filter in _Filter.values)
            ChoiceChip(
              showCheckmark: false,
              label: Text(
                '${context.tr(filter.label)} '
                '(${orders.where(filter.matches).length})',
              ),
              selected: _filter == filter,
              onSelected: (_) => setState(() => _filter = filter),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (_error != null) Text(context.tr(_error!)),
      if (shown.isEmpty)
        EmptyState(
          context.tr(orders.isEmpty ? 'No orders yet.' : 'Nothing here yet.'),
          animation: Anim.onTheRoad,
        ),
      for (final order in shown)
        _OrderCard(
          key: ValueKey(order.id),
          order: order,
          selling: _selling,
          busy: _busy,
          // A lone order starts open; several start as a compact list.
          open: _open[order.id] ?? shown.length == 1,
          onToggle: (open) => setState(() => _open[order.id] = open),
          actions: _actions(order),
          onAction: (action) => _set(order, action),
          onReceipt: () => _receipt(order),
          reported: _reported.contains(order.id),
          onReport: () => _report(order),
          delivery: _deliveries[order.id],
          onCancelDelivery: _cancelDelivery,
          onGetDeliverer:
              _campus != null &&
                  order.status == 'accepted' &&
                  !(_deliveries[order.id]?.active ?? false)
              ? () => _push(
                  ChooseDelivererScreen(
                    repository: _campus!,
                    orderId: order.id,
                  ),
                )
              : null,
          onReorder:
              !_selling && cart?.catalog != null && !_isActive(order)
              ? () => _reorder(order)
              : null,
        ),
    ];
  }
}

bool _isActive(Order order) =>
    !const ['delivered', 'cancelled', 'declined'].contains(order.status) ||
    // Delivered but not yet paid for is still open business.
    (order.status == 'delivered' && order.paymentConfirmedAt == null);

enum _Filter {
  all('All'),
  active('Active'),
  completed('Completed'),
  cancelled('Cancelled');

  const _Filter(this.label);

  final String label;

  bool matches(Order order) {
    final stopped = order.status == 'cancelled' || order.status == 'declined';
    return switch (this) {
      all => true,
      active => _isActive(order),
      completed => !stopped && !_isActive(order),
      cancelled => stopped,
    };
  }
}

/// How many orders are moving and how much is still to be settled.
class _Summary extends StatelessWidget {
  const _Summary({required this.orders, required this.selling});

  final List<Order> orders;
  final bool selling;

  @override
  Widget build(BuildContext context) {
    final active = orders.where(_isActive).toList();
    final due = active
        .where((order) => order.paymentConfirmedAt == null)
        .fold(0, (sum, order) => sum + order.total);
    const ink = Color(0xFF0B1F14);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE4F6D4), Color(0xFFC9EBA8)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${active.length} ${context.tr('active orders')}',
                  style: const TextStyle(
                    color: ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${context.tr(selling ? 'To confirm' : 'To pay')}: ₦$due',
                  style: const TextStyle(color: ink, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(
            width: 120,
            child: Motion(Anim.onTheRoad, height: 100, times: 2),
          ),
        ],
      ),
    );
  }
}

/// One order: a short summary that opens to its timeline and details.
class _OrderCard extends StatelessWidget {
  const _OrderCard({
    super.key,
    required this.order,
    required this.selling,
    required this.busy,
    required this.open,
    required this.onToggle,
    required this.actions,
    required this.onAction,
    required this.onReceipt,
    required this.onReorder,
    required this.reported,
    required this.onReport,
    required this.delivery,
    required this.onCancelDelivery,
    required this.onGetDeliverer,
  });

  final OrderDelivery? delivery;
  final ValueChanged<OrderDelivery> onCancelDelivery;
  final VoidCallback? onGetDeliverer;

  final Order order;
  final bool selling;
  final bool busy;
  final bool open;
  final ValueChanged<bool> onToggle;
  final List<(String, String)> actions;
  final ValueChanged<String> onAction;
  final VoidCallback onReceipt;
  final VoidCallback? onReorder;
  final bool reported;
  final VoidCallback onReport;

  static const _stages = ['placed', 'accepted', 'on_the_way', 'delivered'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final stopped = order.status == 'cancelled' || order.status == 'declined';
    final (String status, Color tone) = switch (order.status) {
      'placed' => ('Waiting', const Color(0xFFE08A00)),
      'accepted' => ('Accepted', const Color(0xFF2F80ED)),
      'on_the_way' => ('On the way', const Color(0xFF7C5CFC)),
      'delivered' => ('Delivered', const Color(0xFF1B8A4B)),
      'declined' => ('Declined', const Color(0xFFC0392B)),
      _ => ('Cancelled', const Color(0xFFC0392B)),
    };
    final name = selling ? order.zoneName : order.vendorName;
    final first = order.lines.firstOrNull;
    final summary = first == null
        ? ''
        : '${first.quantity} × ${first.name}'
              '${order.lines.length > 1 ? ' +${order.lines.length - 1}' : ''}';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onToggle(!open),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: tone.withValues(alpha: .15),
                    child: Text(
                      name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: TextStyle(
                        color: tone,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: theme.textTheme.titleMedium),
                        Text(summary, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₦${order.total}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: ShapeDecoration(
                          color: tone.withValues(alpha: .15),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          context.tr(status),
                          style: TextStyle(
                            color: tone,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (!stopped) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var i = 0; i < _stages.length; i++)
                      Expanded(
                        child: Container(
                          height: 5,
                          margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
                          decoration: BoxDecoration(
                            color: i <= _stages.indexOf(order.status)
                                ? tone
                                : colors.outline.withValues(alpha: .4),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (delivery case final delivery?) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.directions_bike_rounded, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${delivery.delivererName} · ₦${delivery.fee}',
                      ),
                    ),
                    StatusPill(delivery.status),
                  ],
                ),
                if (delivery.active)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (delivery.delivererPhone case final phone?)
                        ContactButtons(phone: phone),
                      if (delivery.mine && delivery.status != 'collected')
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => onCancelDelivery(delivery),
                          child: Text(context.tr('Cancel request')),
                        ),
                    ],
                  ),
              ],
              if (open) ..._details(context),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final (action, label) in actions)
                    action == 'cancelled' || action == 'declined'
                        ? OutlinedButton(
                            onPressed: busy ? null : () => onAction(action),
                            child: Text(context.tr(label)),
                          )
                        : FilledButton(
                            onPressed: busy ? null : () => onAction(action),
                            child: Text(context.tr(label)),
                          ),
                  if (onGetDeliverer case final get?)
                    OutlinedButton.icon(
                      onPressed: busy ? null : get,
                      icon: const Icon(
                        Icons.directions_bike_rounded,
                        size: 18,
                      ),
                      label: Text(context.tr('Get a deliverer')),
                    ),
                  if (!stopped)
                    TextButton.icon(
                      onPressed: onReceipt,
                      icon: const SvgIcon('receipt', size: 18),
                      label: Text(context.tr('Receipt')),
                    ),
                  if (onReorder != null)
                    TextButton.icon(
                      onPressed: onReorder,
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: Text(context.tr('Order again')),
                    ),
                  if (!selling && order.vendorWhatsapp != null)
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse('https://wa.me/${order.vendorWhatsapp}'),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const SvgIcon('chat_2', size: 18),
                      label: Text(context.tr('Message vendor')),
                    ),
                  TextButton.icon(
                    onPressed: () => onToggle(!open),
                    icon: Icon(
                      open
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 18,
                    ),
                    label: Text(context.tr(open ? 'Hide' : 'Details')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _details(BuildContext context) {
    final owes =
        !selling &&
        order.status == 'placed' &&
        order.payBefore &&
        order.buyerPaidAt == null &&
        order.payDetails != null;
    return [
      const SizedBox(height: 12),
      for (final line in order.lines)
        Text('${line.quantity} × ${line.name} (₦${line.unitPrice})'),
      Text(
        '${context.tr('Transport')}: ₦${order.deliveryFee} · ${order.zoneName}',
      ),
      if (selling) Text('${order.address} · ${order.phone}'),
      Text(context.tr(order.payBefore ? 'Pay before service' : 'Pay on delivery')),
      if (owes) ...[
        SelectableText(
          '${context.tr('Pay')} ₦${order.total}:\n${order.payDetails}',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: order.payDetails!));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.tr('Copied'))),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(context.tr('Copy payment details')),
          ),
        ),
      ],
      if (order.buyerPaidAt != null &&
          order.paymentConfirmedAt == null &&
          order.status != 'declined')
        Text(
          context.tr(
            selling
                ? 'Student says they paid'
                : 'Waiting for the vendor to confirm',
          ),
        ),
      if (selling && actions.any((a) => a.$1 == 'confirm'))
        Text(
          context.tr(
            'Check your bank before confirming. Do not rely on screenshots.',
          ),
        ),
      if (order.status == 'declined' &&
          (order.buyerPaidAt != null || order.paymentConfirmedAt != null))
        Text(
          context.tr(
            selling
                ? 'Refund the student.'
                : 'Contact the vendor for your refund.',
          ),
        ),
      const SizedBox(height: 12),
      OrderTimeline(order: order),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: reported || busy ? null : onReport,
          icon: const Icon(Icons.flag_outlined, size: 18),
          label: Text(
            context.tr(
              reported
                  ? 'Reported'
                  : selling
                  ? 'Report buyer'
                  : 'Report vendor',
            ),
          ),
        ),
      ),
    ];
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
