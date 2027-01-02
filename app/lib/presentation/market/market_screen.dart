import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../../theme/art.dart';
import '../../theme/photo_avatar.dart';
import '../../theme/svg_icon.dart';
import '../../theme/widgets.dart';
import '../orders/cart_controller.dart';
import '../orders/cart_screen.dart';
import 'market_repository.dart';
import 'share_shop.dart';
import 'shop_link.dart';
import '../../theme/cover.dart';
import '../orders/order_repository.dart';
import '../campus/booking.dart';

part 'vendor_screen.dart';

void _open(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

void _book(BuildContext context, MarketController market, Product product) {
  final campus = market.campus;
  if (campus == null) return;
  _open(context, BookServiceScreen(repository: campus, product: product));
}

class MarketScreen extends StatefulWidget {
  const MarketScreen({
    super.key,
    required this.repository,
    this.cart,
    this.shortcuts,
  });

  /// Links to the student's own orders, bookings and deliveries.
  final Widget? shortcuts;

  final MarketRepository repository;
  final CartController? cart;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  late final MarketController _market = MarketController(widget.repository)
    ..cart = widget.cart;
  String _query = '';
  String? _category;
  bool _cheapestFirst = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await _market.load();
    final shared = ShopLink.pending;
    // Kept for next time if the market did not load.
    if (shared == null || !mounted || _market.failed) return;
    try {
      final vendor = await widget.repository.vendor(shared);
      await ShopLink.clear();
      if (!mounted) return;
      if (vendor == null) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(context.tr('That shop is not open right now.'))),
        );
        return;
      }
      _open(context, VendorScreen(market: _market, vendor: vendor));
    } catch (_) {
      // The link stays, to be tried again.
    }
  }

  @override
  void dispose() {
    _market.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.marketOf(context),
      child: Builder(
        builder: (context) => Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: ListenableBuilder(
            listenable: _market,
            builder: (context, _) => _body(context),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final all = _market.products;
    if (_market.failed) {
      return ErrorState(onRetry: _market.load);
    }
    if (all == null) return const LogoLoader();

    final every = _market.vendors;
    final vendors = [
      ...every.where((v) => _market.mark(v.id).pinned),
      ...every.where((v) => !_market.mark(v.id).pinned),
    ];
    final feed = [
      for (final product in all)
        if (product.inMarket) product,
    ];
    final shown = [
      for (final product in feed)
        if ((_category == null || product.category == _category) &&
            product.name.toLowerCase().contains(_query.toLowerCase()))
          product,
    ];
    if (_cheapestFirst) shown.sort((a, b) => a.finalPrice.compareTo(b.finalPrice));

    return RefreshIndicator(
      onRefresh: _market.load,
      child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('Campus market'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            if (_market.cart case final cart?) CartButton(cart: cart),
            IconButton(
              tooltip: context.tr('Favorites'),
              onPressed: () => _open(context, FavoritesScreen(market: _market)),
              icon: const SvgIcon('star_2'),
            ),
          ],
        ),
        if (widget.shortcuts case final shortcuts?) ...[
          const SizedBox(height: 10),
          shortcuts,
        ],
        const SizedBox(height: 14),
        const _Banner(),
        const SizedBox(height: 16),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: context.tr('Search products'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              tooltip: context.tr('Low price first'),
              isSelected: _cheapestFirst,
              icon: const Icon(Icons.swap_vert_rounded),
              selectedIcon: Icon(
                Icons.swap_vert_circle_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
              onPressed: () =>
                  setState(() => _cheapestFirst = !_cheapestFirst),
            ),
          ),
        ),
        if (vendors.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            context.tr('Shops'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 84,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final vendor in vendors)
                  _ShopBubble(
                    vendor: vendor,
                    pinned: _market.mark(vendor.id).pinned,
                    onTap: () => _open(
                      context,
                      VendorScreen(market: _market, vendor: vendor),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        CategoryBar(
          products: feed,
          selected: _category,
          onSelected: (category) => setState(() => _category = category),
        ),
        const SizedBox(height: 16),
        Text(
          context.tr('Picks from every shop'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        ProductGrid(market: _market, products: shown),
      ],
    ));
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface,
            Theme.of(context).colorScheme.secondaryContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: 6,
            top: 0,
            bottom: 0,
            child: Center(child: Art('basket', height: 96, float: true)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 130, 24),
            child: Text(
              context.tr('Shop from\nyour campus'),
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopBubble extends StatelessWidget {
  const _ShopBubble({
    required this.vendor,
    required this.onTap,
    required this.pinned,
  });

  final bool pinned;

  final Vendor vendor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              PhotoAvatar(
                url: vendor.photoUrl,
                radius: 24,
                child: Text(
                  vendor.name.characters.take(1).toString().toUpperCase(),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                pinned ? '📌 ${vendor.name}' : vendor.name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Category chips with the number of products in each.
class CategoryBar extends StatelessWidget {
  const CategoryBar({
    super.key,
    required this.products,
    required this.selected,
    required this.onSelected,
  });

  final List<Product> products;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{};
    for (final product in products) {
      counts.update(product.category, (n) => n + 1, ifAbsent: () => 1);
    }
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final category in <String?>[null, ...counts.keys.toList()..sort()])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  category == null
                      ? '${context.tr('All')} (${products.length})'
                      : '$category (${counts[category]})',
                ),
                selected: selected == category,
                showCheckmark: false,
                onSelected: (_) => onSelected(category),
              ),
            ),
        ],
      ),
    );
  }
}

