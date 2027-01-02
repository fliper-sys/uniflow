import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../campus/campus_repository.dart';
import '../orders/cart_controller.dart';
import '../profile/avatar_storage.dart';

class Vendor {
  const Vendor({
    required this.id,
    required this.name,
    this.bio,
    this.whatsapp,
    this.photoUrl,
  });

  final String id;
  final String name;
  final String? bio;
  final String? whatsapp;
  final String? photoUrl;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.vendor,
    this.description,
    this.imageUrl,
    this.discount = 0,
    this.stock,
    this.inMarket = true,
    this.isService = false,
    this.duration,
  });

  /// Booked for a time instead of added to a cart.
  final bool isService;

  /// Minutes a service takes.
  final int? duration;

  final String id;
  final String name;
  final String category;
  final int price;
  final Vendor vendor;
  final String? description;
  final String? imageUrl;

  /// Percent off, set by the vendor.
  final int discount;

  /// Units left, or null when the vendor does not count them.
  final int? stock;

  /// False when the vendor keeps it to the shop page.
  final bool inMarket;

  /// Matches the calculation the database makes when an order is placed.
  int get finalPrice => price - (price * discount ~/ 100);
}

/// How one customer has marked a shop.
class ShopMark {
  const ShopMark({this.pinned = false, this.favorite = false});

  /// Pinned shops lead the market.
  final bool pinned;
  final bool favorite;

  ShopMark copyWith({bool? pinned, bool? favorite}) => ShopMark(
    pinned: pinned ?? this.pinned,
    favorite: favorite ?? this.favorite,
  );
}

abstract interface class MarketRepository {
  Future<List<Product>> products();

  /// An open shop, or null if it is closed or does not exist. A shop with
  /// nothing on sale yet is still found.
  Future<Vendor?> vendor(String id);
  Future<Map<String, ShopMark>> shopMarks();
  Future<void> setShopMark(String vendorId, ShopMark mark);
  Future<Set<String>> favoriteIds();
  Future<void> setFavorite(String productId, bool favorite);
}

class SupabaseMarketRepository implements MarketRepository {
  SupabaseMarketRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  @override
  Future<List<Product>> products() async {
    final rows = await _client
        .from('products')
        .select(
          'id, name, description, category, price_naira, image_url, discount_percent, '
          'vendors!inner(id, name, bio, whatsapp)',
        )
        .eq('status', 'active')
        .eq('vendors.status', 'approved')
        .order('created_at', ascending: false);
    // Owners and admins can read hidden shops, so filter them out here.
    final live = (await _client.rpc<List<dynamic>>('live_shop_ids')).toSet();
    final photos = await _shopPhotos();
    final extras = await _extras();
    return [
      for (final row in rows)
        if (live.contains((row['vendors'] as Map<String, dynamic>)['id']))
        Product(
          id: row['id'] as String,
          name: row['name'] as String,
          category: row['category'] as String,
          price: row['price_naira'] as int,
          description: row['description'] as String?,
          imageUrl: row['image_url'] as String?,
          discount: row['discount_percent'] as int? ?? 0,
          stock: extras[row['id']]?['stock'] as int?,
          inMarket: extras[row['id']]?['in_market'] as bool? ?? true,
          isService: extras[row['id']]?['is_service'] as bool? ?? false,
          duration: extras[row['id']]?['duration_minutes'] as int?,
          vendor: _vendor(row['vendors'] as Map<String, dynamic>, photos),
        ),
    ];
  }

  @override
  Future<Vendor?> vendor(String id) async {
    final row = await _client
        .from('vendors')
        .select('id, name, bio, whatsapp')
        .eq('id', id)
        .eq('status', 'approved')
        .maybeSingle();
    if (row == null) return null;
    final live = await _client.rpc<List<dynamic>>('live_shop_ids');
    if (!live.contains(id)) return null;
    return _vendor(row, await _shopPhotos());
  }

  /// Also separate, for databases without quantities or services.
  Future<Map<String, Map<String, dynamic>>> _extras() async {
    for (final columns in const [
      'id, stock, in_market, is_service, duration_minutes',
      'id, stock, in_market',
    ]) {
      try {
        final rows = await _client
            .from('products')
            .select(columns)
            .eq('status', 'active');
        return {for (final row in rows) row['id'] as String: row};
      } catch (_) {
        // Try the older set of columns.
      }
    }
    return const {};
  }

