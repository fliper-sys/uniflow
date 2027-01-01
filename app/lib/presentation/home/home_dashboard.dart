import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../../theme/art.dart';
import '../../theme/widgets.dart';

class HomeDashboard extends StatelessWidget {
  const HomeDashboard({
    super.key,
    required this.onNavigate,
    this.onAirtime,
    this.onPapers,
  });

  final ValueChanged<int> onNavigate;
  final VoidCallback? onAirtime;
  final VoidCallback? onPapers;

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
                  22,
                  horizontalPadding,
                  42,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopBar(onNavigate: onNavigate, isWide: isWide),
                    const SizedBox(height: 28),
                    Text(
                      '${context.tr(greetingFor(DateTime.now()))} 👋',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('Your campus life,'),
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    Text(
                      context.tr('in one flow.'),
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: Text(
                        context.tr('A place to learn, connect and find the next thing that moves you forward.'),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(height: 22),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: _shortcuts(context),
                    ),
                    const SizedBox(height: 22),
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
                      const SizedBox(height: 30),
                      _sectionTitle(
                        context,
                        'Find your space',
                        'Explore all eight parts of campus life',
                      ),
                      const SizedBox(height: 15),
                      _ModuleGrid(modules: _modules, onNavigate: onNavigate),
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
    final tiles = [
      ActionTile(
        icon: Icons.storefront_outlined,
        label: context.tr('Market'),
        selected: true,
        onTap: () => onNavigate(1),
      ),
      if (onPapers case final open?)
        ActionTile(
          icon: Icons.description_outlined,
          label: context.tr('Past questions'),
          onTap: open,
        ),
      if (onAirtime case final open?)
        ActionTile(
          icon: Icons.phone_android_rounded,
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
        _ModuleGrid(modules: _modules, onNavigate: onNavigate),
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
        const Spacer(),
        if (isWide)
          TextButton.icon(
            onPressed: () => onNavigate(4),
            icon: const Icon(Icons.person_outline_rounded, size: 19),
            label: Text(context.tr('Set up profile')),
          )
        else
          IconButton(
            tooltip: context.tr('Set up profile'),
            onPressed: () => onNavigate(4),
            icon: Icon(
              Icons.account_circle_outlined,
              color: Theme.of(context).colorScheme.onSurface,
              size: 27,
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
    return SoftCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.green, AppColors.ink],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: Art('unibot', height: 110, float: true),
                ),
                const Text(
                  'UniBot',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('A study question, a plan, or something you want to find?'),
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: .8),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: const ShapeDecoration(
                          color: AppColors.peach,
                          shape: StadiumBorder(),
                        ),
                        child: Text(
                          context.tr('Ask a question'),
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    const CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white24,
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
  const _ModuleGrid({required this.modules, required this.onNavigate});

  final List<_CampusModule> modules;
  final ValueChanged<int> onNavigate;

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
                          onTap: () => onNavigate(modules[i].destinationIndex),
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
  });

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
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: dark
                    ? AppColors.moss
                    : tall
                    ? colors.surface
                    : module.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                module.icon,
                color: dark
                    ? AppColors.lime
                    : tall
                    ? colors.primary
                    : AppColors.night,
                size: 20,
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
            context.tr('Tell UniFlow where you study'),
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
              'UniFlow is an independent student platform. Institutional participation and catalogue details must be confirmed before launch.',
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
}
