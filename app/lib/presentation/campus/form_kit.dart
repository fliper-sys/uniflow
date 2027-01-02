import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';

/// A titled group of form fields.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.step,
    required this.title,
    required this.children,
  });

  final int step;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: theme.colorScheme.primary,
                  child: Text(
                    '$step',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr(title),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            for (final child in children)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
          ],
        ),
      ),
    );
  }
}

/// A labelled field that must hold at least [min] characters, unless [min] is 0.
class AppField extends StatelessWidget {
  const AppField(
    this.controller,
    this.label, {
    super.key,
    this.min = 1,
    this.max = 80,
    this.lines = 1,
    this.keyboard,
    this.hint,
    this.check,
  });

  final TextEditingController controller;
  final String label;
  final int min;
  final int max;
  final int lines;
  final TextInputType? keyboard;
  final String? hint;

  /// An extra rule, returning the message to show.
  final String? Function(String value)? check;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    maxLength: max,
    minLines: lines,
    maxLines: lines == 1 ? 1 : lines + 4,
    keyboardType: keyboard,
    decoration: InputDecoration(
      labelText: context.tr(label),
      helperText: hint == null ? null : context.tr(hint!),
      counterText: lines == 1 ? '' : null,
      alignLabelWithHint: true,
    ),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (text.length < min) {
        return min <= 3
            ? context.tr('Required')
            : '${context.tr('Write at least')} $min ${context.tr('characters')}';
      }
      final message = check?.call(text);
      return message == null ? null : context.tr(message);
    },
  );
}

/// A small coloured pill for a status.
class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});

  final String status;

  static const _looks = {
    'pending': ('Waiting for approval', Color(0xFFE9A23B)),
    'approved': ('Open', Color(0xFF2E9E62)),
    'rejected': ('Not approved', Color(0xFFE5484D)),
    'closed': ('Closed', Color(0xFF7A857E)),
    'submitted': ('Sent', Color(0xFF4C7DDB)),
    'shortlisted': ('Shortlisted', Color(0xFFE9A23B)),
    'accepted': ('Accepted', Color(0xFF2E9E62)),
    'declined': ('Declined', Color(0xFFE5484D)),
    'requested': ('Requested', Color(0xFFE9A23B)),
    'confirmed': ('Confirmed', Color(0xFF2E9E62)),
    'completed': ('Completed', Color(0xFF4C7DDB)),
    'cancelled': ('Cancelled', Color(0xFF7A857E)),
    'collected': ('Collected', Color(0xFF4C7DDB)),
    'delivered': ('Delivered', Color(0xFF2E9E62)),
  };

  @override
  Widget build(BuildContext context) {
    final (label, color) = _looks[status] ?? (status, Colors.grey);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: .18),
        shape: const StadiumBorder(),
      ),
      child: Text(
        context.tr(label),
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

Future<void> openLink(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Call and WhatsApp buttons for a phone number.
class ContactButtons extends StatelessWidget {
  const ContactButtons({super.key, required this.phone, this.label});

  final String phone;
  final String? label;

  @override
  Widget build(BuildContext context) {
    var digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 11 && digits.startsWith('0')) {
      digits = '234${digits.substring(1)}';
    }
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (label != null) Text(label!),
        OutlinedButton.icon(
          onPressed: () => openLink(Uri(scheme: 'tel', path: phone)),
          icon: const Icon(Icons.call_rounded, size: 16),
          label: Text(context.tr('Call')),
        ),
        OutlinedButton.icon(
          onPressed: () => openLink(Uri.https('wa.me', '/$digits')),
          icon: const Icon(Icons.chat_rounded, size: 16),
          label: const Text('WhatsApp'),
        ),
      ],
    );
  }
}

/// The centred, scrolling column every page here uses.
class PageColumn extends StatelessWidget {
  const PageColumn({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: ListView(padding: const EdgeInsets.all(16), children: children),
    ),
  );
}
