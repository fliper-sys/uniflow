import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/cover.dart';
import '../../theme/photo_avatar.dart';
import '../../theme/status_sheet.dart';
import '../../theme/svg_icon.dart';
import '../../theme/widgets.dart';
import '../campus/attention.dart';
import '../campus/booking.dart';
import '../campus/campus_repository.dart';
import '../campus/delivery.dart';
import '../market/share_shop.dart';
import '../orders/order_repository.dart';
import '../orders/orders_screen.dart';
import '../orders/payment_screen.dart';
import '../orders/zones_screen.dart';
import 'shop_repository.dart';
import 'shop_stats_view.dart';

/// An approved vendor's own page: who they are, what they sell, how it is
/// selling and the settings behind it.
class ShopDashboard extends StatefulWidget {
  const ShopDashboard({
    super.key,
    required this.shop,
    required this.products,
    required this.orders,
    required this.busy,
    required this.onRefresh,
    required this.onPhoto,
    required this.onPay,
    required this.onDetails,
    required this.onEdit,
    required this.onStock,
    this.error,
    this.campus,
    this.attention,
  });

  final CampusRepository? campus;
  final AttentionController? attention;

  final Shop shop;
  final List<ShopProduct> products;
  final OrderRepository? orders;
  final bool busy;
  final Future<void> Function() onRefresh;
  final VoidCallback onPhoto;
  final ValueChanged<int> onPay;
  final VoidCallback onDetails;

  /// Null adds a new product.
  final ValueChanged<ShopProduct?> onEdit;
  final void Function(ShopProduct product, int change) onStock;
  final String? error;

  @override
  State<ShopDashboard> createState() => _ShopDashboardState();
}

class _ShopDashboardState extends State<ShopDashboard> {
  int _tab = 0;
  Future<List<DeliveryZone>>? _zones;

  @override
  void initState() {
    super.initState();
    _zones = widget.orders?.zones(widget.shop.id);
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await widget.attention?.refresh();
    if (mounted) {
      setState(() => _zones = widget.orders?.zones(widget.shop.id));
    }
  }

