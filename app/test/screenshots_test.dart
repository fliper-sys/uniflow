// Renders the main screens to PNGs for design review. Skipped in normal runs:
// SCREENSHOTS=1 flutter test --update-goldens test/screenshots_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:uniflow/presentation/auth/auth_screen.dart';
import 'package:uniflow/presentation/campus/booking.dart';
import 'package:uniflow/presentation/campus/campus_repository.dart';
import 'package:uniflow/presentation/campus/delivery.dart';
import 'package:uniflow/presentation/career/career_screen.dart';
import 'package:uniflow/presentation/career/job_forms.dart';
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
import 'package:uniflow/presentation/airtime/airtime_screen.dart';
import 'package:uniflow/presentation/enrolment/catalogue_repository.dart';
import 'package:uniflow/presentation/enrolment/catalogue_screen.dart';
import 'package:uniflow/presentation/enrolment/enrolment_screen.dart';
import 'package:uniflow/presentation/enrolment/review_repository.dart';
import 'package:uniflow/presentation/enrolment/review_screen.dart';
import 'package:uniflow/presentation/orders/payment_screen.dart';
import 'package:uniflow/presentation/orders/zones_screen.dart';
import 'package:uniflow/presentation/papers/papers_repository.dart';
import 'package:uniflow/presentation/papers/papers_screen.dart';
import 'package:uniflow/presentation/shop/reports_screen.dart';
import 'package:uniflow/presentation/shop/shop_screen.dart';
import 'package:uniflow/presentation/subscription/subscription_repository.dart';
import 'package:uniflow/presentation/subscription/subscription_screen.dart';
import 'package:uniflow/presentation/tools/focus_screen.dart';
import 'package:uniflow/presentation/tools/gpa_screen.dart';
import 'package:uniflow/presentation/tools/planner_screen.dart';
import 'package:uniflow/presentation/unibot/unibot_repository.dart';
import 'package:uniflow/presentation/unibot/unibot_screen.dart';

import 'campus_fake.dart';

class _Market implements MarketRepository {
  @override
  Future<Map<String, ShopMark>> shopMarks() async => const {
    'v1': ShopMark(pinned: true),
  };

  @override
  Future<void> setShopMark(String vendorId, ShopMark mark) async {}

  @override
  Future<Vendor?> vendor(String id) async => _food;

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
      stock: 0,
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
  Future<List<Order>> orders({String? shopId, int limit = 100}) async => [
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

class _Broken implements MarketRepository, PapersRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<Never>.error(StateError('offline'));

  @override
  Future<List<Product>> products() async => throw StateError('offline');

  @override
  Future<List<PastPaper>> papers() async => throw StateError('offline');
}

class _NoOrders extends _Orders {
  @override
  Future<List<Order>> orders({String? shopId, int limit = 100}) async => const [];
}

class _ManyOrders extends _Orders {
  Order _order(
    String id,
    String vendor,
    String status, {
    bool paid = false,
    bool before = false,
  }) => Order(
    id: id,
    vendorName: vendor,
    zoneName: 'Within school',
    etaHours: 2,
    deliveryFee: 100,
    itemsTotal: 900,
    address: 'Hostel A',
    phone: '080',
    status: status,
    placedAt: DateTime(2027, 1, 1, 9),
    acceptedAt: status == 'placed' ? null : DateTime(2027, 1, 1, 9, 20),
    closedAt: status == 'delivered' ? DateTime(2027, 1, 1, 11) : null,
    payBefore: before,
    paymentConfirmedAt: paid ? DateTime(2027, 1, 1, 11, 5) : null,
    lines: const [OrderLine('Zobo', 300, 3, 'p3')],
  );

  @override
  Future<List<Order>> orders({String? shopId, int limit = 100}) async => [
    _order('a1b2c3d4', 'Demo Kitchen', 'placed', before: true),
    _order('b2c3d4e5', 'Demo Gadgets', 'on_the_way'),
    _order('c3d4e5f6', 'Demo Books', 'delivered', paid: true),
    _order('d4e5f6a7', 'Demo Kitchen', 'cancelled'),
  ];

