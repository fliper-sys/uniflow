import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../l10n/language.dart';
import '../../theme/anim.dart';
import '../../theme/app_theme.dart';
import '../../theme/art.dart';

/// The logo assembling itself, then the app.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.child});

  final Widget child;

  static const duration = Duration(milliseconds: 2600);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: SplashScreen.duration,
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller.forward().then((_) {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _fade(double from, double to) => CurvedAnimation(
    parent: _controller,
    curve: Interval(from, to, curve: Curves.easeOutCubic),
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: _done
          ? widget.child
          : Theme(data: AppTheme.dark, child: Builder(builder: _splash)),
    );
  }

  Widget _splash(BuildContext context) {
    final words = _fade(.35, .7);
    return Scaffold(
      backgroundColor: Colors.black,
      body: BrandTrace(
        opacity: .05,
        child: SizedBox.expand(
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                Lottie.asset(
                  Anim.logoTile,
                  width: 220,
                  height: 220,
                  // One assembly over the life of the splash.
                  controller: _controller,
                  errorBuilder: (_, _, _) => const BrandLogo(size: 140),
                ),
                const SizedBox(height: 8),
                FadeTransition(
                  opacity: words,
                  child: SlideTransition(
                    position: words.drive(
                      Tween(begin: const Offset(0, .3), end: Offset.zero),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'uniflow',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.tr('Your campus. Your world.'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 4),
                FadeTransition(
                  opacity: _fade(.5, .9),
                  child: SizedBox(
                    width: 120,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => LinearProgressIndicator(
                        value: _controller.value,
                        minHeight: 3,
                        borderRadius: BorderRadius.circular(2),
                        color: AppColors.lime,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