  Future<void> _pickupSpot(CampusRepository campus) async {
    final spot = TextEditingController();
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Pickup spot for deliverers')),
        content: TextField(
          controller: spot,
          maxLength: 120,
          decoration: InputDecoration(
            labelText: context.tr('Where to collect from you'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Save')),
          ),
        ],
      ),
    );
    if (save != true || spot.text.trim().isEmpty || !mounted) return;
    await runWithStatus(
      context,
      working: 'Saving',
      busy: 'Saving…',
      task: () => campus.setPickupSpot(spot.text.trim()),
    );
  }

  void _share() => showShareShop(
    context,
    shopId: widget.shop.id,
    name: widget.shop.name,
    photoUrl: widget.shop.photoUrl,
  );

  @override
  Widget build(BuildContext context) {
    final shop = widget.shop;
    final orders = widget.orders;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _header(context),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.error case final error?) Text(context.tr(error)),
                const SizedBox(height: 16),
                _Tabs(
                  labels: [
                    context.tr('Products'),
                    context.tr('Statistics'),
                    context.tr('Manage'),
                  ],
                  selected: _tab,
                  onSelected: (tab) => setState(() => _tab = tab),
                ),
                const SizedBox(height: 18),
                if (_tab == 0) ..._productsTab(context),
                if (_tab == 1)
                  orders == null
                      ? Text(context.tr('Nothing here yet.'))
                      : ShopStatsView(
                          orders: orders,
                          shopId: shop.id,
                          shopName: shop.name,
                        ),
                if (_tab == 2) ..._manageTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Shows how many orders and bookings are waiting on [child].
  Widget _badged(Widget child) {
    final attention = widget.attention;
    if (attention == null) return child;
    return ListenableBuilder(
      listenable: attention,
      builder: (context, _) =>
          AttentionBadge(count: attention.value.shop, child: child),
    );
  }

  Widget _header(BuildContext context) {
    final shop = widget.shop;
    final theme = Theme.of(context);
    final paid = shop.paidUntil;
    final until = paid ?? shop.trialEndsAt;
    final status = shop.live && until != null
        ? '${context.tr(paid == null ? 'Free until' : 'Paid until')} '
              '${until.day}/${until.month}/${until.year}'
        : context.tr(shop.live ? 'Open' : 'Hidden');
    final orders = widget.orders;
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomCenter,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 62),
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
                child: BrandCover(height: 170, fadeTo: Colors.black54),
              ),
            ),
            Positioned(
              top: 0,
              left: 12,
              right: 12,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      GlassButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: context.tr('Back'),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                      const Spacer(),
                      if (shop.live)
                        GlassButton(
                          icon: Icons.share_rounded,
                          tooltip: context.tr('Share my shop'),
                          onPressed: _share,
                        ),
                      if (orders != null) ...[
                        const SizedBox(width: 6),
                        _badged(
                          GlassButton(
                            icon: Icons.notifications_rounded,
                            tooltip: context.tr('Shop orders'),
                            onPressed: () => _push(
                              OrdersScreen(
                                repository: orders,
                                shopId: shop.id,
                                campus: widget.campus,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 6),
                      GlassButton(
                        icon: Icons.settings_rounded,
                        tooltip: context.tr('Edit shop details'),
                        onPressed: widget.busy ? null : widget.onDetails,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.scaffoldBackgroundColor,
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: .6),
                  width: 2,
                ),
              ),
              child: PhotoAvatar(
                url: shop.photoUrl,
                radius: 56,
                label: context.tr('Change shop photo'),
                onTap: widget.busy ? null : widget.onPhoto,
                child: const SvgIcon(SvgIcon.shop, size: 44),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Text(
                shop.name,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                children: [
                  _Meta(
                    shop.live ? Icons.storefront_rounded : Icons.visibility_off,
                    status,
                    shop.live ? const Color(0xFF6C7BFF) : theme.colorScheme.error,
                  ),
                  if (shop.whatsapp case final number?)
                    _Meta(Icons.chat_rounded, number, const Color(0xFFE9B949)),
                ],
              ),
              if (shop.bio case final bio?) ...[
                const SizedBox(height: 8),
                Text(
                  bio,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _productsTab(BuildContext context) {
    final orders = widget.orders;
    return [
      if (!widget.shop.live)
        Card(
          child: ListTile(
            leading: const Icon(Icons.visibility_off_outlined),
            title: Text(context.tr('Your shop is hidden. Pay to show it again.')),
            onTap: () => setState(() => _tab = 2),
          ),
        ),
      if (orders != null)
        FutureBuilder<List<DeliveryZone>>(
          future: _zones,
          builder: (context, snapshot) => snapshot.data?.isEmpty != true
              ? const SizedBox.shrink()
              : Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: Text(
                      context.tr(
                        'Students cannot order yet. Add a delivery area.',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _push(
                      ZonesScreen(repository: orders, shopId: widget.shop.id),
                    ),
                  ),
                ),
        ),
      FilledButton.icon(
        onPressed: widget.busy ? null : () => widget.onEdit(null),
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('Add product')),
      ),
      const SizedBox(height: 10),
      if (widget.products.isEmpty)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            context.tr('Nothing here yet.'),
            textAlign: TextAlign.center,
          ),
        ),
      for (final product in widget.products)
        _ProductRow(
          product: product,
          busy: widget.busy,
          onEdit: () => widget.onEdit(product),
          onStock: (change) => widget.onStock(product, change),
        ),
    ];
  }

  List<Widget> _manageTab(BuildContext context) {
    final shop = widget.shop;
    final orders = widget.orders;
    return [
      if (orders != null) ...[
        MenuTile(
          icon: const SvgIcon('receipt'),
          label: context.tr('Shop orders'),
          onTap: () => _push(
            OrdersScreen(
              repository: orders,
              shopId: shop.id,
              campus: widget.campus,
            ),
          ),
        ),
        MenuTile(
          icon: const Icon(Icons.local_shipping_outlined),
          label: context.tr('Delivery areas'),
          onTap: () =>
              _push(ZonesScreen(repository: orders, shopId: shop.id)),
        ),
        MenuTile(
          icon: const Icon(Icons.payments_outlined),
          label: context.tr('Payment options'),
          onTap: () =>
              _push(PaymentScreen(repository: orders, shopId: shop.id)),
        ),
      ],
      if (widget.campus case final campus?) ...[
        MenuTile(
          icon: const Icon(Icons.event_note_rounded),
          label: context.tr('Bookings'),
          onTap: () =>
              _push(BookingsScreen(repository: campus, vendorId: shop.id)),
        ),
        MenuTile(
          icon: const Icon(Icons.schedule_rounded),
          label: context.tr('Opening hours'),
          onTap: () => _push(
            OpeningHoursScreen(repository: campus, vendorId: shop.id),
          ),
        ),
        MenuTile(
          icon: const Icon(Icons.pin_drop_outlined),
          label: context.tr('Pickup spot for deliverers'),
          onTap: () => _pickupSpot(campus),
        ),
        MenuTile(
          icon: const Icon(Icons.directions_bike_rounded),
          label: context.tr('Deliveries'),
          onTap: () => _push(DeliverScreen(repository: campus)),
        ),
      ],
      MenuTile(
        icon: const Icon(Icons.edit_outlined),
        label: context.tr('Edit shop details'),
        onTap: widget.onDetails,
      ),
      MenuTile(
        icon: const Icon(Icons.photo_camera_outlined),
        label: context.tr('Change shop photo'),
        onTap: widget.onPhoto,
      ),
      const SizedBox(height: 12),
      Text(
        context.tr('₦300 a month'),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final months in const [1, 6, 12])
            OutlinedButton(
              onPressed: widget.busy ? null : () => widget.onPay(months),
              child: Text(
                '$months ${context.tr(months == 1 ? 'month' : 'months')}'
                ' · ₦${months * 300}',
              ),
            ),
        ],
      ),
      TextButton(
        onPressed: widget.onRefresh,
        child: Text(context.tr('I have paid, refresh')),
      ),
    ];
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text, this.color);

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 5),
      Text(text, style: Theme.of(context).textTheme.bodyMedium),
    ],
  );
}

