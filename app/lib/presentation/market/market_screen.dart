import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../orders/cart_controller.dart';
import '../orders/cart_screen.dart';
import 'market_repository.dart';

void _open(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, required this.repository, this.cart});

  final MarketRepository repository;
  final CartController? cart;

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  late final MarketController _market = MarketController(widget.repository)
    ..cart = widget.cart
    ..load();
  String _query = '';
  String? _category;
  bool _cheapestFirst = false;

  @override
  void dispose() {
    _market.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.market,
      child: Builder(
        builder: (context) => Material(
          color: AppColors.night,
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
      return Center(
        child: FilledButton(
          onPressed: _market.load,
          child: Text(context.tr('Try again')),
        ),
      );
    }
    if (all == null) return const Center(child: CircularProgressIndicator());

    final vendors = {
      for (final product in all) product.vendor.id: product.vendor,
    }.values.toList();
    final shown = [
      for (final product in all)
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
              icon: const Icon(Icons.favorite_border_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.moss, AppColors.nightCard],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Text(
            context.tr('Shop from\nyour campus'),
            style: TextStyle(
              color: AppColors.lime,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: context.tr('Search products'),
            prefixIcon: Icon(Icons.search_rounded),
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
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final vendor in vendors)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: const Icon(Icons.storefront_outlined, size: 18),
                      label: Text(vendor.name),
                      onPressed: () => _open(
                        context,
                        VendorScreen(market: _market, vendor: vendor),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          context.tr('Categories'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        CategoryBar(
          products: all,
          selected: _category,
          onSelected: (category) => setState(() => _category = category),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilterChip(
            label: Text(context.tr('Low price first')),
            selected: _cheapestFirst,
            onSelected: (value) => setState(() => _cheapestFirst = value),
          ),
        ),
        const SizedBox(height: 12),
        ProductGrid(market: _market, products: shown),
      ],
    ));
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
      return Padding(
        padding: EdgeInsets.all(32),
        child: Text(context.tr('Nothing here yet.'), textAlign: TextAlign.center),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 230,
        mainAxisExtent: 250,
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
                    child: _ProductImage(product.imageUrl),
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
                    style: const TextStyle(color: AppColors.lime, fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  PriceText(product),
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
  const _ProductImage(this.url);

  final String? url;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: AppColors.moss,
      child: Icon(Icons.shopping_bag_outlined, size: 40, color: AppColors.lime),
    );
    final address = url;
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
          child: const Icon(Icons.shopping_bag_outlined),
        ),
      ),
    );
  }
}

/// Shows the old price crossed out when the vendor gives a discount.
class PriceText extends StatelessWidget {
  const PriceText(this.product, {super.key, this.size = 14});

  final Product product;
  final double size;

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
          tooltip: favorite ? context.tr('Remove favorite') : context.tr('Add favorite'),
          onPressed: () => market.toggle(id),
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              favorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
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
    this.actions,
    this.bottom,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.market,
      child: Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: children,
            ),
          ),
        ),
        bottomNavigationBar: bottom == null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: bottom,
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
      'Hello, I saw "${product.name}" on UniFlow. Is it available?',
    );
    await launchUrl(
      Uri.parse('https://wa.me/${product.vendor.whatsapp}?text=$text'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _MarketPage(
      title: '',
      actions: [
        if (market.cart case final cart?) CartButton(cart: cart),
        FavoriteButton(market: market, id: product.id),
      ],
      bottom: Row(
        children: [
          if (market.cart case final cart?) ...[
            Expanded(
              child: Builder(
                builder: (context) => FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.night,
                  ),
                  onPressed: () {
                    cart.add(product);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.tr('Added to cart'))),
                    );
                  },
                  child: Text(context.tr('Add to cart')),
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
      ),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
            aspectRatio: 1,
            child: Hero(
              tag: 'product-${product.id}',
              child: _ProductImage(product.imageUrl),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  product.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                Text(
                  product.category,
                  style: const TextStyle(color: AppColors.lime),
                ),
                const SizedBox(height: 8),
                PriceText(product, size: 24),
                if (product.description != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    product.description!,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.storefront_outlined, color: AppColors.lime),
          title: Text(
            product.vendor.name,
            style: const TextStyle(color: Colors.white),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _open(
            context,
            VendorScreen(market: market, vendor: product.vendor),
          ),
        ),
      ],
    );
  }
}

class VendorScreen extends StatefulWidget {
  const VendorScreen({super.key, required this.market, required this.vendor});

  final MarketController market;
  final Vendor vendor;

  @override
  State<VendorScreen> createState() => _VendorScreenState();
}

class _VendorScreenState extends State<VendorScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final vendor = widget.vendor;
    final products = [
      for (final product in widget.market.products ?? const <Product>[])
        if (product.vendor.id == vendor.id) product,
    ];
    return _MarketPage(
      title: vendor.name,
      children: [
        const CircleAvatar(
          radius: 36,
          backgroundColor: AppColors.moss,
          child: Icon(Icons.storefront_rounded, color: AppColors.lime),
        ),
        const SizedBox(height: 12),
        if (vendor.bio != null)
          Text(
            vendor.bio!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        const SizedBox(height: 16),
        // Built under the dark market theme, not the caller's theme.
        Builder(
          builder: (context) => CategoryBar(
            products: products,
            selected: _category,
            onSelected: (category) => setState(() => _category = category),
          ),
        ),
        const SizedBox(height: 12),
        ProductGrid(
          market: widget.market,
          products: [
            for (final product in products)
              if (_category == null || product.category == _category) product,
          ],
        ),
      ],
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
