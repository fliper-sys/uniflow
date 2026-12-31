import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../../theme/theme_controller.dart';
import '../airtime/airtime_screen.dart';
import '../enrolment/catalogue_repository.dart';
import '../enrolment/catalogue_screen.dart';
import '../enrolment/enrolment_repository.dart';
import '../enrolment/enrolment_screen.dart';
import '../enrolment/review_repository.dart';
import '../enrolment/review_screen.dart';
import '../home/home_dashboard.dart';
import '../market/market_repository.dart';
import '../market/market_screen.dart';
import '../orders/cart_controller.dart';
import '../orders/order_repository.dart';
import '../orders/orders_screen.dart';
import '../papers/papers_repository.dart';
import '../papers/papers_screen.dart';
import '../shop/shop_repository.dart';
import '../shop/shop_screen.dart';
import '../subscription/subscription_repository.dart';
import '../subscription/subscription_screen.dart';
import '../unibot/unibot_repository.dart';
import '../unibot/unibot_screen.dart';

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
  });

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

  @override
  State<UniFlowShell> createState() => _UniFlowShellState();
}

class _UniFlowShellState extends State<UniFlowShell> {
  int _selectedIndex = 0;
  final _chat = <ChatMessage>[];
  late final CartController? _cart = widget.orders == null
      ? null
      : CartController(widget.orders!);

  void _push(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  static const _destinations = <_Destination>[
    _Destination('Home', Icons.home_rounded),
    _Destination('Discover', Icons.explore_outlined),
    _Destination('UniBot', Icons.auto_awesome_outlined),
    _Destination('Community', Icons.forum_outlined),
    _Destination('Profile', Icons.person_outline_rounded),
  ];

  Access? _access;
  bool _accessFailed = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Check again when the student returns from the payment page.
    _lifecycle = AppLifecycleListener(onResume: _loadAccess);
    _loadAccess();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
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

  void _select(int index) => setState(() => _selectedIndex = index);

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
            : const CircularProgressIndicator(),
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
        onAirtime: () => _push(const AirtimeScreen()),
        onPapers: papers == null
            ? null
            : () => _push(PapersScreen(repository: papers, unibot: unibot)),
      ),
      2 when unibot != null => UniBotScreen(
        repository: unibot,
        history: _chat,
      ),
      1 when market != null => MarketScreen(repository: market, cart: _cart),
      _ => _SectionView(destination: _destinations[_selectedIndex]),
    });
  }

  @override
  Widget build(BuildContext context) {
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
                ),
                Expanded(child: content),
              ],
            ),
          );
        }

        return Scaffold(
          body: SafeArea(child: content),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    iconTheme: WidgetStateProperty.resolveWith(
                      (states) => IconThemeData(
                        color: states.contains(WidgetState.selected)
                            ? AppColors.green
                            : Colors.white,
                      ),
                    ),
                    labelTextStyle: const WidgetStatePropertyAll(
                      TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                  child: NavigationBar(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: _select,
                    height: 68,
                    backgroundColor: AppColors.green,
                    indicatorColor: AppColors.canvas,
                    destinations: [
                      for (final destination in _destinations)
                        NavigationDestination(
                          icon: Icon(destination.icon),
                          selectedIcon: Icon(destination.selectedIcon),
                          label: context.tr(destination.label),
                        ),
                    ],
                  ),
                ),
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
  });

  final String? email;
  final Future<void> Function() onSignOut;
  final Future<bool> Function() onEnableNotifications;
  final EnrolmentRepository? enrolments;
  final ReviewRepository? reviews;
  final CatalogueRepository? catalogue;
  final VoidCallback? onMembership;
  final ShopRepository? shops;
  final OrderRepository? orders;

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  bool _busy = false;
  String? _notice;
  late final Future<bool> _isShopAdmin =
      widget.shops?.isAdmin() ?? Future.value(false);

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
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Your profile'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('Account and device settings'),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              ValueListenableBuilder<ThemeMode>(
                valueListenable: ThemeController.mode,
                builder: (context, mode, _) => SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(context.tr('Auto'))),
                    ButtonSegment(value: ThemeMode.light, label: Text(context.tr('Light'))),
                    ButtonSegment(value: ThemeMode.dark, label: Text(context.tr('Dark'))),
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
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('English')),
                    ButtonSegment(value: 'ha', label: Text('Hausa')),
                  ],
                  selected: {language},
                  onSelectionChanged: (value) =>
                      LanguageController.set(value.first),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(color: Theme.of(context).colorScheme.outline),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                      child: Icon(
                        Icons.person_outline_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('Signed in with email'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.email ?? '',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (widget.orders case final orders?) ...[
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OrdersScreen(repository: orders),
                    ),
                  ),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: Text(context.tr('My orders')),
                ),
                const SizedBox(height: 16),
              ],
              if (widget.shops case final shops?) ...[
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MyShopScreen(
                        repository: shops,
                        orders: widget.orders,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.storefront_outlined),
                  label: Text(context.tr('My shop')),
                ),
                const SizedBox(height: 16),
                FutureBuilder<bool>(
                  future: _isShopAdmin,
                  builder: (context, snapshot) => snapshot.data != true
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ShopApplicationsScreen(repository: shops),
                              ),
                            ),
                            icon: const Icon(Icons.how_to_reg_outlined),
                            label: const Text('Shop applications'),
                          ),
                        ),
                ),
              ],
              if (widget.onMembership != null) ...[
                OutlinedButton.icon(
                  onPressed: widget.onMembership,
                  icon: const Icon(Icons.eco_outlined),
                  label: Text(context.tr('Membership')),
                ),
                const SizedBox(height: 16),
              ],
              if (widget.enrolments case final enrolments?) ...[
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EnrolmentScreen(repository: enrolments),
                    ),
                  ),
                  icon: const Icon(Icons.school_outlined),
                  label: Text(context.tr('Your programme')),
                ),
                const SizedBox(height: 16),
              ],
              if (widget.reviews case final reviews?)
                ReviewEntry(repository: reviews),
              if (widget.catalogue case final catalogue?)
                CatalogueEntry(repository: catalogue),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(15),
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
              OutlinedButton.icon(
                onPressed: _busy ? null : _signOut,
                icon: const Icon(Icons.logout_rounded),
                label: Text(context.tr('Sign out')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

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
  });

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
                  Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    size: 20,
                    color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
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
              Icon(destination.selectedIcon, size: 40, color: Theme.of(context).colorScheme.primary),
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
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.green,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: const Text(
            'U',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'uniflow',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
      ],
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon);

  final String label;
  final IconData icon;

  IconData get selectedIcon => switch (label) {
    'Home' => Icons.home_rounded,
    'Discover' => Icons.explore_rounded,
    'UniBot' => Icons.auto_awesome_rounded,
    'Community' => Icons.forum_rounded,
    _ => Icons.person_rounded,
  };
}
