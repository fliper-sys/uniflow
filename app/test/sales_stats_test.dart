import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/market/market_repository.dart';
import 'package:uniflow/presentation/orders/cart_controller.dart';
import 'package:uniflow/presentation/orders/order_repository.dart';
import 'package:uniflow/presentation/shop/sales_stats.dart';

class _Orders implements OrderRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Order _order(
  DateTime placed,
  String status, {
  bool paid = false,
  int quantity = 1,
}) => Order(
  id: 'o',
  vendorName: 'V',
  zoneName: 'Z',
  etaHours: 1,
  deliveryFee: 100,
  itemsTotal: 500 * quantity,
  address: 'A',
  phone: '080',
  status: status,
  placedAt: placed,
  paymentConfirmedAt: paid ? placed : null,
  lines: [OrderLine('Zobo', 500, quantity)],
);

void main() {
  // A Saturday.
  final now = DateTime(2027, 1, 2, 12);

  test('counts only confirmed money that was not refunded', () {
    final stats = SalesStats(
      [
        _order(DateTime(2027, 1, 2, 9), 'delivered', paid: true, quantity: 2),
        _order(DateTime(2027, 1, 1, 9), 'placed'),
        _order(DateTime(2027, 1, 1, 10), 'declined', paid: true),
        _order(DateTime(2026, 11, 1), 'delivered', paid: true),
      ],
      now: now,
      days: 30,
    );

    expect(stats.count, 3);
    expect(stats.revenue, 1100);
    expect(stats.awaiting, 600);
    expect(stats.completion, .5);
    expect(stats.units['Zobo'], (2, 1000));
    // Newest day last; the declined order is left out of the trend.
    expect(stats.daily.last, 1);
    expect(stats.daily[54], 1);
    expect(stats.report('Shop', 'Last 30 days'), contains('₦1100'));
  });

  test('an empty shop has nothing to show', () {
    final stats = SalesStats(const [], now: now);

    expect(stats.revenue, 0);
    expect(stats.completion, 0);
    expect(stats.bestWeekday, isNull);
    expect(stats.top, isEmpty);
  });

  test('the cart never holds more than is in stock', () {
    const vendor = Vendor(id: 'v', name: 'V');
    const few = Product(
      id: 'p',
      name: 'Few',
      category: 'Food',
      price: 100,
      vendor: vendor,
      stock: 2,
    );
    const gone = Product(
      id: 'g',
      name: 'Gone',
      category: 'Food',
      price: 100,
      vendor: vendor,
      stock: 0,
    );
    final cart = CartController(_Orders())
      ..add(few)
      ..add(few)
      ..add(few)
      ..add(gone);

    expect(cart.count, 2);
  });
}
