import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../../theme/art.dart';
import '../../theme/svg_icon.dart';
import '../campus/attention.dart';
import '../campus/campus_repository.dart';
import '../tools/focus_screen.dart';
import '../tools/gpa_screen.dart';
import '../tools/planner_screen.dart';
import '../../theme/theme_controller.dart';
import '../../theme/widgets.dart';

class HomeDashboard extends StatelessWidget {
  const HomeDashboard({
    super.key,
    required this.onNavigate,
    this.onAirtime,
    this.onPapers,
    this.onMarket,
    this.onCommunity,
    this.onHustle,
    this.onCareer,
    this.attention = const Attention(),
  });

  /// UniHustle opens the student's own shop.
  final VoidCallback? onHustle;
  final VoidCallback? onCareer;
  final Attention attention;

  final ValueChanged<int> onNavigate;
  final VoidCallback? onAirtime;
  final VoidCallback? onPapers;
  final VoidCallback? onMarket;
  final VoidCallback? onCommunity;

  void _market() {
    final open = onMarket;
    open == null ? onNavigate(1) : open();
  }

  static const _modules = <_CampusModule>[
    _CampusModule(
      'UniStudy',
      'Learn and revise',
      Icons.menu_book_rounded,
      Color(0xFFE8F1E8),
      2,
    ),
    _CampusModule(
      'UniMarket',
      'Find campus essentials',
      Icons.storefront_rounded,
      Color(0xFFF1EDE3),
      1,
    ),
    _CampusModule(
      'UniHustle',
      'Share skills and services',
      Icons.handyman_rounded,
      Color(0xFFEAEAF4),
      1,
    ),
    _CampusModule(
      'UniConnect',
      'Meet your people',
      Icons.forum_rounded,
      Color(0xFFF5E9E7),
      3,
    ),
    _CampusModule(
      'UniLiving',
      'Explore places to stay',
      Icons.apartment_rounded,
      Color(0xFFE6EFF2),
      1,
    ),
    _CampusModule(
      'UniFinance',
      'Keep money organized',
      Icons.account_balance_wallet_rounded,
      Color(0xFFF3ECDD),
      1,
    ),
    _CampusModule(
      'UniCareer',
      'Take your next step',
      Icons.work_outline_rounded,
      Color(0xFFE8EDF5),
      1,
    ),
    _CampusModule(
      'UniEvents',
      'See what is happening',
      Icons.event_available_rounded,
      Color(0xFFF2E9F1),
      1,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final horizontalPadding = isWide ? 42.0 : 22.0;
        final maxWidth = isWide ? 1240.0 : double.infinity;

        return SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  14,
                  horizontalPadding,
                  42,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopBar(onNavigate: onNavigate, isWide: isWide),
                    const SizedBox(height: 16),
                    Text(
                      '${context.tr(greetingFor(DateTime.now()))} 👋',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr('Your campus life,'),
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(fontSize: isWide ? 42 : 34),
                    ),
                    Text(
                      context.tr('in one flow.'),
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            fontSize: isWide ? 42 : 34,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: Text(
                        context.tr('A place to learn, connect and find the next thing that moves you forward.'),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: _shortcuts(context),
                    ),
                    const SizedBox(height: 14),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 7, child: _mainColumn(context)),
                          const SizedBox(width: 22),
                          Expanded(flex: 4, child: _nextSteps(context)),
                        ],
                      )
                    else ...[
                      _UniBotCard(onTap: () => onNavigate(2)),
                      const SizedBox(height: 18),
                      _sectionTitle(
                        context,
                        'Find your space',
                        'Explore all eight parts of campus life',
                      ),
                      const SizedBox(height: 10),
                      _ModuleGrid(
          modules: _modules,
          onNavigate: onNavigate,
          onMarket: _market,
          onCommunity: onCommunity,
          onHustle: onHustle,
          onCareer: onCareer,
          attention: attention,
        ),
                      const SizedBox(height: 24),
                      _tools(context),
                      const SizedBox(height: 24),
                      _nextSteps(context),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _shortcuts(BuildContext context) {
    final tiles = <Widget>[
      AttentionBadge(
        count: attention.market,
        child: SizedBox.expand(
          child: ActionTile(
            icon: const SvgIcon(SvgIcon.shop),
            label: context.tr('Market'),
            selected: true,
            onTap: _market,
          ),
        ),
      ),
      if (onPapers case final open?)
        ActionTile(
          icon: const SvgIcon('memo_pad'),
          label: context.tr('Past questions'),
          onTap: open,
        ),
      if (onAirtime case final open?)
        ActionTile(
          icon: const SvgIcon(SvgIcon.mobile),
          label: context.tr('Airtime & data'),
          onTap: open,
        ),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, tile) in tiles.indexed) ...[
            if (index > 0) const SizedBox(width: 10),
            Expanded(child: tile),
          ],
        ],
      ),
    );
  }

  Widget _mainColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _UniBotCard(onTap: () => onNavigate(2)),
        const SizedBox(height: 28),
        _sectionTitle(
          context,
          'Find your space',
          'Explore all eight parts of campus life',
        ),
        const SizedBox(height: 15),
        _ModuleGrid(
          modules: _modules,
          onNavigate: onNavigate,
          onMarket: _market,
          onCommunity: onCommunity,
          onHustle: onHustle,
          onCareer: onCareer,
          attention: attention,
        ),
        const SizedBox(height: 24),
        _tools(context),
      ],
    );
  }

  Widget _tools(BuildContext context) {
    void open(Widget screen) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(context, 'Student tools', 'Plan, calculate and focus'),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, (label, icon, screen)) in const [
                ('Planner', Icons.checklist_rounded, PlannerScreen()),
                ('GPA', Icons.school_rounded, GpaScreen()),
                ('Focus', Icons.timer_rounded, FocusScreen()),
              ].indexed) ...[
                if (index > 0) const SizedBox(width: 10),
                Expanded(
                  child: ActionTile(
                    icon: Icon(icon),
                    label: context.tr(label),
                    onTap: () => open(screen),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _nextSteps(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          context,
          'A good place to begin',
          'Set up your campus profile',
        ),
        const SizedBox(height: 15),
        _ProfileSetupCard(onTap: () => onNavigate(4)),
        const SizedBox(height: 14),
        const _PilotNote(),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.tr(title), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(context.tr(subtitle), style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onNavigate, required this.isWide});

  final ValueChanged<int> onNavigate;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (!isWide) ...[
          const BrandLogo(),
          const SizedBox(width: 10),
          const Wordmark(),
        ],
        const Spacer(),
        IconButton(
          tooltip: context.tr(
            Theme.of(context).brightness == Brightness.dark ? 'Light' : 'Dark',
          ),
          onPressed: () => ThemeController.set(
            Theme.of(context).brightness == Brightness.dark
                ? ThemeMode.light
                : ThemeMode.dark,
          ),
          icon: SvgIcon(
            Theme.of(context).brightness == Brightness.dark
                ? SvgIcon.light
                : SvgIcon.dark,
            color: Theme.of(context).colorScheme.onSurface,
            size: 26,
          ),
        ),
        if (isWide)
          TextButton.icon(
            onPressed: () => onNavigate(4),
            icon: const SvgIcon(SvgIcon.user, size: 20),
            label: Text(context.tr('Set up profile')),
          )
        else
          IconButton(
            tooltip: context.tr('Set up profile'),
            onPressed: () => onNavigate(4),
            icon: SvgIcon(
              SvgIcon.user,
              color: Theme.of(context).colorScheme.onSurface,
              size: 26,
            ),
          ),
      ],
    );
  }
}

