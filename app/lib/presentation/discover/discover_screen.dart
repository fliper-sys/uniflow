import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../tools/focus_screen.dart';
import '../tools/gpa_screen.dart';
import '../tools/planner_screen.dart';

/// Study tools and shortcuts. Always dark, like the design it follows.
class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({
    super.key,
    required this.onAskBot,
    required this.onMarket,
    required this.onAirtime,
    this.onPapers,
  });

  /// Opens UniBot with a service chosen and, optionally, a question started.
  final void Function(String service, String prompt) onAskBot;
  final VoidCallback onMarket;
  final VoidCallback onAirtime;
  final VoidCallback? onPapers;

  @override
  Widget build(BuildContext context) {
    void open(Widget screen) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    final tools = <(String, IconData, _Blob, VoidCallback)>[
      ('Planner', Icons.checklist_rounded, _Blob.diamond, () => open(const PlannerScreen())),
      ('GPA', Icons.school_rounded, _Blob.circle, () => open(const GpaScreen())),
      ('Focus', Icons.timer_rounded, _Blob.wavy, () => open(const FocusScreen())),
      ('Ask UniBot', Icons.auto_awesome_rounded, _Blob.wavy, () => onAskBot('ask', '')),
      ('Explain a topic', Icons.lightbulb_rounded, _Blob.diamond, () => onAskBot('explain', '')),
      ('Study plan', Icons.event_note_rounded, _Blob.circle, () => onAskBot('plan', '')),
      ('Summarise notes', Icons.notes_rounded, _Blob.wavy, () => onAskBot('summarise', '')),
    ];
    Widget subject(String title, IconData icon, Color color, String prompt) =>
        _ColourCard(
          title: context.tr(title),
          icon: icon,
          color: color,
          onTap: () => onAskBot('explain', prompt),
        );
    final cards = [
      subject('Math problems', Icons.calculate_rounded, AppColors.coral, 'Help me solve this maths problem: '),
      _ColourCard(
        title: context.tr('Quizzes & tests'),
        icon: Icons.checklist_rounded,
        color: AppColors.sky,
        onTap: () => onAskBot('quiz', 'Quiz me on '),
      ),
      subject('Physics', Icons.science_rounded, AppColors.mint, 'Explain this physics topic: '),
      subject('Biology', Icons.coronavirus_rounded, AppColors.lavender, 'Explain this biology topic: '),
      _ColourCard(
        title: context.tr('Campus market'),
        icon: Icons.storefront_rounded,
        color: AppColors.yellow,
        onTap: onMarket,
      ),
      _ColourCard(
        title: context.tr('Airtime & data'),
        icon: Icons.phone_android_rounded,
        color: AppColors.peach,
        onTap: onAirtime,
      ),
    ];

    return Theme(
      data: AppTheme.dark,
      child: Material(
        color: AppColors.night,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                Text(
                  context.tr('Discover'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                _Hero(
                  title: context.tr('Past questions'),
                  button: context.tr('Start practising'),
                  onTap: onPapers ?? () => onAskBot('quiz', 'Quiz me on '),
                ),
                const SizedBox(height: 22),
                _heading(context.tr('Study Tools')),
                SizedBox(
                  height: 128,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final (label, icon, blob, onTap) in tools)
                        _Tool(
                          label: context.tr(label),
                          icon: icon,
                          blob: blob,
                          onTap: onTap,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _heading(context.tr('Solve with UniBot')),
                for (var i = 0; i < cards.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(child: cards[i]),
                        const SizedBox(width: 8),
                        Expanded(child: cards[i + 1]),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.title, required this.button, required this.onTap});

  final String title;
  final String button;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.zing,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: CustomPaint(
          painter: const _Ripples(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 26, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 26),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: const ShapeDecoration(
                    color: Colors.black,
                    shape: StadiumBorder(),
                  ),
                  child: Text(
                    button,
                    style: const TextStyle(
                      color: AppColors.zing,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Nested rounded corners stepping into the right side of the hero card.
class _Ripples extends CustomPainter {
  const _Ripples();

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 4; i++) {
      final left = size.width * .52 + i * 16.0;
      final top = 16.0 + i * 18.0;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(left, top, size.width + 20, size.height + 20),
          topLeft: const Radius.circular(40),
        ),
        Paint()..color = const Color(0xFF3FA34D).withValues(alpha: .18),
      );
    }
  }

  @override
  bool shouldRepaint(_Ripples oldDelegate) => false;
}

enum _Blob { wavy, diamond, circle }

class _BlobPainter extends CustomPainter {
  const _BlobPainter(this.blob);

  final _Blob blob;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()..color = AppColors.zing;
    switch (blob) {
      case _Blob.circle:
        canvas.drawCircle(size.center(Offset.zero), w / 2, paint);
      case _Blob.wavy:
        final path = Path()
          ..moveTo(w * .12, w * .08)
          ..quadraticBezierTo(w * .5, w * .2, w * .88, w * .08)
          ..quadraticBezierTo(w * 1.02, w * .5, w * .92, w * .9)
          ..quadraticBezierTo(w * .5, w * .8, w * .08, w * .9)
          ..quadraticBezierTo(-w * .02, w * .5, w * .12, w * .08);
        canvas.drawPath(path, paint);
      case _Blob.diamond:
        final path = Path()
          ..moveTo(w * .5, 0)
          ..quadraticBezierTo(w * .72, w * .28, w, w * .5)
          ..quadraticBezierTo(w * .72, w * .72, w * .5, w)
          ..quadraticBezierTo(w * .28, w * .72, 0, w * .5)
          ..quadraticBezierTo(w * .28, w * .28, w * .5, 0);
        canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter oldDelegate) => oldDelegate.blob != blob;
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.label,
    required this.icon,
    required this.blob,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final _Blob blob;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 82,
          child: Column(
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: AppColors.nightCard,
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: CustomPaint(
                  painter: _BlobPainter(blob),
                  child: SizedBox.square(
                    dimension: 48,
                    child: Icon(icon, color: Colors.black, size: 22),
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColourCard extends StatelessWidget {
  const _ColourCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 86,
          child: Stack(
            children: [
              Positioned(
                left: 14,
                top: 12,
                right: 56,
                child: Text(
                  title,
                  maxLines: 3,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 13,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 10,
                child: Icon(icon, color: Colors.black, size: 38),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