  @override
  Future<List<DeliveryZone>> zones(String vendorId) async => const [
    DeliveryZone(id: 'z1', name: 'Within school', fee: 100, etaHours: 2),
  ];

  @override
  Future<(String, String?)> paymentSettings(String vendorId) async =>
      ('both', 'Demo Bank · 0000000000 · Demo Kitchen');
}

class _Shop extends _Shops {
  _Shop(this.status);

  /// null means the student has not applied.
  final String? status;

  @override
  Future<Shop?> myShop() async => status == null
      ? null
      : Shop(
          id: 'v1',
          name: 'Demo Kitchen',
          status: status!,
          live: status == 'approved',
          trialEndsAt: DateTime(2027, 1, 15),
        );

  @override
  Future<List<Option>> institutions() async => const [
    Option('i1', 'Demo institution'),
  ];

  @override
  Future<List<ShopProduct>> products(String shopId) async => const [
    ShopProduct(
      id: 'p1',
      name: 'Small chops',
      category: 'Food',
      price: 1200,
      stock: 12,
    ),
    ShopProduct(
      id: 'p3',
      name: 'Zobo',
      category: 'Food',
      price: 300,
      stock: 0,
      inMarket: false,
    ),
  ];

  @override
  Future<List<Shop>> pendingShops() async => const [
    Shop(
      id: 'v3',
      name: 'Demo Tailor',
      status: 'pending',
      bio: 'Sewing',
      applicant: Applicant(
        fullName: 'Demo Student',
        studentNumber: 'DEMO/001',
        department: 'Demo department',
        level: 'ND1',
      ),
    ),
    Shop(id: 'v4', name: 'Demo Prints', status: 'pending'),
  ];

  @override
  Future<List<Report>> openReports() async => [
    Report(
      id: 'r1',
      orderId: 'a1b2c3d4',
      aboutVendor: true,
      reason: 'Did not deliver',
      details: 'Paid, but nothing arrived.',
      createdAt: DateTime(2027, 1, 1, 12),
      vendorName: 'Demo Kitchen',
      buyerName: 'Demo Student',
      buyerPhone: '080',
      reporterName: 'Demo Student',
    ),
  ];
}

class _Papers implements PapersRepository {
  _Papers([this.empty = false]);

  final bool empty;

