import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/cover.dart';
import '../../theme/photo_avatar.dart';
import '../../theme/svg_icon.dart';
import '../market/market_repository.dart';
import '../market/market_screen.dart';
import '../orders/cart_controller.dart';
import '../orders/order_repository.dart';
import '../subscription/subscription_repository.dart';

/// The top of the profile: a cover, who the student is, a few counts, their
/// membership and the shops they pinned.
class ProfileHeader extends StatefulWidget {
  const ProfileHeader({
    super.key,
    required this.name,
    required this.onSignOut,
    this.email,
    this.photoUrl,
    this.onPhoto,
    this.orders,
    this.market,
    this.cart,
    this.access,
    this.onMembership,
  });

  final String name;
  final String? email;
  final String? photoUrl;
  final VoidCallback? onPhoto;
  final VoidCallback onSignOut;
  final OrderRepository? orders;
  final MarketRepository? market;
  final CartController? cart;
  final Access? access;
  final VoidCallback? onMembership;

  @override
  State<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<ProfileHeader> {
  int? _orders;
  int? _saved;
  List<Vendor> _pinned = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Each count stays blank if it cannot be loaded.
  Future<void> _load() async {
    Future<void> attempt(Future<void> Function() load) async {
      try {
        await load();
      } catch (error) {
        debugPrint('Profile count unavailable: $error');
      }
    }

    final market = widget.market;
    await Future.wait([
      attempt(() async {
        final orders = await widget.orders?.orders();
        if (mounted) setState(() => _orders = orders?.length);
      }),
      if (market != null)
        attempt(() async {
          final saved = await market.favoriteIds();
          if (mounted) setState(() => _saved = saved.length);
        }),
      if (market != null)
        attempt(() async {
          final marks = await market.shopMarks();
          final shops = await Future.wait([
            for (final entry in marks.entries)
              if (entry.value.pinned) market.vendor(entry.key),
          ]);
          if (mounted) setState(() => _pinned = shops.nonNulls.toList());
        }),
    ]);
  }

  Future<void> _open(Vendor vendor) async {
    final controller = MarketController(widget.market!)..cart = widget.cart;
    await controller.load();
    if (mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VendorScreen(market: controller, vendor: vendor),
        ),
      );
    }
    controller.dispose();
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final access = widget.access;
    final membership = access == null ? null : _membership(access);
    return Column(
      children: [
        Stack(
          children: [
            const BrandCover(height: 330),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      GlassButton(
                        icon: Icons.photo_camera_outlined,
                        tooltip: context.tr('Change photo'),
                        onPressed: widget.onPhoto,
                      ),
                      Expanded(
                        child: Text(
                          widget.email?.split('@').first ?? '',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      PopupMenuButton<VoidCallback>(
                        tooltip: context.tr('More'),
                        onSelected: (action) => action(),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black45,
                          foregroundColor: Colors.white,
                          fixedSize: const Size(44, 44),
                        ),
                        icon: const Icon(Icons.more_horiz_rounded),
                        itemBuilder: (context) => [
                          if (widget.onMembership case final open?)
                            PopupMenuItem(
                              value: open,
                              child: Text(context.tr('Membership')),
                            ),
                          PopupMenuItem(
                            value: widget.onSignOut,
                            child: Text(context.tr('Sign out')),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  PhotoAvatar(
                    url: widget.photoUrl,
                    radius: 66,
                    label: context.tr('Change photo'),
                    onTap: widget.onPhoto,
                    child: const SvgIcon(SvgIcon.user, size: 52),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (widget.email case final email?) _Tag(email),
                      if (membership != null) _Tag(membership.$1),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: StatColumn('${_orders ?? '–'}', context.tr('Orders')),
              ),
              Expanded(
                child: StatColumn('${_saved ?? '–'}', context.tr('Saved')),
              ),
              Expanded(
                child: StatColumn(
                  '${_pinned.length}',
                  context.tr('Pinned shops'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (membership != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _MembershipCard(
              status: membership.$2,
              progress: membership.$3,
              onTap: widget.onMembership,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
          child: Row(
            children: [
              Icon(
                Icons.push_pin_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                context.tr('Pinned shops'),
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        SizedBox(
          height: 150,
          child: _pinned.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Center(
                    child: Text(
                      context.tr('Pin a shop in the market and it shows here.'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              : ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final vendor in _pinned)
                      _PinnedTile(vendor: vendor, onTap: () => _open(vendor)),
                  ],
                ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  /// A short tag, a sentence about the time left, and how full the bar is.
  (String, String, double) _membership(Access access) {
    final now = DateTime.now();
    final paid = access.paidUntil;
    final trial = access.trialEndsAt;
    (String, String, double) left(String tag, DateTime until, int period) {
      // Part of a day still counts as one.
      final days = (until.difference(now).inHours / 24).ceil();
      return (
        context.tr(tag),
        '$days ${context.tr(days == 1 ? 'day left' : 'days left')}',
        (days / period).clamp(0, 1).toDouble(),
      );
    }

    if (paid != null && paid.isAfter(now)) return left('Member', paid, 30);
    if (trial != null && trial.isAfter(now)) {
      return left('Free trial', trial, 14);
    }
    return access.hasAccess
        ? (context.tr('Admin'), context.tr('Administrator access'), 1)
        : (context.tr('Expired'), context.tr('Your free access has ended'), 0);
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: ShapeDecoration(
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .1),
      shape: const StadiumBorder(),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 12,
      ),
    ),
  );
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({
    required this.status,
    required this.progress,
    required this.onTap,
  });

  final String status;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('uni+flow membership'),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Icon(
                    Icons.info_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: progress,
                minHeight: 12,
                color: const Color(0xFF2FD676),
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(status, style: theme.textTheme.bodyMedium),
                  ),
                  for (final (icon, color) in const [
                    ('shopping_cart', Color(0xFFFFC94D)),
                    ('receipt', Color(0xFF86D4FF)),
                    ('star_2', Color(0xFFC0F77F)),
                    ('badge_dollar', Color(0xFFFFA98A)),
                  ])
                    Container(
                      width: 32,
                      height: 32,
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: SvgIcon(
                        icon,
                        size: 20,
                        color: const Color(0xFF14291F),
                      ),
                    ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinnedTile extends StatelessWidget {
  const _PinnedTile({required this.vendor, required this.onTap});

  final Vendor vendor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final address = vendor.photoUrl;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        label: vendor.name,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 108,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              image: DecorationImage(
                image: address == null
                    ? const AssetImage(brandPattern)
                    : NetworkImage(address),
                fit: BoxFit.cover,
                onError: (_, _) {},
              ),
            ),
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.all(8),
              child: Text(
                vendor.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