class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.market, required this.products});

  final MarketController market;
  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return EmptyState(context.tr('Nothing here yet.'));
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 230,
        mainAxisExtent: 260,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (context, index) {
        final product = products[index];
        // Cards rise in one after another.
        return TweenAnimationBuilder<double>(
          key: ValueKey(product.id),
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 250 + 60 * (index % 6)),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 18 * (1 - value)),
              child: child,
            ),
          ),
          child: _ProductCard(market: market, product: product),
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.market, required this.product});

  final MarketController market;
  final Product product;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () =>
            _open(context, ProductScreen(market: market, product: product)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'product-${product.id}',
                    child: _ProductImage(product),
                  ),
                  if (product.discount > 0)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: const ShapeDecoration(
                          color: AppColors.peach,
                          shape: StadiumBorder(),
                        ),
                        child: Text(
                          '-${product.discount}%',
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: FavoriteButton(market: market, id: product.id),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    product.category,
                    maxLines: 1,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(child: PriceText(product, showPercent: false)),
                      if (product.stock == 0)
                        Text(
                          context.tr('Sold out'),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      else if (product.isService)
                        if (market.campus == null)
                          const SizedBox.shrink()
                        else
                          SizedBox(
                            height: 30,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                minimumSize: const Size(0, 30),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => _book(context, market, product),
                              child: Text(context.tr('Book')),
                            ),
                          )
                      else if (market.cart case final cart?)
                        SizedBox.square(
                          dimension: 30,
                          child: IconButton.filled(
                            tooltip: context.tr('Add to cart'),
                            padding: EdgeInsets.zero,
                            style: IconButton.styleFrom(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                              foregroundColor: Theme.of(
                                context,
                              ).colorScheme.onPrimary,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () {
                              cart.add(product);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.tr('Added to cart')),
                                ),
                              );
                            },
                            icon: const Icon(Icons.add_rounded, size: 18),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage(this.product, {this.iconSize = 52});

  final Product product;
  final double iconSize;

  /// A picture for products without a photo, guessed from the category.
  IconData get _icon {
    final category = product.category.toLowerCase();
    bool has(List<String> words) => words.any(category.contains);
    if (has(['food', 'snack', 'drink'])) return Icons.restaurant_rounded;
    if (has(['electronic', 'phone', 'gadget'])) return Icons.devices_rounded;
    if (has(['book', 'stationery'])) return Icons.menu_book_rounded;
    if (has(['fashion', 'cloth', 'wear'])) return Icons.checkroom_rounded;
    return Icons.shopping_bag_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: .9,
          colors: [
            theme.colorScheme.secondaryContainer,
            theme.cardTheme.color ?? theme.colorScheme.surface,
          ],
        ),
      ),
      child: Center(
        child: Icon(_icon, size: iconSize, color: theme.colorScheme.primary),
      ),
    );
    final address = product.imageUrl;
    if (address == null) return placeholder;
    return Image.network(
      address,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

class CartButton extends StatelessWidget {
  const CartButton({super.key, required this.cart});

  final CartController cart;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) => IconButton(
        tooltip: context.tr('Cart'),
        onPressed: () => _open(context, CartScreen(cart: cart)),
        icon: Badge(
          isLabelVisible: cart.count > 0,
          label: Text('${cart.count}'),
          child: const SvgIcon(SvgIcon.cart, size: 26),
        ),
      ),
    );
  }
}

/// Shows the old price crossed out when the vendor gives a discount.
class PriceText extends StatelessWidget {
  const PriceText(
    this.product, {
    super.key,
    this.size = 14,
    this.showPercent = true,
  });