  @override
  Future<List<PastPaper>> papers() async => empty
      ? const []
      : const [
          PastPaper(
            id: 'q1',
            courseCode: 'DEM 101',
            courseTitle: 'Sample course',
            year: 2025,
            hasText: true,
          ),
        ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Subscription implements SubscriptionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Enrolment extends _Enrolments {
  _Enrolment({this.current, this.published = true});

  final Enrolment? current;
  final bool published;

  @override
  Future<Enrolment?> currentEnrolment() async => current;

  @override
  Future<List<Option>> institutions() async => const [
    Option('i1', 'Demo institution'),
  ];

  @override
  Future<Catalogue> catalogue(String institutionId) async => Catalogue(
    departments: const [],
    programmes: published ? const [Programme('p1', 'Sample programme')] : const [],
  );
}

class _Review implements ReviewRepository {
  @override
  Future<bool> isAdmin() async => true;

  @override
  Future<List<PendingRequest>> pending() async => const [
    PendingRequest(
      id: 'r1',
      studentName: 'Demo Student',
      programmeName: 'Sample programme',
    ),
  ];

  @override
  Future<void> review(String id, {required bool approve}) async {}
}

class _Catalogue implements CatalogueRepository {
  @override
  Future<AdminCatalogue> load(String institutionId) async =>
      const AdminCatalogue(
        categories: [Option('c1', 'Diploma')],
        departments: [Option('d1', 'Sample department')],
        programmes: [],
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Bot implements UniBotRepository {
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
  await (FontLoader('Playfair')..addFont(
        File('assets/fonts/PlayfairDisplay-SemiBold.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      ))
      .load();
  await (FontLoader('MaterialIcons')
        ..addFont(read('MaterialIcons-Regular.otf')))
      .load();
}

final _unpaid = Order(
  id: '1a2b3c4d',
  vendorName: 'Demo Kitchen',
  zoneName: 'Within school',
  etaHours: 2,
  deliveryFee: 100,
  itemsTotal: 900,
  address: 'Hostel A',
  phone: '080',
  status: 'placed',
  placedAt: DateTime(2027, 1, 1, 9),
  lines: const [OrderLine('Zobo', 300, 3)],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final skip = Platform.environment['SCREENSHOTS'] != '1';

  // [hold] stops the clock part way, for screens that move on by themselves.
  void shot(
    String name,
    Widget screen, {
    ThemeData? theme,
    String? tap,
    Duration? hold,
    int times = 1,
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
        for (var n = 0; n < times; n++) {
          var target = find.text(tap);
          if (target.evaluate().isEmpty) target = find.byTooltip(tap);
          await tester.ensureVisible(target.first);
          await tester.pumpAndSettle();
          await tester.tap(target.first);
          // A sheet still working never settles, so step through it instead.
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          if (!name.endsWith('working')) await settle();
        }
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
      market: _Market(),
    ),
    tap: 'Profile',
  );
  shot(
    'profile_dark',
    UniFlowShell(
      email: 'student@example.test',
      onSignOut: () async {},
      onEnableNotifications: () async => false,
      orders: _ManyOrders(),
      shops: _Shops(),
      market: _Market(),
    ),
    theme: AppTheme.dark,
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
  shot('market_tab', shell, tap: 'Market');
  shot('community', shell, tap: 'UniConnect');
  shot('welcome_dark', const AuthScreen(backendReady: true), theme: AppTheme.dark);

  CartController fullCart() {
    final cart = CartController(_ManyOrders(), catalog: _Market());
    cart.add(
      const Product(
        id: 'p1',
        name: 'Small chops',
        category: 'Food',
        price: 1200,
        discount: 10,
        vendor: Vendor(id: 'v1', name: 'Demo Kitchen'),
      ),
    );
    return cart;
  }

  Widget page(Widget body) => Scaffold(appBar: AppBar(), body: body);
  Widget productPages() => MarketScreen(
    repository: _Market(),
    cart: CartController(_Orders()),
  );

  shot('onboarding_3', OnboardingScreen(onDone: () {}), tap: 'Next', times: 2);
  shot('sign_up', const AuthScreen(backendReady: true),
      tap: 'New to uni+flow? Create an account');
  shot('discover_dark', shell, theme: AppTheme.dark, tap: 'Discover');
  shot('market_dark', page(MarketScreen(repository: _Market())),
      theme: AppTheme.dark);
  shot('cart', CartScreen(cart: fullCart()));
  shot('cart_dropdown', CartScreen(cart: fullCart()), tap: 'Delivery area');
  shot('orders_many', OrdersScreen(repository: _ManyOrders(), cart: fullCart()));
  shot('orders_many_dark',
      OrdersScreen(repository: _ManyOrders(), cart: fullCart()),
      theme: AppTheme.dark);
  shot('orders_empty',
      OrdersScreen(repository: _NoOrders(), cart: CartController(_NoOrders())));
  shot('order_collapsed', OrdersScreen(repository: _Orders()), tap: 'Hide');
  shot('shop_orders', OrdersScreen(repository: _ManyOrders(), shopId: 'v1'));
  shot('receipt_unpaid',
      ReceiptScreen(order: _unpaid), theme: AppTheme.dark);
  shot('market_error', page(MarketScreen(repository: _Broken())));
  shot('favorites', productPages(), tap: 'Favorites');
  shot('shop_apply', MyShopScreen(repository: _Shop(null)));
  shot('shop_pending', MyShopScreen(repository: _Shop('pending')));
  Widget myShop() =>
      MyShopScreen(repository: _Shop('approved'), orders: _ManyOrders());
  shot('shop_open', myShop());
  shot('shop_open_dark', myShop(), theme: AppTheme.dark);
  shot('shop_statistics', myShop(), tap: 'Statistics', theme: AppTheme.dark);
  shot('shop_statistics_light', myShop(), tap: 'Statistics');
  shot('shop_manage', myShop(), tap: 'Manage');
  shot('product_editor', myShop(), tap: 'Small chops');
  shot('vendor_page', market(), tap: '📌 Demo Kitchen');
  shot('vendor_page_dark', market(), tap: '📌 Demo Kitchen',
      theme: AppTheme.dark);
  shot('shop_share', MyShopScreen(repository: _Shop('approved')),
      tap: 'Share my shop');
  shot('shop_applications', ShopApplicationsScreen(repository: _Shop(null)));
  shot('reports', ReportsScreen(repository: _Shop(null)));
  shot('report_vendor', OrdersScreen(repository: _Orders()),
      tap: 'Report vendor');
  shot('zones', ZonesScreen(repository: _ManyOrders(), shopId: 'v1'));
  shot('payment_settings',
      PaymentScreen(repository: _ManyOrders(), shopId: 'v1'));
  shot(
    'membership',
    page(
      SubscriptionView(
        repository: _Subscription(),
        access: Access(hasAccess: false, trialEndsAt: DateTime(2026)),
        onRefresh: () async {},
      ),
    ),
  );
  shot('enrolment_form', EnrolmentScreen(repository: _Enrolment()));
  shot('enrolment_pending', EnrolmentScreen(
    repository: _Enrolment(
      current: const Enrolment(
        programmeName: 'Sample programme',
        status: 'pending',
      ),
    ),
  ));
  shot('enrolment_empty',
      EnrolmentScreen(repository: _Enrolment(published: false)));
  shot('review_requests', ReviewScreen(repository: _Review()));
  shot('catalogue', CatalogueScreen(
    repository: _Catalogue(),
    institution: const Option('i1', 'Demo institution'),
  ));
  shot('papers', PapersScreen(repository: _Papers()));
  shot('papers_empty', PapersScreen(repository: _Papers(true)));
  shot('papers_error', PapersScreen(repository: _Broken()));
  shot('airtime', const AirtimeScreen());
  shot('unibot_empty', page(UniBotScreen(repository: _Bot(), history: [])));
  shot('unibot_chat', page(UniBotScreen(
    repository: _Bot(),
    history: [
      const ChatMessage('Explain photosynthesis', fromUser: true),
      const ChatMessage(
        'Plants use light to turn water and carbon dioxide into food.',
        fromUser: false,
      ),
    ],
  )));
  shot('planner_empty', const PlannerScreen());
  shot('gpa', const GpaScreen());
  shot('focus_timer', const FocusScreen());

  Widget badged() => UniFlowShell(
    email: 'student@example.test',
    onSignOut: () async {},
    onEnableNotifications: () async => false,
    market: _Market(),
    orders: _Orders(),
    shops: _Shop('approved'),
    campus: FakeCampus(
      waiting: const Attention(shop: 2, purchases: 1, career: 3),
    ),
  );
  shot('home_badges', badged(), theme: AppTheme.dark);
  shot('market_badges', badged(), tap: 'Market');
  shot('career', CareerScreen(repository: FakeCampus()));
  shot('career_dark', CareerScreen(repository: FakeCampus()),
      theme: AppTheme.dark);
  shot('job', CareerScreen(repository: FakeCampus()), tap: 'Shop assistant');
  shot('post_job', PostJobScreen(repository: FakeCampus()));
  shot(
    'job_application',
    ApplyScreen(
      repository: FakeCampus(),
      job: Job(
        title: 'Shop assistant',
        organisation: 'Demo Stores',
        kind: 'Part-time',
        location: 'Main gate',
        description: 'Sample job for layout review.',
        deadline: DateTime(2099),
      ),
    ),
  );
  shot(
    'book_service',
    BookServiceScreen(
      repository: FakeCampus(),
      now: DateTime(2027, 1, 4, 8),
      product: const Product(
        id: 's1',
        name: 'Gel nails',
        category: 'Nails',
        price: 4000,
        isService: true,
        duration: 60,
        vendor: Vendor(id: 'v5', name: 'Demo Nails'),
      ),
    ),
  );
  shot('bookings', BookingsScreen(repository: FakeCampus(), vendorId: 'v5'));
  shot('deliveries', DeliverScreen(repository: FakeCampus()));
  shot('deliver_invite', DeliverScreen(repository: FakeCampus(deliverer: null)));
}
