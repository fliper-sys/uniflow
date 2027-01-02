import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import '../../theme/svg_icon.dart';
import '../../theme/theme_controller.dart';
import '../../theme/widgets.dart';
import '../airtime/airtime_screen.dart';
import '../campus/attention.dart';
import '../campus/booking.dart';
import '../campus/campus_repository.dart';
import '../campus/delivery.dart';
import '../career/career_screen.dart';
import '../discover/discover_screen.dart';
import 'floating_nav.dart';
import '../enrolment/catalogue_repository.dart';
import '../enrolment/catalogue_screen.dart';
import '../enrolment/enrolment_repository.dart';
import '../enrolment/enrolment_screen.dart';
import '../enrolment/review_repository.dart';
import '../enrolment/review_screen.dart';
import '../home/home_dashboard.dart';
import '../market/market_repository.dart';
import '../market/market_screen.dart';
import '../market/shop_link.dart';
import '../orders/cart_controller.dart';
import '../orders/order_repository.dart';
import '../orders/orders_screen.dart';
import '../papers/papers_repository.dart';
import '../papers/papers_screen.dart';
import '../shop/shop_repository.dart';
import '../shop/reports_screen.dart';
import '../shop/shop_screen.dart';
import '../subscription/subscription_repository.dart';
import '../subscription/subscription_screen.dart';
import '../unibot/unibot_repository.dart';
import '../unibot/unibot_screen.dart';
import '../../theme/anim.dart';
import '../../theme/status_sheet.dart';
import '../profile/photo_picker.dart';
import '../profile/profile_header.dart';
import '../profile/profile_repository.dart';

class UniFlowShell extends StatefulWidget {
  const UniFlowShell({
    super.key,
    required this.email,
    required this.onSignOut,
    required this.onEnableNotifications,
    this.enrolments,
    this.reviews,
    this.catalogue,
    this.market,
    this.subscriptions,
    this.unibot,
    this.papers,
    this.shops,
    this.orders,
    this.profile,
    this.campus,
  });

  final CampusRepository? campus;
  final String? email;
  final Future<void> Function() onSignOut;
  final Future<bool> Function() onEnableNotifications;
  final EnrolmentRepository? enrolments;
  final ReviewRepository? reviews;
  final CatalogueRepository? catalogue;
  final MarketRepository? market;
  final SubscriptionRepository? subscriptions;
  final UniBotRepository? unibot;
  final PapersRepository? papers;
  final ShopRepository? shops;
  final OrderRepository? orders;
  final ProfileRepository? profile;

  @override
  State<UniFlowShell> createState() => _UniFlowShellState();
}

class _UniFlowShellState extends State<UniFlowShell> {
  int _selectedIndex = 0;
  final _chat = <ChatMessage>[];
  late final CartController? _cart = widget.orders == null
      ? null
      : CartController(widget.orders!, catalog: widget.market);

  late final AttentionController? _attention = widget.campus == null
      ? null
      : AttentionController(widget.campus!);