/// The pill-shaped switch between the three parts of the page.
class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: colors.onSurface.withValues(alpha: .07),
        shape: const StadiumBorder(),
      ),
      child: Row(
        children: [
          for (final (index, label) in labels.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: index == selected,
                child: Material(
                  color: index == selected
                      ? colors.onSurface.withValues(alpha: .18)
                      : Colors.transparent,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onSelected(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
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
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.busy,
    required this.onEdit,
    required this.onStock,
  });

  final ShopProduct product;
  final bool busy;
  final VoidCallback onEdit;
  final ValueChanged<int> onStock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final stock = product.stock;
    final address = product.imageUrl;
    final blank = ColoredBox(
      color: colors.secondaryContainer,
      child: const Icon(Icons.shopping_bag_outlined),
    );
    final notes = [
      if (product.isService)
        '${context.tr('Service')} · ${product.duration ?? 60} min',
      if (!product.published)
        context.tr('Hidden')
      else if (!product.inMarket)
        context.tr('Shop page only'),
      if (stock == 0) context.tr('Sold out'),
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onEdit,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox.square(
                  dimension: 64,
                  child: address == null
                      ? blank
                      : Image.network(
                          address,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => blank,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: theme.textTheme.titleMedium),
                    Text(
                      '₦${product.price} · ${product.category}'
                      '${product.discount > 0 ? ' · -${product.discount}%' : ''}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (notes.isNotEmpty)
                      Text(
                        notes.join(' · '),
                        style: TextStyle(
                          color: stock == 0 ? colors.error : colors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              if (stock != null) ...[
                IconButton(
                  tooltip: context.tr('Less'),
                  visualDensity: VisualDensity.compact,
                  onPressed: busy || stock == 0 ? null : () => onStock(-1),
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Text('$stock', style: theme.textTheme.titleMedium),
                IconButton(
                  tooltip: context.tr('More'),
                  visualDensity: VisualDensity.compact,
                  onPressed: busy ? null : () => onStock(1),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ] else
                const Icon(Icons.edit_outlined, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
