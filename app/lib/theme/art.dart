import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';

import '../l10n/language.dart';
import 'anim.dart';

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

/// A Lottie animation (see [Anim]), played [times] times. It rests at [until],
/// as a share of its length.
class Motion extends StatefulWidget {
  const Motion(
    this.asset, {
    super.key,
    this.height = 140,
    this.times = 1,
    this.until = 1,
  });

  final String asset;
  final double until;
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
      _controller.value = widget.until;
      return;
    }
    try {
      for (var i = 0; i < widget.times && mounted; i++) {
        final last = i == widget.times - 1;
        _controller.value = 0;
        await _controller.animateTo(last ? widget.until : 1).orCancel;
      }
    } on TickerCanceled {
      // The screen closed while playing.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Lottie.asset(
        widget.asset,
        height: widget.height,
        controller: _controller,
        onLoaded: _play,
        errorBuilder: (_, _, _) => SizedBox(height: widget.height),
      ),
    );
  }
}

/// The uni+flow leaves assembling, over and over, while something loads.
class LogoLoader extends StatelessWidget {
  const LogoLoader({super.key, this.size = 110});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        label: context.tr('Loading'),
        child: Lottie.asset(
          Anim.logoLeaves,
          width: size,
          height: size,
          animate: !MediaQuery.disableAnimationsOf(context),
          errorBuilder: (_, _, _) => SizedBox.square(dimension: size),
        ),
      ),
    );
  }
}

/// A friendly line shown when a list has nothing in it.
class EmptyState extends StatelessWidget {
  const EmptyState(
    this.message, {
    super.key,
    this.animation = Anim.shopping,
    this.action,
  });

  final String message;
  final String animation;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Motion(animation, height: 190, times: 2),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// Shown when something could not load, with a way to try again.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.onRetry,
    this.message = 'Please check your internet connection and try again.',
  });

  final VoidCallback onRetry;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: EmptyState(
          context.tr(message),
          animation: Anim.notFound,
          action: FilledButton(
            onPressed: onRetry,
            child: Text(context.tr('Try again')),
          ),
        ),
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

/// The name, with a green plus.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 21, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? Theme.of(context).colorScheme.onSurface;
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'uni'),
          TextSpan(
            text: '+',
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
          ),
          const TextSpan(text: 'flow'),
        ],
      ),
      style: TextStyle(
        color: ink,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: size * -.04,
      ),
    );
  }
}

/// The uni+flow app mark.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/logo.png',
    width: size,
    height: size,
    semanticLabel: 'uni+flow',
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
