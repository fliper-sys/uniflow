import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../../theme/art.dart';
import '../../theme/svg_icon.dart';
import 'order_repository.dart';

const _paper = Colors.white;
const _ink = Color(0xFF17181A);
const _muted = Color(0xFF8B9096);
const _well = Color(0xFFF3F4F5);
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// The short order number shown to people.
String orderCode(String id) {
  final plain = id.replaceAll('-', '').toUpperCase();
  return plain.length > 8 ? plain.substring(0, 8) : plain;
}

/// An order drawn as a paper ticket. It only says money has moved when the
/// vendor has confirmed it, since payment happens outside the app.
class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key, required this.order, this.selling = false});

  final Order order;
  final bool selling;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  final _ticket = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _ticket.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(png!.buffer.asUint8List(), mimeType: 'image/png'),
          ],
          fileNameOverrides: ['uniflow-${orderCode(widget.order.id)}.png'],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('That did not work. Please try again.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final backdrop = Theme.of(context).brightness == Brightness.dark
        ? AppColors.night
        : const Color(0xFFF1F2F3);
    return Scaffold(
      backgroundColor: backdrop,
      appBar: AppBar(
        backgroundColor: backdrop,
        title: Text(context.tr('Receipt')),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Slide(
                    child: RepaintBoundary(
                      key: _ticket,
                      // The backdrop shows through the notches when shared.
                      child: ColoredBox(
                        color: backdrop,
                        child: _ticketBody(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _sharing ? null : _share,
                    icon: const SvgIcon('share_2', size: 18),
                    label: Text(context.tr('Share receipt')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ticketBody(BuildContext context) {
    final order = widget.order;
    final confirmed = order.paymentConfirmedAt != null;
    final claimed = order.buyerPaidAt != null;
    final subtitle = confirmed
        ? (widget.selling
              ? context.tr('You confirmed this payment.')
              : '${context.tr('Payment confirmed by')} ${order.vendorName}')
        : claimed
        ? context.tr(
            widget.selling
                ? 'Student says they paid'
                : 'Waiting for the vendor to confirm',
          )
        : context.tr(
            widget.selling
                ? 'Payment not confirmed'
                : 'Pay the vendor directly.',
          );
    final at = order.placedAt;
    final date =
        '${at.day} ${_months[at.month - 1]} ${at.year} · '
        '${at.hour}:${at.minute.toString().padLeft(2, '0')}';
    const label = TextStyle(
      color: _muted,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1,
    );
    const value = TextStyle(
      color: _ink,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );

    Widget field(String name, String text, {bool end = false}) => Column(
      crossAxisAlignment: end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(context.tr(name).toUpperCase(), style: label),
        const SizedBox(height: 4),
        Text(text, style: value),
      ],
    );

    Widget line(String name, int amount) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
          ),
          Text('₦$amount', style: const TextStyle(color: _ink, fontSize: 13)),
        ],
      ),
    );

    Widget sheet(Widget child, {BorderRadius? radius, EdgeInsets? padding}) =>
        Container(
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 26),
          decoration: BoxDecoration(color: _paper, borderRadius: radius),
          child: child,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheet(
          radius: const BorderRadius.vertical(top: Radius.circular(28)),
          padding: const EdgeInsets.fromLTRB(26, 30, 26, 4),
          Column(
            children: [
              const Art('popper', height: 64),
              const SizedBox(height: 14),
              Text(
                context.tr(widget.selling ? 'Sale record' : 'Thank you!'),
                style: const TextStyle(
                  color: _ink,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 14),
              ),
            ],
          ),
        ),
        const _Tear(),
        sheet(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  field('Order ID', orderCode(order.id)),
                  field('Amount', '₦${order.total}', end: true),
                ],
              ),
              const SizedBox(height: 18),
              field('Date and time', date),
              const SizedBox(height: 10),
              for (final item in order.lines)
                line(
                  '${item.quantity} × ${item.name}',
                  item.quantity * item.unitPrice,
                ),
              line(
                '${context.tr('Transport')} · ${order.zoneName}',
                order.deliveryFee,
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _well,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const SvgIcon('badge_dollar', size: 30, color: _ink),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              order.payBefore
                                  ? 'Pay before service'
                                  : 'Pay on delivery',
                            ),
                            style: value.copyWith(fontSize: 14),
                          ),
                          Text(
                            context.tr(
                              confirmed
                                  ? 'Payment confirmed'
                                  : 'Payment not confirmed',
                            ),
                            style: TextStyle(
                              color: confirmed
                                  ? const Color(0xFF1B8A4B)
                                  : _muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const _Tear(),
        sheet(
          padding: const EdgeInsets.fromLTRB(26, 0, 26, 6),
          Column(
            children: [
              SizedBox(
                height: 54,
                width: double.infinity,
                child: CustomPaint(painter: _Bars(order.id)),
              ),
              const SizedBox(height: 8),
              Text(
                orderCode(order.id).split('').join(' '),
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BrandLogo(size: 14),
                  SizedBox(width: 5),
                  Text.rich(
                    TextSpan(
                      text: 'powered by ',
                      children: [
                        TextSpan(
                          text: 'uni',
                          style: TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(
                          text: '+',
                          style: TextStyle(
                            color: Color(0xFF1B8A4B),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(
                          text: 'flow',
                          style: TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(
          height: 18,
          child: CustomPaint(painter: _Scallop()),
        ),
      ],
    );
  }
}

/// The ticket feeding up into place.
class _Slide extends StatelessWidget {
  const _Slide({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 40 * (1 - t)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// A dashed line with a half-circle bitten out of each side.
class _Tear extends StatelessWidget {
  const _Tear();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 34,
    child: CustomPaint(painter: _TearPainter()),
  );
}

class _TearPainter extends CustomPainter {
  const _TearPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const notch = 12.0;
    final middle = size.height / 2;
    // A hair of overlap hides the seam with the pieces above and below.
    final paper = Path.combine(
      PathOperation.difference,
      Path()..addRect(Rect.fromLTRB(0, -.5, size.width, size.height + .5)),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(0, middle), radius: notch))
        ..addOval(
          Rect.fromCircle(center: Offset(size.width, middle), radius: notch),
        ),
    );
    canvas.drawPath(paper, Paint()..color = _paper);
    final dash = Paint()
      ..color = const Color(0xFFD9DCDF)
      ..strokeWidth = 1.5;
    for (var x = 24.0; x < size.width - 24; x += 11) {
      canvas.drawLine(Offset(x, middle), Offset(x + 6, middle), dash);
    }
  }

  @override
  bool shouldRepaint(_TearPainter oldDelegate) => false;
}

/// The wavy bottom edge.
class _Scallop extends CustomPainter {
  const _Scallop();

  @override
  void paint(Canvas canvas, Size size) {
    final count = (size.width / 24).floor();
    final step = size.width / count;
    final path = Path()
      ..moveTo(0, -.5)
      ..lineTo(size.width, -.5)
      ..lineTo(size.width, size.height);
    for (var i = count; i > 0; i--) {
      path.arcToPoint(
        Offset(step * (i - 1), size.height),
        radius: Radius.circular(step / 2),
        clockwise: false,
      );
    }
    canvas.drawPath(path..close(), Paint()..color = _paper);
  }

  @override
  bool shouldRepaint(_Scallop oldDelegate) => false;
}

/// Bars drawn from the order number. Decoration only, not a scannable code.
class _Bars extends CustomPainter {
  const _Bars(this.seed);

  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    var state = seed.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x7fffff);
    final paint = Paint()..color = _ink;
    var x = 0.0;
    while (x < size.width - 4) {
      state = (state * 75 + 74) % 65537;
      final width = 1.0 + state % 3;
      canvas.drawRect(Rect.fromLTWH(x, 0, width, size.height), paint);
      x += width + 1.5 + (state >> 4) % 3;
    }
  }

  @override
  bool shouldRepaint(_Bars oldDelegate) => oldDelegate.seed != seed;
}
