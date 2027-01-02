import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import 'cart_controller.dart';
import 'order_repository.dart';
import 'orders_screen.dart';
import '../../theme/status_sheet.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, required this.cart});

  final CartController cart;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _address = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _openOrders() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrdersScreen(
          repository: widget.cart.repository,
          cart: widget.cart,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Cart')),
        actions: [
          TextButton(
            onPressed: _openOrders,
            child: Text(context.tr('My orders')),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.cart,
        builder: (context, _) {
          final groups = widget.cart.byVendor;
          if (groups.isEmpty) {
            return Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  context.tr('Your cart is empty.'),
                  action: OutlinedButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: Text(context.tr('Continue shopping')),
                  ),
                ),
              ),
            );
          }
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              // Not lazy, so each vendor keeps its chosen area while scrolling.
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _address,
                      decoration: InputDecoration(
                        labelText: context.tr('Delivery address or hostel'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: context.tr('Phone number'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final entry in groups.entries)
                      _VendorOrder(
                        key: ValueKey(entry.key),
                        cart: widget.cart,
                        vendorId: entry.key,
                        items: entry.value,
                        address: _address,
                        phone: _phone,
                        onPlaced: _openOrders,
                      ),
                    Text(context.tr('You pay the vendor directly.')),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VendorOrder extends StatefulWidget {
  const _VendorOrder({
    super.key,
    required this.cart,
    required this.vendorId,
    required this.items,
    required this.address,
    required this.phone,
    required this.onPlaced,
  });

  final CartController cart;
  final String vendorId;
  final List<CartItem> items;
  final TextEditingController address;
  final TextEditingController phone;
  final VoidCallback onPlaced;

  @override
  State<_VendorOrder> createState() => _VendorOrderState();
}

class _VendorOrderState extends State<_VendorOrder> {
  late Future<List<DeliveryZone>> _zones = widget.cart.repository.zones(
    widget.vendorId,
  );
  late Future<(String, String?)> _payment = widget.cart.repository
      .paymentSettings(widget.vendorId);
  DeliveryZone? _zone;
  String? _mode;
  bool _payBefore = false;
  bool _busy = false;
  String? _error;

  Future<void> _place() async {
    final address = widget.address.text.trim();
    final phone = widget.phone.text.trim();
    if (address.isEmpty || phone.isEmpty) {
      setState(() => _error = 'Enter your address and phone number.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    // This card goes away once its items leave the cart.
    final cart = widget.cart;
    final vendorId = widget.vendorId;
    final onPlaced = widget.onPlaced;
    final zoneId = _zone!.id;
    final quantities = {
      for (final item in widget.items) item.product.id: item.quantity,
    };
    final payBefore = _mode == 'before' || (_mode == 'both' && _payBefore);
    final outcome = await runWithStatus(
      context,
      working: 'Sending your order',
      busy: 'Placing…',
      task: () async {
        await cart.repository.place(
          zoneId: zoneId,
          quantities: quantities,
          address: address,
          phone: phone,
          payBefore: payBefore,
        );
        cart.removeVendor(vendorId);
      },
      successTitle: 'Order sent!',
      successMessage: 'The vendor can see it now. You pay them directly.',
      actionLabel: 'Track my order',
      failure:
          'We could not send the order. An item may have sold out. Check My orders before trying again.',
    );
    if (outcome == StatusOutcome.action) onPlaced();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = widget.items.fold(
      0,
      (sum, item) => sum + item.product.finalPrice * item.quantity,
    );
    final zone = _zone;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.items.first.product.vendor.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final item in widget.items)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.product.name}\n₦${item.product.finalPrice}',
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Less'),
                    onPressed: () => widget.cart.setQuantity(
                      item.product,
                      item.quantity - 1,
                    ),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('${item.quantity}'),
                  IconButton(
                    tooltip: context.tr('More'),
                    onPressed: () => widget.cart.add(item.product),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            FutureBuilder<List<DeliveryZone>>(
              future: _zones,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return TextButton(
                    onPressed: () => setState(() {
                      _zones = widget.cart.repository.zones(widget.vendorId);
                    }),
                    child: Text(context.tr('Try again')),
                  );
                }
                final zones = snapshot.data;
                if (zones == null) return const LinearProgressIndicator();
                if (zones.isEmpty) {
                  return Text(
                    context.tr('This vendor has not set delivery areas yet.'),
                  );
                }
                if (zones.length == 1 && _zone == null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _zone = zones.single);
                  });
                }
                return DropdownButtonFormField<DeliveryZone>(
                  key: ValueKey(_zone?.id),
                  initialValue: zones.contains(_zone) ? _zone : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.tr('Delivery area'),
                  ),
                  items: [
                    for (final option in zones)
                      DropdownMenuItem(
                        value: option,
                        child: Text(
                          '${option.name} · ₦${option.fee} · '
                          '${option.etaHours} ${context.tr('hours')}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _zone = value),
                );
              },
            ),
            const SizedBox(height: 12),
            Text('${context.tr('Items')}: ₦$subtotal'),
            if (zone != null) ...[
              Text('${context.tr('Transport')}: ₦${zone.fee}'),
              Text(
                '${context.tr('Total')}: ₦${subtotal + zone.fee}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
            const SizedBox(height: 8),
            FutureBuilder<(String, String?)>(
              future: _payment,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return TextButton(
                    onPressed: () => setState(() {
                      _payment = widget.cart.repository.paymentSettings(
                        widget.vendorId,
                      );
                    }),
                    child: Text(context.tr('Try again')),
                  );
                }
                final mode = snapshot.data?.$1;
                if (mode == null) return const LinearProgressIndicator();
                // The order button waits for this.
                if (_mode != mode) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _mode = mode);
                  });
                }
                if (mode != 'both') {
                  return Text(
                    context.tr(
                      mode == 'before'
                          ? 'Pay before service'
                          : 'Pay on delivery',
                    ),
                  );
                }
                return Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(context.tr('Pay on delivery')),
                      selected: !_payBefore,
                      onSelected: (_) => setState(() => _payBefore = false),
                    ),
                    ChoiceChip(
                      label: Text(context.tr('Pay before service')),
                      selected: _payBefore,
                      onSelected: (_) => setState(() => _payBefore = true),
                    ),
                  ],
                );
              },
            ),
            if (_error != null) Text(context.tr(_error!)),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy || zone == null || _mode == null ? null : _place,
              child: Text(context.tr('Place order')),
            ),
          ],
        ),
      ),
    );
  }
}
