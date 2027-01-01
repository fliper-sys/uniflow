import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../../theme/art.dart';

/// Remembers that the welcome pages were finished on this device.
abstract final class OnboardingController {
  static const _key = 'onboarding_seen';

  /// True until [load] finds a first launch.
  static final seen = ValueNotifier(true);

  static Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      seen.value = preferences.getBool(_key) ?? false;
    } catch (_) {
      // Without storage, skip rather than show it on every launch.
    }
  }

  static Future<void> finish() async {
    seen.value = true;
    try {
      await (await SharedPreferences.getInstance()).setBool(_key, true);
    } catch (_) {
      // It may show once more next time.
    }
  }
}

const _pages = <(String, String, String)>[
  (
    'doodles',
    'Your campus life in one flow!',
    'Study help, past questions and campus services, all in one place.',
  ),
  (
    'learner',
    'Learn faster with UniBot',
    'Ask questions, get topics explained and practise for your exams.',
  ),
  (
    'creator',
    'Shop and sell on campus',
    'Find student shops, order what you need and follow it to your door.',
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onDone = OnboardingController.finish});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pages.length - 1) {
      widget.onDone();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages.length - 1;
    return Theme(
      data: AppTheme.dark,
      child: Scaffold(
        backgroundColor: AppColors.night,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 10, 12, 0),
                    child: Row(
                      children: [
                        const BrandLogo(size: 30),
                        const SizedBox(width: 8),
                        const Text(
                          'uni+flow',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: widget.onDone,
                          child: Text(
                            context.tr('Skip'),
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _controller,
                      onPageChanged: (page) => setState(() => _page = page),
                      children: [
                        for (final (art, title, body) in _pages)
                          _Page(art: art, title: title, body: body),
                      ],
                    ),
                  ),
                  Container(
                    color: AppColors.nightCard,
                    padding: const EdgeInsets.fromLTRB(26, 8, 22, 22),
                    child: Row(
                      children: [
                        for (var i = 0; i < _pages.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.only(right: 5),
                            width: i == _page ? 20 : 7,
                            height: 7,
                            decoration: ShapeDecoration(
                              color: i == _page
                                  ? AppColors.peach
                                  : Colors.white24,
                              shape: const StadiumBorder(),
                            ),
                          ),
                        const Spacer(),
                        Material(
                          color: AppColors.lime,
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: _next,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(22, 8, 8, 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    context.tr(last ? 'Get started' : 'Next'),
                                    style: const TextStyle(
                                      color: AppColors.night,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  const CircleAvatar(
                                    radius: 19,
                                    backgroundColor: Colors.white,
                                    child: Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.night,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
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

class _Page extends StatelessWidget {
  const _Page({required this.art, required this.title, required this.body});

  final String art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(20),
            // A soft light behind the drawing, so the space reads as a stage.
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: .65,
                  colors: [
                    AppColors.lime.withValues(alpha: .22),
                    AppColors.lime.withValues(alpha: 0),
                  ],
                ),
              ),
              child: LayoutBuilder(
                builder: (context, box) => Center(
                  child: Art(art, height: box.maxHeight * .9, float: true),
                ),
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(26, 30, 26, 18),
          decoration: const BoxDecoration(
            color: AppColors.nightCard,
            borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(title),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  height: 1.12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(body),
                style: const TextStyle(color: AppColors.nightMuted, fontSize: 15),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
