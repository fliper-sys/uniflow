import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import 'order_repository.dart';
import '../../theme/art.dart';

/// A vendor chooses when students pay.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.repository,
    required this.shopId,
  });

  final OrderRepository repository;
  final String shopId;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _details = TextEditingController();
  String _mode = 'on_delivery';
  bool _loading = true;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final (mode, details) = await widget.repository.paymentSettings(
        widget.shopId,
      );
      if (!mounted) return;
      setState(() {
        _mode = mode;
        _details.text = details ?? '';
        _loading = false;
        _message = null;
      });
    } catch (_) {
      // Stay locked so saved settings are not overwritten by the defaults.
      if (mounted) {
        setState(() => _message = 'That did not work. Please try again.');
      }
    }
  }

  Future<void> _save() async {
    final details = _details.text.trim();
    if (_mode != 'on_delivery' && details.isEmpty) {
      setState(() => _message = 'Enter where students should pay.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    var message = 'Saved';
    try {
      await widget.repository.setPayment(_mode, details);
    } catch (_) {
      message = 'That did not work. Please try again.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Payment options'))),
      body: _loading
          ? Center(
              child: _message == null
                  ? const LogoLoader()
                  : FilledButton(
                      onPressed: _load,
                      child: Text(context.tr('Try again')),
                    ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (mode, label) in const [
                      ('on_delivery', 'Pay on delivery'),
                      ('before', 'Pay before service'),
                      ('both', 'Student chooses'),
                    ])
                      ChoiceChip(
                        label: Text(context.tr(label)),
                        selected: _mode == mode,
                        onSelected: (_) => setState(() => _mode = mode),
                      ),
                  ],
                ),
                if (_mode != 'on_delivery') ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _details,
                    maxLines: 3,
                    maxLength: 300,
                    decoration: InputDecoration(
                      labelText: context.tr('Bank, account name and number'),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(context.tr('Save')),
                ),
                if (_message != null) Text(context.tr(_message!)),
              ],
            ),
    );
  }
}
