import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/market/market_repository.dart';
import 'package:uniflow/presentation/market/market_screen.dart';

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
