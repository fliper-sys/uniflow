import 'package:flutter/material.dart';

import '../../l10n/language.dart';

const _vendorReasons = [
  'Did not deliver',
  'Wrong or bad item',
  'Asked for extra money',
  'Rude or abusive',
  'Suspected scam',
  'Something else',
];

const _buyerReasons = [
  'Did not pay',
  'Could not be reached',
  'Fake order',
  'Rude or abusive',
  'Suspected scam',
  'Something else',
];

/// Asks why the other side of an order is being reported. Returns the reason
/// and any details, or null if the user changed their mind.
Future<(String, String)?> showReportSheet(
  BuildContext context, {
  required bool aboutVendor,
}) => showModalBottomSheet<(String, String)>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _ReportSheet(aboutVendor: aboutVendor),
);

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.aboutVendor});

  final bool aboutVendor;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _details = TextEditingController();
  String? _reason;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reason = _reason;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr(widget.aboutVendor ? 'Report vendor' : 'Report buyer'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(context.tr('Only school admins see your report.')),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option
                  in widget.aboutVendor ? _vendorReasons : _buyerReasons)
                ChoiceChip(
                  label: Text(context.tr(option)),
                  selected: reason == option,
                  onSelected: (_) => setState(() => _reason = option),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _details,
            maxLength: 500,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: context.tr('What happened? (optional)'),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: reason == null
                ? null
                : () =>
                      Navigator.pop(context, (reason, _details.text.trim())),
            child: Text(context.tr('Send report')),
          ),
        ],
      ),
    );
  }
}
