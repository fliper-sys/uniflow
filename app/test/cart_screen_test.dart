import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/market/market_repository.dart';
import 'package:uniflow/presentation/orders/cart_controller.dart';
import 'package:uniflow/presentation/orders/cart_screen.dart';
import 'package:uniflow/presentation/orders/order_repository.dart';

class _FakeRepository implements OrderRepository {
  _FakeRepository([this.mode = 'on_delivery']);

  final String mode;
  Map<String, int>? placed;
  bool? paidBefore;

  @override
  Future<(String, String?)> paymentSettings(String vendorId) async =>
      (mode, null);

  @override
  Future<void> setPayment(String mode, String details) async {}

  @override
  Future<void> markPaid(String orderId) async {}

  @override
  Future<void> confirmPayment(String orderId) async {}

  @override
  Future<List<DeliveryZone>> zones(String vendorId) async => const [
    DeliveryZone(id: 'z1', name: 'Within school', fee: 100, etaHours: 2),
  ];

  @override
  Future<void> place({
    required String zoneId,
    required Map<String, int> quantities,
    required String address,
    required String phone,
    bool payBefore = false,
  }) async {
    paidBefore = payBefore;
    placed = quantities;
  }

  @override
  Future<List<Order>> orders({String? shopId, int limit = 100}) async => const [];

  @override
  Future<void> addZone(String v, String n, int fee, int hours) async {}

  @override
  Future<void> deleteZone(String zoneId) async {}

  @override
  Future<void> setStatus(String orderId, String status) async {}

  @override
  Future<void> report(String orderId, String reason, String details) async {}

  @override
  Future<Set<String>> reportedOrders() async => const {};
}

void main() {
  testWidgets('adds discount and transport to the total', (tester) async {
    final repository = _FakeRepository();
    final cart = CartController(repository)
      ..add(
        const Product(
          id: 'p1',
          name: 'Bag',
          category: 'Fashion',
          price: 1000,
          discount: 10,
          vendor: Vendor(id: 'v1', name: 'Test Shop'),
        ),
      );
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: CartScreen(cart: cart)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delivery area'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Within school').last);
    await tester.pumpAndSettle();
    expect(find.text('Total: ₦1000'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Hostel A');
    await tester.enterText(find.byType(TextField).at(1), '08012345678');
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(repository.placed, {'p1': 1});
    expect(cart.count, 0);
  });

  testWidgets('lets the student choose to pay first', (tester) async {
    final repository = _FakeRepository('both');
    final cart = CartController(repository)
      ..add(
        const Product(
          id: 'p1',
          name: 'Bag',
          category: 'Fashion',
          price: 1000,
          discount: 10,
          vendor: Vendor(id: 'v1', name: 'Test Shop'),
        ),
      );
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: CartScreen(cart: cart)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delivery area'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Within school').last);
    await tester.pumpAndSettle();
    expect(find.text('Total: ₦1000'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Hostel A');
    await tester.enterText(find.byType(TextField).at(1), '08012345678');
    await tester.tap(find.text('Pay before service'));
    await tester.pump();
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(repository.paidBefore, isTrue);
    expect(cart.count, 0);
  });
}
