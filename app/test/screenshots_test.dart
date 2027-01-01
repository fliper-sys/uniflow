// Renders the main screens to PNGs for design review. Skipped in normal runs:
// SCREENSHOTS=1 flutter test --update-goldens test/screenshots_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/auth/auth_screen.dart';
import 'package:uniflow/presentation/enrolment/enrolment_repository.dart';
import 'package:uniflow/presentation/market/market_repository.dart';
import 'package:uniflow/presentation/market/market_screen.dart';
import 'package:uniflow/presentation/navigation/uniflow_shell.dart';
import 'package:uniflow/presentation/onboarding/onboarding_screen.dart';
import 'package:uniflow/presentation/orders/cart_controller.dart';
import 'package:uniflow/presentation/orders/cart_screen.dart';
import 'package:uniflow/presentation/orders/order_repository.dart';
import 'package:uniflow/presentation/orders/orders_screen.dart';
import 'package:uniflow/presentation/orders/receipt_screen.dart';
import 'package:uniflow/presentation/splash/splash_screen.dart';
import 'package:uniflow/presentation/shop/shop_repository.dart';
import 'package:uniflow/theme/app_theme.dart';
import 'package:uniflow/theme/status_sheet.dart';

class _Market implements MarketRepository {
  static const _food = Vendor(id: 'v1', name: 'Demo Kitchen', whatsapp: '1');
  static const _tech = Vendor(id: 'v2', name: 'Demo Gadgets');

  @override
  Future<List<Product>> products() async => const [
    Product(
      id: 'p1',
      name: 'Small chops',
      category: 'Food',
      price: 1200,
      discount: 10,
      vendor: _food,
      description: 'Sample product for layout review.',
    ),
    Product(
      id: 'p2',
      name: 'Phone charger',
      category: 'Electronics',
      price: 3500,
      vendor: _tech,
    ),
    Product(id: 'p3', name: 'Zobo', category: 'Food', price: 300, vendor: _food),
    Product(
      id: 'p4',
      name: 'Earphones',
      category: 'Electronics',
      price: 2000,
      vendor: _tech,
    ),
  ];

  @override
  Future<Set<String>> favoriteIds() async => {'p1'};

  @override
  Future<void> setFavorite(String productId, bool favorite) async {}
}

class _Orders implements OrderRepository {
  _Orders([this.status = 'accepted']);

  final String status;

