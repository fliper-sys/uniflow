import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/anim.dart';
import '../../theme/art.dart';

const _networks = ['MTN', 'Airtel', 'Glo', '9mobile'];
const _amounts = [100, 200, 500, 1000, 2000];

/// Screens only. No money is taken until a top-up provider is connected.
class AirtimeScreen extends StatefulWidget {
  const AirtimeScreen({super.key});

  @override
  State<AirtimeScreen> createState() => _AirtimeScreenState();
}

class _AirtimeScreenState extends State<AirtimeScreen> {
  String _network = _networks.first;
  int? _amount;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('Airtime & data')),
          bottom: TabBar(
            tabs: [
              Tab(text: context.tr('Airtime')),
              Tab(text: context.tr('Data')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _form([
              Text(context.tr('Amount')),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final amount in _amounts)
                    ChoiceChip(
                      label: Text('₦$amount'),
                      selected: _amount == amount,
                      onSelected: (_) => setState(() => _amount = amount),
                    ),
                ],
              ),
            ]),
            _form([
              Text(context.tr('Data bundles will appear once a provider is connected.')),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _form(List<Widget> choices) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: Motion(Anim.logoPop, height: 120, times: 2)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final network in _networks)
              ChoiceChip(
                label: Text(network),
                selected: _network == network,
                onSelected: (_) => setState(() => _network = network),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          keyboardType: TextInputType.phone,
          maxLength: 11,
          decoration: InputDecoration(
            labelText: context.tr('Phone number'),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        ...choices,
        const SizedBox(height: 24),
        FilledButton(
          onPressed: null,
          child: Text(context.tr('Purchases coming soon')),
        ),
      ],
    );
  }
}