  Future<void> _push(Widget screen) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    await _attention?.refresh();
  }

  void _openShop() {
    final shops = widget.shops;
    if (shops == null) return;
    _push(
      MyShopScreen(
        repository: shops,
        orders: widget.orders,
        campus: widget.campus,
        attention: _attention,
      ),
    );
  }

  void _openCareer() {
    final campus = widget.campus;
    if (campus == null) return;
    _push(
      CareerScreen(
        repository: campus,
        email: widget.email,
        onSeen: _attention?.sawCareer,
      ),
    );
  }

  /// The student's own orders, bookings, shop and deliveries.
  Widget _marketShortcuts() {
    final campus = widget.campus!;
    final orders = widget.orders;
    final attention = _attention!;
    final counts = attention.value;
    Widget chip(IconData icon, String label, int count, VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.only(right: 12, top: 8),
          child: AttentionBadge(
            count: count,
            child: ActionChip(
              avatar: Icon(icon, size: 16),
              label: Text(context.tr(label)),
              onPressed: onTap,
            ),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (orders != null)
            chip(
              Icons.receipt_long_rounded,
              'My orders',
              counts.purchases,
              () => _push(OrdersScreen(repository: orders, cart: _cart)),
            ),
          chip(Icons.event_note_rounded, 'My bookings', 0, () {
            attention.sawOrders();
            _push(BookingsScreen(repository: campus));
          }),
          if (widget.shops != null)
            chip(Icons.storefront_rounded, 'My shop', counts.shop, _openShop),
          chip(
            Icons.directions_bike_rounded,
            'Deliveries',
            counts.deliveries,
            () => _push(DeliverScreen(repository: campus)),
          ),
        ],
      ),
    );
  }

  int _badge(int index) => switch (index) {
    _marketTab => _attention?.value.market ?? 0,
    4 => _attention?.value.shop ?? 0,
    _ => 0,
  };

  static const _marketTab = 3;

  /// Home's community shortcut, which has no place in the bar.
  static const _community = _Destination(
    'Community',
    Icons.forum_outlined,
    'chat_2',
  );

  void _openCommunity() => _push(
    Scaffold(
      appBar: AppBar(),
      body: const _SectionView(destination: _community),
    ),
  );

  void _askBot(String service, String prompt) {
    final unibot = widget.unibot;
    if (unibot == null) return;
    _push(
      Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: UniBotScreen(
            repository: unibot,
            history: _chat,
            initialService: service,
            initialText: prompt,
          ),
        ),
      ),
    );
  }

  static const _destinations = <_Destination>[
    _Destination('Home', Icons.home_rounded, SvgIcon.home),
    _Destination('Discover', Icons.explore_outlined, 'grid_4_2'),
    _Destination('UniBot', Icons.auto_awesome_outlined),
    _Destination('Market', Icons.storefront_outlined, SvgIcon.shop),
    _Destination('Profile', Icons.person_outline_rounded, SvgIcon.user),
  ];

  Access? _access;
  bool _accessFailed = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Opened from a shared shop link.
    if (ShopLink.pending != null && widget.market != null) {
      _selectedIndex = _marketTab;
    }
    // Check again when the student returns from the payment page.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _loadAccess();
        _attention?.refresh();
      },
    );
    _loadAccess();
    _cart?.campus = widget.campus;
    _cart?.onSawOrders = _attention?.sawOrders;
    _attention?.start();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _attention?.dispose();
    _cart?.dispose();
    super.dispose();
  }

  Future<void> _loadAccess() async {
    final repository = widget.subscriptions;
    if (repository == null) return;
    try {
      final access = await repository.access();
      if (mounted) {
        setState(() {
          _access = access;
          _accessFailed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _accessFailed = true);
    }
  }

  void _select(int index) {
    setState(() => _selectedIndex = index);
    _attention?.refresh();
  }

  /// Everything except the profile needs free or paid access.
  Widget _gated(Widget child) {
    final repository = widget.subscriptions;
    if (repository == null) return child;
    final access = _access;
    if (access == null) {
      return Center(
        child: _accessFailed
            ? FilledButton(
                onPressed: _loadAccess,
                child: Text(context.tr('Try again')),
              )
            : const LogoLoader(),
      );
    }
    if (access.hasAccess) return child;
    return SubscriptionView(
      repository: repository,
      access: access,
      onRefresh: _loadAccess,
    );
  }

  Widget _page() {
    if (_selectedIndex == 4) {
      final subscriptions = widget.subscriptions;
      final access = _access;
      return _ProfileView(
        email: widget.email,
        onSignOut: widget.onSignOut,
        onEnableNotifications: widget.onEnableNotifications,
        enrolments: widget.enrolments,
        reviews: widget.reviews,
        catalogue: widget.catalogue,
        shops: widget.shops,
        orders: widget.orders,
        cart: _cart,
        profile: widget.profile,
        market: widget.market,
        campus: widget.campus,
        attention: _attention,
        access: access,
        onMembership: subscriptions == null || access == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(),
                    body: SubscriptionView(
                      repository: subscriptions,
                      access: access,
                      onRefresh: () async {
                        await _loadAccess();
                        if (mounted) Navigator.of(context).pop();
                      },
                    ),
                  ),
                ),
              ),
      );
    }
    final market = widget.market;
    final unibot = widget.unibot;
    final papers = widget.papers;
    return _gated(switch (_selectedIndex) {
      0 => HomeDashboard(
        onNavigate: _select,
        onMarket: () => _select(_marketTab),
        onCommunity: _openCommunity,
        onHustle: widget.shops == null ? null : _openShop,
        onCareer: widget.campus == null ? null : _openCareer,
        attention: _attention?.value ?? const Attention(),
        onAirtime: () => _push(const AirtimeScreen()),
        onPapers: papers == null
            ? null
            : () => _push(PapersScreen(repository: papers, unibot: unibot)),
      ),
      2 when unibot != null => UniBotScreen(
        repository: unibot,
        history: _chat,
      ),
      1 => DiscoverScreen(
        onAskBot: _askBot,
        onMarket: () => _select(_marketTab),
        onAirtime: () => _push(const AirtimeScreen()),
        onPapers: papers == null
            ? null
            : () => _push(PapersScreen(repository: papers, unibot: unibot)),
      ),
      _marketTab when market != null => MarketScreen(
        repository: market,
        cart: _cart,
        shortcuts: widget.campus == null ? null : _marketShortcuts(),
      ),
      _ => _SectionView(destination: _destinations[_selectedIndex]),
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    // Badges change while the app is open.
    listenable: _attention ?? const AlwaysStoppedAnimation(0),
    builder: (context, _) => _layout(),
  );

  Widget _layout() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final content = AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          child: KeyedSubtree(
            key: ValueKey(_selectedIndex),
            child: _page(),
          ),
        );

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                _SideNavigation(
                  destinations: _destinations,
                  selectedIndex: _selectedIndex,
                  onSelected: _select,
                  badge: _badge,
                ),
                Expanded(child: content),
              ],
            ),
          );
        }

        final dark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          body: SafeArea(child: content),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: FloatingNav(
                dark: dark,
                selected: _selectedIndex,
                onSelected: _select,
                items: [
                  for (final (index, destination) in _destinations.indexed)
                    (
                      label: context.tr(destination.label),
                      icon: (bool selected) => AttentionBadge(
                        count: _badge(index),
                        child: destination.glyph(selected: selected),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileView extends StatefulWidget {
  const _ProfileView({
    required this.email,
    required this.onSignOut,
    required this.onEnableNotifications,
    required this.enrolments,
    required this.reviews,
    required this.catalogue,
    required this.onMembership,
    required this.shops,
    required this.orders,
    required this.cart,
    required this.profile,
    this.market,
    this.access,
    this.campus,
    this.attention,
  });

  final CampusRepository? campus;
  final AttentionController? attention;

  final String? email;
  final Future<void> Function() onSignOut;
  final Future<bool> Function() onEnableNotifications;
  final EnrolmentRepository? enrolments;
  final ReviewRepository? reviews;
  final CatalogueRepository? catalogue;
  final VoidCallback? onMembership;
  final ShopRepository? shops;
  final OrderRepository? orders;
  final CartController? cart;
  final ProfileRepository? profile;
  final MarketRepository? market;
  final Access? access;

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  bool _busy = false;
  String? _notice;
  late final Future<bool> _isShopAdmin =
      widget.shops?.isAdmin() ?? Future.value(false);

  String? _photoUrl;
  String? _name;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
    _loadName();
  }

  Future<void> _loadName() async {
    try {
      final name = await widget.profile?.displayName();
      if (mounted) setState(() => _name = name);
    } catch (error) {
      debugPrint('Could not load the profile name: $error');
    }
  }

  Future<void> _loadPhoto() async {
    try {
      final url = await widget.profile?.photoUrl();
      if (mounted) setState(() => _photoUrl = url);
    } catch (error) {
      debugPrint('Could not load the profile photo: $error');
    }
  }

  Future<void> _changePhoto() async {
    setState(() => _notice = null);
    try {
      final photo = await pickPhoto();
      if (photo == null || !mounted) return;
      await runWithStatus(
        context,
        working: 'Uploading your photo',
        busy: 'Uploading…',
        task: () async {
          await widget.profile!.setPhoto(photo);
          await _loadPhoto();
        },
        successTitle: 'Photo updated',
        failure: 'We could not upload your photo. Please try again.',
      );
    } on FormatException catch (error) {
      if (mounted) setState(() => _notice = error.message);
    } catch (_) {
      if (mounted) setState(() => _notice = 'We could not open that photo.');
    }
  }

  Future<void> _enableNotifications() async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final enabled = await widget.onEnableNotifications();
      if (mounted) {
        setState(() {
          _notice = enabled
              ? 'Notifications are enabled on this device.'
              : 'Notification permission was not granted.';
        });
      }
    } on StateError catch (error) {
      if (mounted) setState(() => _notice = error.message.toString());
    } catch (_) {
      if (mounted) {
        setState(
          () => _notice =
              'We could not enable notifications. Check the Firebase app configuration.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await widget.onSignOut();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _notice =
              'Sign-out could not reach the account service. Try again when connected.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileHeader(
                name: _name ?? widget.email?.split('@').first ?? '',
                email: widget.email,
                photoUrl: _photoUrl,
                onPhoto: widget.profile == null ? null : _changePhoto,
                onSignOut: _signOut,
                orders: widget.orders,
                market: widget.market,
                cart: widget.cart,
                access: widget.access,
                onMembership: widget.onMembership,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _settings(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _settings(BuildContext context) => [
              const SizedBox(height: 10),
              SoftCard(
                color: Theme.of(context).colorScheme.surface,
                padding: const EdgeInsets.all(14),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
              ValueListenableBuilder<ThemeMode>(
                valueListenable: ThemeController.mode,
                builder: (context, mode, _) => SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(context.tr('Auto'))),
                    ButtonSegment(value: ThemeMode.light, icon: const SvgIcon(SvgIcon.light, size: 18), label: Text(context.tr('Light'))),
                    ButtonSegment(value: ThemeMode.dark, icon: const SvgIcon(SvgIcon.dark, size: 18), label: Text(context.tr('Dark'))),
                  ],
                  selected: {mode},
                  onSelectionChanged: (value) =>
                      ThemeController.set(value.first),
                ),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<String>(
                valueListenable: LanguageController.language,
                builder: (context, language, _) => SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('English')),
                    ButtonSegment(value: 'ha', label: Text('Hausa')),
                  ],
                  selected: {language},
                  onSelectionChanged: (value) =>
                      LanguageController.set(value.first),
                ),
              ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (widget.orders case final orders?)
                MenuTile(
                  icon: const SvgIcon('receipt'),
                  label: context.tr('My orders'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OrdersScreen(repository: orders, cart: widget.cart),
                    ),
                  ),
                ),
              if (widget.campus case final campus?) ...[
                MenuTile(
                  icon: const Icon(Icons.event_note_rounded),
                  label: context.tr('My bookings'),
                  onTap: () {
                    widget.attention?.sawOrders();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BookingsScreen(repository: campus),
                      ),
                    );
                  },
                ),
                MenuTile(
                  icon: const Icon(Icons.directions_bike_rounded),
                  label: context.tr('Deliveries'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DeliverScreen(repository: campus),
                    ),
                  ),
                ),
              ],
              if (widget.shops case final shops?) ...[
                MenuTile(
                  icon: const SvgIcon(SvgIcon.shop),
                  label: context.tr('My shop'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MyShopScreen(
                        repository: shops,
                        orders: widget.orders,
                        campus: widget.campus,
                        attention: widget.attention,
                      ),
                    ),
                  ),
                ),
                FutureBuilder<bool>(
                  future: _isShopAdmin,
                  builder: (context, snapshot) => snapshot.data != true
                      ? const SizedBox.shrink()
                      : MenuTile(
                          icon: const Icon(Icons.how_to_reg_outlined),
                          label: 'Shop applications',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ShopApplicationsScreen(repository: shops),
                            ),
                          ),
                        ),
                ),
                FutureBuilder<bool>(
                  future: _isShopAdmin,
                  builder: (context, snapshot) => snapshot.data != true
                      ? const SizedBox.shrink()
                      : MenuTile(
                          icon: const Icon(Icons.flag_outlined),
                          label: 'Reports',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ReportsScreen(repository: shops),
                            ),
                          ),
                        ),
                ),
              ],
              if (widget.onMembership case final open?)
                MenuTile(
                  icon: const SvgIcon('badge_dollar'),
                  label: context.tr('Membership'),
                  onTap: open,
                ),
              if (widget.enrolments case final enrolments?)
                MenuTile(
                  icon: const SvgIcon('memo_pad'),
                  label: context.tr('Your programme'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EnrolmentScreen(repository: enrolments),
                    ),
                  ),
                ),
              if (widget.reviews case final reviews?)
                ReviewEntry(repository: reviews),
              if (widget.catalogue case final catalogue?)
                CatalogueEntry(repository: catalogue),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Notifications'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      context.tr('Enable campus updates on this device.'),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _enableNotifications,
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: Text(context.tr('Enable notifications')),
                    ),
                    if (_notice != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        context.tr(_notice!),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _signOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(context.tr('Sign out')),
                ),
              ),
  ];

}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.badge,
  });

  final int Function(int index) badge;
  final List<_Destination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(right: BorderSide(color: Theme.of(context).colorScheme.outline)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 18, 20, 38),
              child: _Wordmark(),
            ),
            for (var index = 0; index < destinations.length; index++)
              _SideNavItem(
                destination: destinations[index],
                selected: selectedIndex == index,
                onTap: () => onSelected(index),
                count: badge(index),
              ),
            const Spacer(),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 20, 22),
              child: Text(
                context.tr('Your campus. Your world.'),
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    required this.count,
  });

  final int count;
  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: selected ? Theme.of(context).colorScheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13),
              child: Row(
                children: [
                  IconTheme.merge(
                    data: IconThemeData(
                      size: 20,
                      color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    child: AttentionBadge(
                      count: count,
                      child: destination.glyph(selected: selected),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.tr(destination.label),
                    style: TextStyle(
                      color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({required this.destination});

  final _Destination destination;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Motion(Anim.teamwork, height: 220, times: 2),
              const SizedBox(height: 18),
              Text(
                context.tr(destination.label),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 10),
              Text(
                context.tr('This space will open as its first workflow is ready.'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandLogo(),
        const SizedBox(width: 10),
        const Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: Wordmark()),
        ),
      ],
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon, [this.svg]);

  final String label;
  final IconData icon;
  final String? svg;

  Widget glyph({required bool selected}) => switch (svg) {
    final name? => SvgIcon(name),
    null => Icon(selected ? selectedIcon : icon),
  };

  IconData get selectedIcon => switch (label) {
    'Home' => Icons.home_rounded,
    'Discover' => Icons.explore_rounded,
    'UniBot' => Icons.auto_awesome_rounded,
    'Community' => Icons.forum_rounded,
    _ => Icons.person_rounded,
  };
}
