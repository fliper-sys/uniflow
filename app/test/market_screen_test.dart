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
  testWidgets('favorites a product and opens its vendor', (tester) async {
    final repository = _FakeRepository();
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