/// The large feature card at the top of home.
class _UniBotCard extends StatelessWidget {
  const _UniBotCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppColors.night : AppColors.white;
    return SoftCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [AppColors.lime, AppColors.lime]
            : const [AppColors.green, AppColors.ink],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (dark)
                  const Center(child: Art('learner', height: 104))
                else
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 72,
                        color: AppColors.lime.withValues(alpha: .28),
                      ),
                      const Art('unibot', height: 76, float: true),
                    ],
                  ),
                Text(
                  'UniBot',
                  style: TextStyle(
                    color: ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr('A study question, a plan, or something you want to find?'),
                  style: TextStyle(
                    color: ink.withValues(alpha: .8),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: ShapeDecoration(
                          color: dark ? AppColors.night : AppColors.peach,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          context.tr('Ask a question'),
                          style: TextStyle(
                            color: dark ? Colors.white : AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: dark ? AppColors.night : Colors.white24,
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Staggered columns of module cards, alternating tall and short.
class _ModuleGrid extends StatelessWidget {
  const _ModuleGrid({
    required this.modules,
    required this.onNavigate,
    required this.onMarket,
    required this.onCommunity,
    required this.onHustle,
    required this.onCareer,
    required this.attention,
  });

  final VoidCallback? onHustle;
  final VoidCallback? onCareer;
  final Attention attention;

  VoidCallback _tap(_CampusModule module) =>
      switch (module.name) {
        'UniMarket' => onMarket,
        'UniConnect' => onCommunity,
        'UniHustle' => onHustle,
        'UniCareer' => onCareer,
        _ => null,
      } ??
      () => onNavigate(module.destinationIndex);

  int _count(_CampusModule module) => switch (module.name) {
    'UniMarket' => attention.market,
    'UniHustle' => attention.shop,
    'UniCareer' => attention.career,
    _ => 0,
  };

  final List<_CampusModule> modules;
  final ValueChanged<int> onNavigate;
  final VoidCallback onMarket;
  final VoidCallback? onCommunity;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var column = 0; column < columns; column++) ...[
              if (column > 0) const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    for (var i = column; i < modules.length; i += columns)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ModuleCard(
                          module: modules[i],
                          tall: (i ~/ columns + column).isEven,
                          onTap: _tap(modules[i]),
                          count: _count(modules[i]),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.module,
    required this.tall,
    required this.onTap,
    required this.count,
  });

  final int count;
  final _CampusModule module;
  final bool tall;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SoftCard(
      onTap: onTap,
      color: tall ? null : colors.surface,
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: double.infinity,
          minHeight: tall ? 140 : 108,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AttentionBadge(
              count: count,
              child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: dark
                    ? module.accent
                    : tall
                    ? colors.surface
                    : module.tint,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: IconTheme.merge(
                data: IconThemeData(
                  size: 20,
                color: dark
                    ? AppColors.night
                    : tall
                    ? colors.primary
                    : AppColors.night,
                ),
                child: module.name == 'UniMarket'
                    ? const SvgIcon(SvgIcon.shop)
                    : Icon(module.icon),
              ),
            ),
            ),
            SizedBox(height: tall ? 40 : 16),
            Text(module.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              context.tr(module.description),
              style: TextStyle(
                color: colors.onSurface.withValues(alpha: .75),
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSetupCard extends StatelessWidget {
  const _ProfileSetupCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.school_outlined, size: 24, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 15),
          Text(
            context.tr('Tell uni+flow where you study'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 7),
          Text(
            context.tr('Choose your institution and programme to shape the spaces and updates you see.'),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onTap,
              child: Text(context.tr('Set up profile')),
            ),
          ),
        ],
      ),
    );
  }
}

class _PilotNote extends StatelessWidget {
  const _PilotNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 19,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'uni+flow is an independent student platform. Institutional participation and catalogue details must be confirmed before launch.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CampusModule {
  const _CampusModule(
    this.name,
    this.description,
    this.icon,
    this.tint,
    this.destinationIndex,
  );

  final String name;
  final String description;
  final IconData icon;
  final Color tint;
  final int destinationIndex;

  Color get accent => switch (name) {
    'UniStudy' || 'UniConnect' || 'UniFinance' => AppColors.lime,
    'UniMarket' || 'UniCareer' => AppColors.peach,
    _ => AppColors.yellow,
  };
}