  @override
  Future<Map<String, ShopMark>> shopMarks() async {
    final rows = await _client
        .from('shop_marks')
        .select('vendor_id, pinned, favorite')
        .eq('user_id', _userId);
    return {
      for (final row in rows)
        row['vendor_id'] as String: ShopMark(
          pinned: row['pinned'] as bool,
          favorite: row['favorite'] as bool,
        ),
    };
  }

  @override
  Future<void> setShopMark(String vendorId, ShopMark mark) async {
    await _client.from('shop_marks').upsert({
      'user_id': _userId,
      'vendor_id': vendorId,
      'pinned': mark.pinned,
      'favorite': mark.favorite,
    });
  }

  /// Asked for separately, so the market still loads on a database that does
  /// not have shop photos yet.
  Future<Map<String, String>> _shopPhotos() async {
    try {
      final rows = await _client
          .from('vendors')
          .select('id, photo_path')
          .not('photo_path', 'is', null);
      return {
        for (final row in rows)
          row['id'] as String: avatarUrl(_client, row['photo_path'] as String),
      };
    } catch (_) {
      return const {};
    }
  }

  Vendor _vendor(Map<String, dynamic> row, Map<String, String> photos) => Vendor(
    photoUrl: photos[row['id']],
    id: row['id'] as String,
    name: row['name'] as String,
    bio: row['bio'] as String?,
    whatsapp: row['whatsapp'] as String?,
  );

  @override
  Future<Set<String>> favoriteIds() async {
    final rows = await _client
        .from('favorites')
        .select('product_id')
        .eq('user_id', _userId);
    return {for (final row in rows) row['product_id'] as String};
  }

  @override
  Future<void> setFavorite(String productId, bool favorite) async {
    if (favorite) {
      await _client.from('favorites').upsert({
        'user_id': _userId,
        'product_id': productId,
      });
    } else {
      await _client
          .from('favorites')
          .delete()
          .eq('user_id', _userId)
          .eq('product_id', productId);
    }
  }
}

/// Random order that takes one product from each vendor in turn, so a vendor
/// with many products cannot push the others down.
List<Product> mixByVendor(List<Product> products, [Random? random]) {
  final byVendor = <String, List<Product>>{};
  for (final product in products) {
    byVendor.putIfAbsent(product.vendor.id, () => []).add(product);
  }
  final queues = byVendor.values.toList()..shuffle(random);
  for (final queue in queues) {
    queue.shuffle(random);
  }
  return [
    for (var turn = 0; queues.any((queue) => turn < queue.length); turn++)
      for (final queue in queues)
        if (turn < queue.length) queue[turn],
  ];
}

/// Shared by every marketplace screen so favorites stay in step.
class MarketController extends ChangeNotifier {
  MarketController(this.repository);

  final MarketRepository repository;
  CartController? cart;

  /// Where services are booked.
  CampusRepository? get campus => cart?.campus;

  List<Product>? products;
  Set<String> favorites = {};
  Map<String, ShopMark> marks = {};

  /// Every shop with something listed.
  List<Vendor> get vendors => {
    for (final product in products ?? const <Product>[])
      product.vendor.id: product.vendor,
  }.values.toList();

  ShopMark mark(String vendorId) => marks[vendorId] ?? const ShopMark();

  Future<void> setMark(String vendorId, ShopMark mark) async {
    final before = this.mark(vendorId);
    marks = {...marks, vendorId: mark};
    _notify();
    try {
      await repository.setShopMark(vendorId, mark);
    } catch (_) {
      marks = {...marks, vendorId: before};
      _notify();
    }
  }
  bool failed = false;
  bool _disposed = false;

  Future<void> load() async {
    failed = false;
    _notify();
    try {
      final loaded = await repository.products();
      favorites = await repository.favoriteIds();
      try {
        marks = await repository.shopMarks();
      } catch (_) {
        // The market still works on a database without pins.
      }
      // Reshuffled on each load, then steady while the student browses.
      products = mixByVendor(loaded);
    } catch (_) {
      failed = true;
    }
    _notify();
  }

  Future<void> toggle(String id) async {
    final favorite = !favorites.contains(id);
    void apply(bool value) {
      favorites = {...favorites};
      value ? favorites.add(id) : favorites.remove(id);
      _notify();
    }

    apply(favorite);
    try {
      await repository.setFavorite(id, favorite);
    } catch (_) {
      apply(!favorite);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
