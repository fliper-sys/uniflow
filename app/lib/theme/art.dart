import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';

/// An illustration from assets/art. With [float] it bobs a few times and then
/// rests, so it draws the eye without running down the battery.
class Art extends StatefulWidget {
  const Art(this.name, {super.key, this.height = 140, this.float = false});

  final String name;
  final double height;
  final bool float;

  @override
  State<Art> createState() => _ArtState();
}

class _ArtState extends State<Art> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the phone's "reduce motion" setting.
    if (widget.float &&
        !MediaQuery.disableAnimationsOf(context) &&
        _controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, math.sin(_controller.value * 6 * math.pi) * 5),
          child: child,
        ),
        child: SvgPicture.asset(
          'assets/art/${widget.name}.svg',
          height: widget.height,
        ),
      ),
    );
  }
}

/// A Lottie animation from assets/motion, played [times] times.
class Motion extends StatefulWidget {
  const Motion(this.name, {super.key, this.height = 140, this.times = 1});

  final String name;
  final double height;
  final int times;

  @override
  State<Motion> createState() => _MotionState();
}

class _MotionState extends State<Motion> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _play(LottieComposition composition) async {
    _controller.duration = composition.duration;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    try {
      for (var i = 0; i < widget.times && mounted; i++) {
        await _controller.forward(from: 0).orCancel;
      }
    } on TickerCanceled {
      // The screen closed while playing.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Lottie.asset(
        'assets/motion/${widget.name}.json',
        height: widget.height,
        controller: _controller,
        onLoaded: _play,
        errorBuilder: (_, _, _) => SizedBox(height: widget.height),
      ),
    );
  }
}

/// A friendly line shown when a list has nothing in it.
class EmptyState extends StatelessWidget {
  const EmptyState(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Art('empty_bag', height: 150, float: true),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

/// Greeting for the time of day.
String greetingFor(DateTime now) => switch (now.hour) {
  < 12 => 'Good morning',
  < 17 => 'Good afternoon',
  _ => 'Good evening',
};

/// The UniFlow app mark.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/logo.png',
    width: size,
    height: size,
    semanticLabel: 'UniFlow',
  );
}

/// The UniFlow artwork, cropped to the wordmark.
class TrademarkBanner extends StatelessWidget {
  const TrademarkBanner({super.key, this.height = 190});

  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: Image.asset(
      'assets/brand/trademark.jpg',
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      semanticLabel: 'UniFlow',
    ),
  );
}

/// The brand pattern, very faint, behind [child].
class BrandTrace extends StatelessWidget {
  const BrandTrace({super.key, required this.child, this.opacity = .07});

  final Widget child;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Image.asset(
                'assets/brand/pattern.png',
                repeat: ImageRepeat.repeat,
                alignment: Alignment.topLeft,
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: opacity),
                colorBlendMode: BlendMode.srcIn,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
