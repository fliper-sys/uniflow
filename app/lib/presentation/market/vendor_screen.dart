part of 'market_screen.dart';

const _wine = Color(0xFF17352A);

/// A shop as customers see it: a cover, a card about the shop, then what it
/// sells.
class VendorScreen extends StatefulWidget {
  const VendorScreen({super.key, required this.market, required this.vendor});

  final MarketController market;
  final Vendor vendor;

  @override
  State<VendorScreen> createState() => _VendorScreenState();
}

class _VendorScreenState extends State<VendorScreen> {
  String? _category;
  String _query = '';
  bool _searching = false;
  Future<List<DeliveryZone>>? _zones;

  @override
  void initState() {
    super.initState();
    _zones = _loadZones();
  }

  Future<List<DeliveryZone>> _loadZones() async {
    try {
      return await widget.market.cart?.repository.zones(widget.vendor.id) ??
          const [];
    } catch (_) {
      // Delivery is a detail here; the page works without it.
      return const [];
    }
  }

  Future<void> _message() => launchUrl(
    Uri.https('wa.me', '/${widget.vendor.whatsapp}', {
      'text': 'Hello, I saw your shop on uni+flow.',
    }),
    mode: LaunchMode.externalApplication,
  );

  @override
  Widget build(BuildContext context) {
    final vendor = widget.vendor;
    return Theme(
      data: AppTheme.marketOf(context),
      child: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListenableBuilder(
                listenable: widget.market,
                builder: (context, _) {
                  final all = [
                    for (final product
                        in widget.market.products ?? const <Product>[])
                      if (product.vendor.id == vendor.id) product,
                  ];
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 32),
                    children: [
                      Stack(
                        children: [
                          _cover(context),
                          Padding(
                            padding: const EdgeInsets.only(top: 240),
                            child: _about(context, all),
                          ),
                        ],
                      ),
                      ..._catalogue(context, all),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cover(BuildContext context) {
    final vendor = widget.vendor;
    final mark = widget.market.mark(vendor.id);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: BrandCover(
        height: 320,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Column(
              children: [
                Row(
                  children: [
                    GlassButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: context.tr('Back'),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    GlassButton(
                      icon: Icons.share_rounded,
                      tooltip: context.tr('Share shop'),
                      onPressed: () => showShareShop(
                        context,
                        shopId: vendor.id,
                        name: vendor.name,
                        photoUrl: vendor.photoUrl,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GlassButton(
                      icon: mark.favorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      tooltip: context.tr('Favorite shop'),
                      selected: mark.favorite,
                      onPressed: () => widget.market.setMark(
                        vendor.id,
                        mark.copyWith(favorite: !mark.favorite),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 58),
                Text(
                  vendor.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: displayFont,
                    fontWeight: FontWeight.w600,
                    fontSize: 36,
                    height: 1.15,
                    color: Colors.white,
                    shadows: [Shadow(blurRadius: 18)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The pale card that rides over the cover.
  Widget _about(BuildContext context, List<Product> products) {
    final vendor = widget.vendor;
    const ink = Color(0xFF16211B);
    const soft = Color(0xFF6B746E);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EAE6),
        borderRadius: BorderRadius.circular(44),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 24)],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFBFC6C0),
              borderRadius: BorderRadius.circular(38),
            ),
            child: Row(
              children: [
                PhotoAvatar(
                  url: vendor.photoUrl,
                  radius: 50,
                  background: _wine,
                  child: const SvgIcon(
                    SvgIcon.shop,
                    size: 38,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 3,
                        ),
                        decoration: const ShapeDecoration(
                          color: Colors.white,
                          shape: StadiumBorder(),
                        ),
                        child: Text(
                          context.tr('Open'),
                          style: const TextStyle(
                            color: ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        vendor.bio ?? context.tr('Campus shop'),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${products.length} ${context.tr('items')}',
                        style: const TextStyle(color: ink, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('On sale'),
                          style: const TextStyle(color: soft, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        _Thumbs(products),
                      ],
                    ),
                  ),
                  const VerticalDivider(color: Color(0xFFBFC6C0), width: 24),
                  Expanded(
                    child: FutureBuilder<List<DeliveryZone>>(
                      future: _zones,
                      builder: (context, snapshot) {
                        final zones = snapshot.data ?? const <DeliveryZone>[];
                        // Cheapest first, as the repository returns them.
                        final zone = zones.firstOrNull;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('Delivery from'),
                              style: const TextStyle(color: soft, fontSize: 12),
                            ),
                            Text(
                              zone == null ? '—' : '₦${zone.fee}',
                              style: const TextStyle(
                                color: ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (zone != null)
                              Text(
                                '${zone.name} · ${zone.etaHours} '
                                '${context.tr('hours')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: ink,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (vendor.whatsapp != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF111111),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _message,
                  child: Text(context.tr('Message vendor')),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              context.tr('You pay the vendor directly. Orders are tracked here.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: soft, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _catalogue(BuildContext context, List<Product> all) {
    final theme = Theme.of(context);
    final vendor = widget.vendor;
    final mark = widget.market.mark(vendor.id);
    final query = _query.trim().toLowerCase();
    final shown = [
      for (final product in all)
        if ((_category == null || product.category == _category) &&
            product.name.toLowerCase().contains(query))
          product,
    ];
    final categories = {for (final product in all) product.category}.toList()
      ..sort();
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 14, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('Products'),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontFamily: displayFont,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    context.tr('Fresh from this shop'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: context.tr('Search'),
              onPressed: () => setState(() {
                _searching = !_searching;
                _query = '';
              }),
              icon: Icon(
                _searching ? Icons.close_rounded : Icons.search_rounded,
              ),
            ),
            if (widget.market.cart case final cart?) CartButton(cart: cart),
          ],
        ),
      ),
      if (_searching)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: TextField(
            autofocus: true,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: context.tr('Search products'),
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
        ),
      if (categories.length > 1)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              for (final category in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InputChip(
                    label: Text(category),
                    selected: _category == category,
                    showCheckmark: false,
                    onPressed: () => setState(
                      () => _category = _category == category ? null : category,
                    ),
                    onDeleted: _category == category
                        ? () => setState(() => _category = null)
                        : null,
                  ),
                ),
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: GridView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 260,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          children: [
            _PinTile(
              vendor: vendor,
              pinned: mark.pinned,
              onPin: () => widget.market.setMark(
                vendor.id,
                mark.copyWith(pinned: !mark.pinned),
              ),
            ),
            for (final product in shown)
              _PhotoTile(market: widget.market, product: product),
          ],
        ),
      ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            context.tr('Nothing here yet.'),
            textAlign: TextAlign.center,
          ),
        ),
    ];
  }
}

/// Overlapping pictures of a few products.
class _Thumbs extends StatelessWidget {
  const _Thumbs(this.products);

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final shown = products.take(4).toList();
    return Row(
      children: [
        SizedBox(
          width: shown.isEmpty ? 0 : 28 + 18.0 * (shown.length - 1),
          height: 28,
          child: Stack(
            children: [
              for (final (index, product) in shown.indexed)
                Positioned(
                  left: 18.0 * index,
                  child: Container(
                    width: 28,
                    height: 28,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: _ProductImage(product, iconSize: 14),
                  ),
                ),
            ],
          ),
        ),
        if (products.length > shown.length)
          Flexible(
            child: Text(
              '  +${products.length - shown.length}',
              style: const TextStyle(color: Color(0xFF16211B), fontSize: 11),
            ),
          ),
      ],
    );
  }
}

/// The first tile of the grid: the shop itself, to pin to the top of the market.
class _PinTile extends StatelessWidget {
  const _PinTile({
    required this.vendor,
    required this.pinned,
    required this.onPin,
  });

  final Vendor vendor;
  final bool pinned;
  final VoidCallback onPin;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _wine,
      borderRadius: BorderRadius.circular(26),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PhotoAvatar(
          url: vendor.photoUrl,
          radius: 30,
          background: Colors.white24,
          child: const SvgIcon(SvgIcon.shop, size: 26, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(
          vendor.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: pinned ? Colors.white : Colors.black,
            foregroundColor: pinned ? Colors.black : Colors.white,
            side: const BorderSide(color: Colors.white54),
            minimumSize: const Size(90, 36),
          ),
          onPressed: onPin,
          icon: Icon(
            pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
            size: 15,
          ),
          label: Text(context.tr(pinned ? 'Pinned' : 'Pin')),
        ),
      ],
    ),
  );
}

/// A product as a picture, with a heart, a plus and its price.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.market, required this.product});

  final MarketController market;
  final Product product;

  @override
  Widget build(BuildContext context) {
    final soldOut = product.stock == 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _ProductImage(product),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _open(
                context,
                ProductScreen(market: market, product: product),
              ),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: FavoriteButton(market: market, id: product.id),
          ),
          Positioned(
            left: 12,
            right: 52,
            bottom: 10,
            child: IgnorePointer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    soldOut
                        ? context.tr('Sold out')
                        : '₦${product.finalPrice}'
                              '${product.discount > 0 ? '  -${product.discount}%' : ''}'
                              '${product.stock == null ? '' : ' · ${product.stock} ${context.tr('left')}'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          if (product.isService && market.campus != null)
            Positioned(
              right: 6,
              bottom: 6,
              child: GlassButton(
                icon: Icons.event_available_rounded,
                tooltip: context.tr('Book'),
                onPressed: () => _book(context, market, product),
              ),
            )
          else if (market.cart case final cart?
              when !soldOut && !product.isService)
            Positioned(
              right: 6,
              bottom: 6,
              child: GlassButton(
                icon: Icons.add_rounded,
                tooltip: context.tr('Add to cart'),
                onPressed: () {
                  cart.add(product);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.tr('Added to cart'))),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
