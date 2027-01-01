import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';
import 'subscription_repository.dart';
import '../../theme/status_sheet.dart';
import '../../theme/art.dart';
import '../../theme/anim.dart';
import '../../theme/svg_icon.dart';

/// Plan picker, used both as a paywall and from the profile.
class SubscriptionView extends StatefulWidget {
  const SubscriptionView({
    super.key,
    required this.repository,
    required this.access,
    required this.onRefresh,
  });

  final SubscriptionRepository repository;
  final Access access;
  final Future<void> Function() onRefresh;

  @override
  State<SubscriptionView> createState() => _SubscriptionViewState();
}

class _SubscriptionViewState extends State<SubscriptionView> {
  int _months = 6;
  bool _busy = false;

  /// A single month costs more than a month of a longer plan.
  static int _price(int months) => months == 1 ? 260 : months * 200;

  Future<void> _pay() async {
    setState(() => _busy = true);
    await runWithStatus(
      context,
      working: 'Opening secure payment',
      busy: 'Opening…',
      failure: 'We could not start the payment. Try again.',
      task: () async {
        final url = await widget.repository.checkout(_months);
        if (!await launchUrl(url, webOnlyWindowName: '_self')) {
          throw StateError('Could not open payment page');
        }
      },
    );
    if (mounted) setState(() => _busy = false);
  }

  String get _status {
    final access = widget.access;
    final paid = access.paidUntil;
    final trial = access.trialEndsAt;
    String day(DateTime date) => '${date.day}/${date.month}/${date.year}';
    final now = DateTime.now();
    if (paid != null && paid.isAfter(now)) {
      return '${context.tr('Subscribed until')} ${day(paid)}';
    }
    if (trial != null && trial.isAfter(now)) {
      return '${context.tr('Free access until')} ${day(trial)}';
    }
    return context.tr(
      access.hasAccess ? 'Administrator access' : 'Your free access has ended',
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(24),
          children: [
            const Center(child: Motion(Anim.logoPop, height: 150, times: 2)),
            const SizedBox(height: 12),
            Text(context.tr('uni+flow membership'), style: titles.headlineMedium),
            const SizedBox(height: 6),
            Text(_status, style: titles.bodyLarge),
            const SizedBox(height: 20),
            for (final months in const [1, 6, 12])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: _months == months ? Theme.of(context).colorScheme.secondaryContainer : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  child: ListTile(
                    onTap: () => setState(() => _months = months),
                    leading: const SvgIcon('badge_dollar', size: 28),
                    title: Text(
                      '$months ${context.tr(months == 1 ? 'month' : 'months')}'
                      ' · ₦${_price(months)}',
                    ),
                    subtitle: Text(
                      context.tr(
                        months == 1
                            ? 'One month, paid once'
                            : '₦200 a month, paid once',
                      ),
                    ),
                    trailing: Icon(
                      _months == months
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
            FilledButton(
              onPressed: _busy ? null : _pay,
              child: Text('${context.tr('Pay')} ₦${_price(_months)}'),
            ),
            TextButton(
              onPressed: widget.onRefresh,
              child: Text(context.tr('I have paid, refresh')),
            ),
          ],
        ),
      ),
    );
  }
}
