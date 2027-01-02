import 'package:flutter/foundation.dart';

import '../campus/campus_repository.dart';
import '../market/market_repository.dart';
import 'order_repository.dart';

class CartItem {
  CartItem(this.product, this.quantity);

  final Product product;
  int quantity;
}

/// Kept while the app is open. Each vendor in the cart is ordered separately.
class CartController extends ChangeNotifier {
  CartController(this.repository, {this.catalog});

  final OrderRepository repository;

  /// Where "order again" looks up what is still on sale.
  final MarketRepository? catalog;
  final _items = <String, CartItem>{};

  /// Bookings and deliveries, which go hand in hand with shopping.
  CampusRepository? campus;

  /// Called when the student looks at their orders.
  VoidCallback? onSawOrders;

  List<CartItem> get items => _items.values.toList();

  int get count => _items.values.fold(0, (sum, item) => sum + item.quantity);

  Map<String, List<CartItem>> get byVendor {
    final groups = <String, List<CartItem>>{};
    for (final item in _items.values) {
      groups.putIfAbsent(item.product.vendor.id, () => []).add(item);
    }
    return groups;
  }

  void add(Product product) => setQuantity(
    product,
    (_items[product.id]?.quantity ?? 0) + 1,
  );

  void setQuantity(Product product, int quantity) {
    // Services are booked, not ordered.
    final most = product.isService ? 0 : (product.stock ?? 50).clamp(0, 50);
    if (quantity <= 0 || most == 0) {
      _items.remove(product.id);
    } else {
      _items[product.id] = CartItem(product, quantity.clamp(1, most));
    }
    notifyListeners();
  }

  void removeVendor(String vendorId) {
    _items.removeWhere((_, item) => item.product.vendor.id == vendorId);
    notifyListeners();
  }
}
