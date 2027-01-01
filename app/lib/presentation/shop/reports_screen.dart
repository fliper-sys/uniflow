import 'package:flutter/material.dart';

import '../../theme/art.dart';
import '../orders/receipt_screen.dart';
import 'shop_repository.dart';

/// Open complaints between buyers and vendors, for admins.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.repository});

  final ShopRepository repository;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<Report>? _reports;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final reports = await widget.repository.openReports();
      if (mounted) setState(() => _reports = reports);
    } catch (_) {
      if (mounted) {
        setState(() {
          _reports ??= const [];
          _error = 'That did not work. Please try again.';
        });
      }
    }
  }

  Future<void> _close(Report report, bool dismissed) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.closeReport(report.id, dismissed: dismissed);
    } catch (_) {
      _error = 'That did not work. Please try again.';
    }
    if (!mounted) return;
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final reports = _reports;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: reports == null
          ? const LogoLoader()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) Text(_error!),
                if (reports.isEmpty) const Text('No reports are waiting.'),
                for (final report in reports)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            report.reason,
                            style: theme.textTheme.titleLarge,
                          ),
                          Text(
                            'About the '
                            '${report.aboutVendor ? 'vendor' : 'buyer'} · '
                            'from ${report.reporterName ?? 'a user'}',
                          ),
                          if (report.details case final details?) ...[
                            const SizedBox(height: 8),
                            Text(details),
                          ],
                          const Divider(height: 24),
                          SelectableText(
                            'Shop: ${report.vendorName}\n'
                            'Buyer: ${report.buyerName ?? 'Unknown'} · '
                            '${report.buyerPhone ?? ''}\n'
                            'Order: ${orderCode(report.orderId)}',
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: _busy
                                    ? null
                                    : () => _close(report, true),
                                child: const Text('Dismiss'),
                              ),
                              const SizedBox(width: 10),
                              FilledButton(
                                onPressed: _busy
                                    ? null
                                    : () => _close(report, false),
                                child: const Text('Mark resolved'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