  final Product product;
  final double size;
  final bool showPercent;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      TextSpan(
        children: [
          TextSpan(
            text: '₦${product.finalPrice}',
            style: TextStyle(fontSize: size, fontWeight: FontWeight.w800),
          ),
          if (product.discount > 0) ...[
            TextSpan(
              text: '  ₦${product.price}',
              style: const TextStyle(
                fontSize: 12,
                decoration: TextDecoration.lineThrough,
              ),
            ),
            if (showPercent)
              TextSpan(
                text: '  -${product.discount}%',
                style: const TextStyle(fontSize: 12, color: AppColors.peach),
              ),
          ],
        ],
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.market, required this.id});

  final MarketController market;
  final String id;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: market,
      builder: (context, _) {
        final favorite = market.favorites.contains(id);
        return IconButton(
          style: IconButton.styleFrom(backgroundColor: Colors.black38),
          tooltip: favorite ? context.tr('Remove favorite') : context.tr('Add favorite'),
          onPressed: () => market.toggle(id),
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: SvgIcon(
              favorite ? 'star' : 'star_2',
              size: 20,
              key: ValueKey(favorite),
              color: favorite ? AppColors.peach : Colors.white,
            ),
          ),
        );
      },
    );
  }
}

class _MarketPage extends StatelessWidget {
  const _MarketPage({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.marketOf(context),
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key, required this.market, required this.product});

  final MarketController market;
  final Product product;

  Future<void> _message() async {
    final text = Uri.encodeComponent(
      'Hello, I saw "${product.name}" on uni+flow. Is it available?',
    );
    await launchUrl(
      Uri.parse('https://wa.me/${product.vendor.whatsapp}?text=$text'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final actions = Row(
        children: [
          if (product.isService && market.campus != null) ...[
            Expanded(
              child: Builder(
                builder: (context) => FilledButton.icon(
                  icon: const Icon(Icons.event_available_rounded, size: 20),
                  onPressed: () => _book(context, market, product),
                  label: Text(context.tr('Book')),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ] else if (market.cart case final cart?
              when product.stock != 0 && !product.isService) ...[
            Expanded(
              child: Builder(
                builder: (context) => FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  icon: const SvgIcon(SvgIcon.cart, size: 20),
                  onPressed: () {
                    cart.add(product);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.tr('Added to cart'))),
                    );
                  },
                  label: Text(context.tr('Add to cart')),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: OutlinedButton(
              onPressed: product.vendor.whatsapp == null ? null : _message,
              child: Text(context.tr('Message vendor')),
            ),
          ),
        ],
      );
    return Theme(
      data: AppTheme.marketOf(context),
      child: Builder(
        builder: (context) => Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            leading: const Padding(
              padding: EdgeInsets.all(6),
              child: CircleAvatar(
                backgroundColor: Colors.black38,
                child: BackButton(color: Colors.white),
              ),
            ),
            actions: [
              if (market.cart case final cart?) CartButton(cart: cart),
              FavoriteButton(market: market, id: product.id),
              const SizedBox(width: 8),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  AspectRatio(
                    aspectRatio: .95,
                    child: Hero(
                      tag: 'product-${product.id}',
                      child: _ProductImage(product),
                    ),
                  ),
                  // The details panel rides up over the photo.
                  Transform.translate(
                    offset: const Offset(0, -32),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(22, 26, 22, 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(32),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            product.name,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            product.category,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          PriceText(product, size: 28),
                          if (product.isService)
                            Text(
                              '${product.duration ?? 60} min · '
                              '${context.tr('Booked for a time')}',
                            ),
                          if (product.stock case final stock?)
                            Text(
                              stock == 0
                                  ? context.tr('Sold out')
                                  : '$stock ${context.tr('left')}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (product.description != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              product.description!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          SoftCard(
                            color: Theme.of(context).cardTheme.color,
                            padding: const EdgeInsets.all(14),
                            onTap: () => _open(
                              context,
                              VendorScreen(
                                market: market,
                                vendor: product.vendor,
                              ),
                            ),
                            child: Row(
                              children: [
                                PhotoAvatar(
                                  url: product.vendor.photoUrl,
                                  radius: 18,
                                  child: const SvgIcon(SvgIcon.shop, size: 18),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    product.vendor.name,
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: actions,
            ),
          ),
        ),
      ),
    );
  }
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, required this.market});

  final MarketController market;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: market,
      builder: (context, _) => _MarketPage(
        title: context.tr('Favorites'),
        children: [
          for (final vendor in market.vendors)
            if (market.mark(vendor.id).favorite)
              MenuTile(
                icon: PhotoAvatar(
                  url: vendor.photoUrl,
                  radius: 18,
                  child: const SvgIcon(SvgIcon.shop, size: 18),
                ),
                label: vendor.name,
                onTap: () => _open(
                  context,
                  VendorScreen(market: market, vendor: vendor),
                ),
              ),
          const SizedBox(height: 8),
          ProductGrid(
            market: market,
            products: [
              for (final product in market.products ?? const <Product>[])
                if (market.favorites.contains(product.id)) product,
            ],
          ),
        ],
      ),
    );
  }
}
