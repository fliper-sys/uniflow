import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:uniflow/presentation/market/market_repository.dart';
import 'package:uniflow/presentation/market/market_screen.dart';
import 'package:uniflow/presentation/market/shop_link.dart';

class _FakeRepository implements MarketRepository {
  final favorites = <String>{};

  @override
  Future<List<Product>> products() async => const [
    Product(
      id: 'p1',
      name: 'Test Notebook',
      category: 'Books',
      price: 500,
      vendor: Vendor(id: 'v1', name: 'Test Shop'),
    ),
  ];

  @override
  Future<Map<String, ShopMark>> shopMarks() async => const {};

  @override
  Future<void> setShopMark(String vendorId, ShopMark mark) async {}

  @override
  Future<Vendor?> vendor(String id) async =>
      id == 'v9' ? const Vendor(id: 'v9', name: 'Shared Shop') : null;

  @override
  Future<Set<String>> favoriteIds() async => {...favorites};

  @override
  Future<void> setFavorite(String productId, bool favorite) async {
    favorite ? favorites.add(productId) : favorites.remove(productId);
  }
}

void main() {
  test('every vendor appears before any vendor repeats', () {
    Product product(String id, String vendor) => Product(
      id: id,
      name: id,
      category: 'Books',
      price: 100,
      vendor: Vendor(id: vendor, name: vendor),
    );
    final mixed = mixByVendor([
      for (var i = 0; i < 5; i++) product('big$i', 'big'),
      product('b', 'small'),
      product('c', 'tiny'),
    ]);

    expect(mixed, hasLength(7));
    expect(mixed.take(3).map((p) => p.vendor.id).toSet(), {
      'big',
      'small',
      'tiny',
    });
  });

  testWidgets('opens the shop a link asked for', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await ShopLink.load(Uri.parse('https://example.test/?shop=not-a-shop'));
    expect(ShopLink.pending, isNull);
    // A shop with nothing on sale still opens.
    ShopLink.pending = 'v9';
    await tester.pumpWidget(
      MaterialApp(home: MarketScreen(repository: _FakeRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shared Shop'), findsWidgets);
    expect(find.byTooltip('Share shop'), findsOneWidget);
    expect(ShopLink.pending, isNull);
  });

  testWidgets('favorites a product and opens its vendor', (tester) async {
    final repository = _FakeRepository();
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: MarketScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add favorite'));
    await tester.pumpAndSettle();
    expect(repository.favorites, {'p1'});

    await tester.tap(find.text('Test Notebook'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Test Shop'), 200);
    await tester.tap(find.text('Test Shop'));
    await tester.pumpAndSettle();

    expect(find.text('Test Notebook'), findsOneWidget);
  });
}
