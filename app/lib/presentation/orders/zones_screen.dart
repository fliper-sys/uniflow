import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import 'order_repository.dart';

class ZonesScreen extends StatefulWidget {
  const ZonesScreen({
    super.key,
    required this.repository,
    required this.shopId,
  });

  final OrderRepository repository;
  final String shopId;

  @override
  State<ZonesScreen> createState() => _ZonesScreenState();
}

class _ZonesScreenState extends State<ZonesScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(text: 'Within school');
  final _fee = TextEditingController();
  final _hours = TextEditingController();
  List<DeliveryZone> _zones = const [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run(null);
  }

  @override
  void dispose() {
    _name.dispose();
    _fee.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function()? change) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await change?.call();
      final zones = await widget.repository.zones(widget.shopId);
      if (mounted) _zones = zones;
    } catch (_) {
      _error = 'That did not work. Please try again.';
    }
    if (mounted) setState(() => _busy = false);
  }

  void _add() {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    final fee = int.parse(_fee.text.trim());
    final hours = int.parse(_hours.text.trim());
    _run(() async {
      await widget.repository.addZone(widget.shopId, name, fee, hours);
      _name.clear();
      _fee.clear();
      _hours.clear();
    });
  }

  String? _number(String? value, int min, int max) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number < min || number > max
        ? context.tr('Enter a valid number')
        : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Delivery areas'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final zone in _zones)
            ListTile(
              title: Text(zone.name),
              subtitle: Text(
                '₦${zone.fee} · ${zone.etaHours} ${context.tr('hours')}',
              ),
              trailing: IconButton(
                tooltip: context.tr('Delete'),
                onPressed: _busy
                    ? null
                    : () => _run(() => widget.repository.deleteZone(zone.id)),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ),
          if (_error != null) Text(context.tr(_error!)),
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: context.tr('Area name')),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? context.tr('Required')
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _fee,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('Transport cost (₦)'),
                  ),
                  validator: (value) => _number(value, 0, 1000000),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _hours,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('Delivery time in hours'),
                  ),
                  validator: (value) => _number(value, 1, 720),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _add,
                  child: Text(context.tr('Add delivery area')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