  @override
  Future<List<Order>> orders({String? shopId}) async => [
    Order(
      id: 'o1',
      vendorName: 'Demo Kitchen',
      zoneName: 'Within school',
      etaHours: 2,
      deliveryFee: 100,
      itemsTotal: 1080,
      address: 'Hostel A',
      phone: '080',
      status: status,
      placedAt: DateTime(2027, 1, 1, 9),
      acceptedAt: DateTime(2027, 1, 1, 9, 20),
      sentAt: status == 'on_the_way' ? DateTime(2027, 1, 1, 9, 40) : null,
      lines: const [OrderLine('Small chops', 1080, 1)],
      payBefore: true,
      buyerPaidAt: DateTime(2027, 1, 1, 9, 5),
      paymentConfirmedAt: DateTime(2027, 1, 1, 9, 15),
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Shops implements ShopRepository {
  @override
  Future<bool> isAdmin() async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Enrolments implements EnrolmentRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _loadFonts() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('$dir/$name').readAsBytes());
  await (FontLoader('Roboto')
        ..addFont(read('Roboto-Regular.ttf'))
        ..addFont(read('Roboto-Medium.ttf'))
        ..addFont(read('Roboto-Bold.ttf'))
        ..addFont(read('Roboto-Black.ttf')))
      .load();
  await (FontLoader('MaterialIcons')
        ..addFont(read('MaterialIcons-Regular.otf')))
      .load();
}

void main() {
  final skip = Platform.environment['SCREENSHOTS'] != '1';

  // [hold] stops the clock part way, for screens that move on by themselves.
  void shot(
    String name,
    Widget screen, {
    ThemeData? theme,
    String? tap,
    Duration? hold,
  }) {
    testWidgets(name, (tester) async {
      await tester.runAsync(_loadFonts);
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme ?? AppTheme.light,
          home: screen,
        ),
      );
      // Illustrations and animations load from disk in real time.
      Future<void> settle() async {
        await tester.runAsync(() async {
          for (final element in find.byType(Image).evaluate()) {
            await precacheImage((element.widget as Image).image, element);
          }
          await Future<void>.delayed(const Duration(milliseconds: 500));
        });
        await tester.pumpAndSettle();
      }

      if (hold != null) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pump();
        await tester.pump(hold);
      } else {
        await tester.pumpAndSettle();
        await settle();
      }
      if (tap != null) {
        await tester.ensureVisible(find.text(tap).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(tap).first);
        // A sheet still working never settles, so step through it instead.
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        if (!name.endsWith('working')) await settle();
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screenshots/$name.png'),
      );
    }, skip: skip);
  }

  final shell = UniFlowShell(
    email: 'student@example.test',
    onSignOut: () async {},
    onEnableNotifications: () async => false,
  );
  shot('home_light', shell);
  shot('home_dark', shell, theme: AppTheme.dark);
  shot(
    'profile',
    UniFlowShell(
      email: 'student@example.test',
      onSignOut: () async {},
      onEnableNotifications: () async => false,
      orders: _Orders(),
      shops: _Shops(),
      enrolments: _Enrolments(),
    ),
    tap: 'Profile',
  );
  Widget market() => Scaffold(
    body: MarketScreen(repository: _Market(), cart: CartController(_Orders())),
  );
  shot('market', market());
  shot('product', market(), tap: 'Small chops');
  shot('discover', shell, tap: 'Discover');
  shot('onboarding_1', OnboardingScreen(onDone: () {}));
  shot('onboarding_2', OnboardingScreen(onDone: () {}), tap: 'Next');
  shot('orders', OrdersScreen(repository: _Orders()));
  shot('delivery', OrdersScreen(repository: _Orders('on_the_way')));
  shot('welcome', const AuthScreen(backendReady: true));
  shot('empty_cart', CartScreen(cart: CartController(_Orders())));
  shot(
    'splash',
    const SplashScreen(child: SizedBox()),
    hold: const Duration(milliseconds: 2200),
  );
  shot(
    'receipt',
    ReceiptScreen(
      order: Order(
        id: '7f3a9c21-0000-4000-8000-000000000000',
        vendorName: 'Demo Kitchen',
        zoneName: 'Within school',
        etaHours: 2,
        deliveryFee: 100,
        itemsTotal: 1680,
        address: 'Hostel A',
        phone: '080',
        status: 'delivered',
        placedAt: DateTime(2027, 1, 1, 9),
        lines: const [
          OrderLine('Small chops', 1080, 1),
          OrderLine('Zobo', 300, 2),
        ],
        payBefore: true,
        buyerPaidAt: DateTime(2027, 1, 1, 9, 5),
        paymentConfirmedAt: DateTime(2027, 1, 1, 9, 15),
      ),
    ),
  );
  Widget sheet(Future<void> Function() task) => Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: FilledButton(
          onPressed: () => runWithStatus(
            context,
            task: task,
            working: 'Sending your order',
            busy: 'Placing…',
            successTitle: 'Order sent!',
            successMessage: 'The vendor can see it now. You pay them directly.',
            actionLabel: 'Track my order',
          ),
          child: const Text('Go'),
        ),
      ),
    ),
  );
  shot('sheet_working', sheet(() => Completer<void>().future), tap: 'Go');
  shot('sheet_success', sheet(() async {}), tap: 'Go');
  shot('sheet_failure', sheet(() async => throw StateError('no')), tap: 'Go');
  shot('community', shell, tap: 'Community');
  shot('welcome_dark', const AuthScreen(backendReady: true), theme: AppTheme.dark);
}
