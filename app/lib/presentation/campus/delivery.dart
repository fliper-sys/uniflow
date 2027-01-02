import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import '../../theme/status_sheet.dart';
import '../../theme/widgets.dart';
import '../profile/photo_picker.dart';
import '../shop/shop_repository.dart' show Photo;
import 'campus_repository.dart';
import 'form_kit.dart';

/// Where a student signs up to carry orders and works through the jobs.
class DeliverScreen extends StatefulWidget {
  const DeliverScreen({super.key, required this.repository});

  final CampusRepository repository;

  @override
  State<DeliverScreen> createState() => _DeliverScreenState();
}

class _DeliverScreenState extends State<DeliverScreen> {
  Deliverer? _me;
  List<DeliveryJob> _jobs = const [];
  bool _admin = false;
  bool _loaded = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final me = await widget.repository.myDeliverer();
      final jobs = me?.status == 'approved'
          ? await widget.repository.deliveryJobs()
          : const <DeliveryJob>[];
      var admin = false;
      try {
        admin = await widget.repository.isAdmin();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _me = me;
        _jobs = jobs;
        _admin = admin;
        _loaded = true;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _act(Future<void> Function() task) async {
    await runWithStatus(
      context,
      working: 'Saving',
      busy: 'Saving…',
      task: task,
    );
    if (mounted) await _load();
  }

  Future<void> _push(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Deliveries'))),
      body: !_loaded
          ? _failed
                ? ErrorState(onRetry: _load)
                : const LogoLoader()
          : RefreshIndicator(
              onRefresh: _load,
              child: PageColumn(
                children: [
                  if (_admin)
                    MenuTile(
                      icon: const Icon(Icons.how_to_reg_rounded),
                      label: 'Approve deliverers',
                      onTap: () => _push(
                        DelivererApprovals(repository: widget.repository),
                      ),
                    ),
                  if (me == null || me.status == 'rejected')
                    ..._invite(context, me != null)
                  else if (me.status == 'pending')
                    EmptyState(
                      context.tr(
                        'Your details are waiting for an admin to check them.',
                      ),
                    )
                  else
                    ..._work(context, me),
                ],
              ),
            ),
    );
  }

  List<Widget> _invite(BuildContext context, bool rejected) => [
    const SizedBox(height: 12),
    const Center(child: Art('basket', height: 150, float: true)),
    const SizedBox(height: 14),
    Text(
      context.tr('Earn by delivering'),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall,
    ),
    Text(
      context.tr(
        'Carry orders from vendors to students for a fee you choose.',
      ),
      textAlign: TextAlign.center,
    ),
    if (rejected)
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          context.tr('Your last request was not approved. You can send again.'),
          textAlign: TextAlign.center,
        ),
      ),
    const SizedBox(height: 16),
    FilledButton(
      onPressed: () =>
          _push(DelivererSignUp(repository: widget.repository)),
      child: Text(context.tr('Register to deliver')),
    ),
  ];

  List<Widget> _work(BuildContext context, Deliverer me) {
    final theme = Theme.of(context);
    return [
      Card(
        child: Column(
          children: [
            SwitchListTile(
              value: me.available,
              onChanged: (on) => _act(
                () => widget.repository.updateDeliverer(me.fee, me.areas, on),
              ),
              title: Text(context.tr('Available for deliveries')),
              subtitle: Text('₦${me.fee} · ${me.areas}'),
            ),
            TextButton.icon(
              onPressed: () => _editFee(me),
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: Text(context.tr('Change fee and areas')),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (_jobs.isEmpty)
        EmptyState(context.tr('Delivery requests appear here.')),
      for (final job in _jobs)
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        job.items,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    StatusPill(job.status),
                  ],
                ),
                Text('${context.tr('Fee')}: ₦${job.fee}'),
                const SizedBox(height: 8),
                _Stop(
                  Icons.storefront_rounded,
                  '${job.vendorName} · ${job.pickup}',
                ),
                _Stop(Icons.place_rounded, job.dropoff),
                if (job.vendorPhone case final phone?)
                  ContactButtons(phone: phone, label: context.tr('Vendor')),
                if (job.buyerPhone case final phone?)
                  ContactButtons(phone: phone, label: context.tr('Buyer')),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (status, label) in switch (job.status) {
                      'requested' => const [
                        ('accepted', 'Accept'),
                        ('declined', 'Decline'),
                      ],
                      'accepted' => const [('collected', 'Mark collected')],
                      'collected' => const [('delivered', 'Mark delivered')],
                      _ => const <(String, String)>[],
                    })
                      FilledButton.tonal(
                        onPressed: () => _act(
                          () => widget.repository.setDeliveryStatus(
                            job.id,
                            status,
                          ),
                        ),
                        child: Text(context.tr(label)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ];
  }

  Future<void> _editFee(Deliverer me) async {
    final fee = TextEditingController(text: '${me.fee}');
    final areas = TextEditingController(text: me.areas);
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: fee,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.tr('Fee (₦)')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: areas,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: context.tr('Areas you cover'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Save')),
          ),
        ],
      ),
    );
    final amount = int.tryParse(fee.text.trim());
    final places = areas.text.trim();
    if (save != true || !mounted) return;
    if (amount == null || amount < 0 || amount > 20000 || places.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Enter a valid number'))),
      );
      return;
    }
    await _act(
      () => widget.repository.updateDeliverer(amount, places, me.available),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

/// The registration form for a deliverer.
class DelivererSignUp extends StatefulWidget {
  const DelivererSignUp({super.key, required this.repository});

  final CampusRepository repository;

  @override
  State<DelivererSignUp> createState() => _DelivererSignUpState();
}

class _DelivererSignUpState extends State<DelivererSignUp> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _number = TextEditingController();
  final _department = TextEditingController();
  final _level = TextEditingController();
  final _fee = TextEditingController(text: '200');
  final _areas = TextEditingController();
  List<(String, String)> _institutions = const [];
  String? _institution;
  Photo? _card;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.repository.institutions();
      if (!mounted) return;
      setState(() {
        _institutions = list;
        _institution ??= list.firstOrNull?.$1;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in [
      _name, _phone, _number, _department, _level, _fee, _areas, //
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final photo = await pickPhoto(maxWidth: 1600);
      if (photo != null && mounted) setState(() => _card = photo);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('We could not open that photo.'))),
        );
      }
    }
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final card = _card;
    final institution = _institution;
    if (card == null || institution == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('Add a photo of your student ID card.')),
        ),
      );
      return;
    }
    final outcome = await runWithStatus(
      context,
      working: 'Sending your details',
      busy: 'Sending…',
      successTitle: 'Sent for approval',
      task: () => widget.repository.applyAsDeliverer(
        institution,
        Deliverer(
          fullName: _name.text.trim(),
          phone: _phone.text.replaceAll(RegExp(r'[^0-9]'), ''),
          studentNumber: _number.text.trim(),
          department: _department.text.trim(),
          level: _level.text.trim(),
          fee: int.parse(_fee.text.trim()),
          areas: _areas.text.trim(),
        ),
        card,
      ),
    );
    if (outcome != StatusOutcome.failed && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Register to deliver'))),
    body: Form(
      key: _form,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormSection(
                  step: 1,
                  title: 'About you',
                  children: [
                    AppField(_name, 'Full name', min: 3),
                    AppField(
                      _phone,
                      'Phone number',
                      keyboard: TextInputType.phone,
                      check: (v) {
                        final n = v.replaceAll(RegExp(r'[^0-9]'), '').length;
                        return n >= 10 && n <= 15
                            ? null
                            : 'Enter a valid number';
                      },
                    ),
                    AppField(_number, 'Student number'),
                    AppField(_department, 'Department or programme', min: 2),
                    AppField(_level, 'Level (for example ND1)', max: 20),
                    if (_institutions.length > 1)
                      DropdownButtonFormField<String>(
                        initialValue: _institution,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: context.tr('Institution'),
                        ),
                        items: [
                          for (final (id, name) in _institutions)
                            DropdownMenuItem(value: id, child: Text(name)),
                        ],
                        onChanged: (v) => _institution = v,
                      ),
                    OutlinedButton.icon(
                      onPressed: _pick,
                      icon: Icon(
                        _card == null
                            ? Icons.badge_outlined
                            : Icons.check_circle_rounded,
                      ),
                      label: Text(
                        context.tr(
                          _card == null
                              ? 'Add photo of student ID card'
                              : 'ID card added',
                        ),
                      ),
                    ),
                  ],
                ),
                FormSection(
                  step: 2,
                  title: 'Your delivery',
                  children: [
                    AppField(
                      _fee,
                      'Fee (₦)',
                      keyboard: TextInputType.number,
                      check: (v) {
                        final fee = int.tryParse(v);
                        return fee != null && fee >= 0 && fee <= 20000
                            ? null
                            : 'Enter a valid number';
                      },
                    ),
                    AppField(
                      _areas,
                      'Areas you cover',
                      min: 2,
                      max: 200,
                      hint: 'For example: hostels, main gate',
                    ),
                  ],
                ),
                FilledButton(
                  onPressed: _send,
                  child: Text(context.tr('Send for approval')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Admins check a student's ID before they can carry orders.
class DelivererApprovals extends StatefulWidget {
  const DelivererApprovals({super.key, required this.repository});

  final CampusRepository repository;

  @override
  State<DelivererApprovals> createState() => _DelivererApprovalsState();
}

class _DelivererApprovalsState extends State<DelivererApprovals> {
  List<Deliverer>? _pending;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.repository.pendingDeliverers();
      if (mounted) {
        setState(() {
          _pending = list;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _review(Deliverer d, bool approve) async {
    await runWithStatus(
      context,
      working: 'Saving',
      busy: 'Saving…',
      task: () =>
          widget.repository.reviewDeliverer(d.userId, approve: approve),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final pending = _pending;
    return Scaffold(
      appBar: AppBar(title: const Text('Approve deliverers')),
      body: pending == null
          ? _failed
                ? ErrorState(onRetry: _load)
                : const LogoLoader()
          : PageColumn(
              children: [
                if (pending.isEmpty) const Text('Nobody is waiting.'),
                for (final d in pending)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.fullName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${d.studentNumber} · ${d.department} · ${d.level}',
                          ),
                          SelectableText(d.phone),
                          if (d.idCardUrl case final url?)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Image.network(
                                url,
                                height: 180,
                                errorBuilder: (_, _, _) =>
                                    const Text('Could not load the ID card.'),
                              ),
                            ),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () => _review(d, false),
                                child: const Text('Reject'),
                              ),
                              FilledButton(
                                onPressed: () => _review(d, true),
                                child: const Text('Approve'),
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

/// Picks a deliverer for an accepted order.
class ChooseDelivererScreen extends StatefulWidget {
  const ChooseDelivererScreen({
    super.key,
    required this.repository,
    required this.orderId,
  });

  final CampusRepository repository;
  final String orderId;

  @override
  State<ChooseDelivererScreen> createState() => _ChooseDelivererState();
}

class _ChooseDelivererState extends State<ChooseDelivererScreen> {
  final _pickup = TextEditingController();
  List<Deliverer>? _list;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pickup.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await widget.repository.availableDeliverers(widget.orderId);
      if (!mounted) return;
      setState(() {
        _list = list;
        _failed = false;
        if (_pickup.text.isEmpty) {
          _pickup.text = list.firstOrNull?.pickup ?? '';
        }
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _ask(Deliverer d) async {
    final spot = _pickup.text.trim();
    if (spot.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Say where to collect it.'))),
      );
      return;
    }
    final outcome = await runWithStatus(
      context,
      working: 'Asking for delivery',
      busy: 'Sending…',
      successTitle: 'Request sent',
      successMessage: 'You will see when they accept it.',
      task: () => widget.repository.requestDelivery(
        widget.orderId,
        d.userId,
        spot,
      ),
    );
    if (outcome != StatusOutcome.failed && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Get a deliverer'))),
      body: list == null
          ? _failed
                ? ErrorState(onRetry: _load)
                : const LogoLoader()
          : PageColumn(
              children: [
                TextField(
                  controller: _pickup,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: context.tr('Collect from'),
                    prefixIcon: const Icon(Icons.storefront_rounded),
                  ),
                ),
                Text(
                  context.tr(
                    'You pay the delivery fee to the deliverer directly.',
                  ),
                ),
                const SizedBox(height: 10),
                if (list.isEmpty)
                  EmptyState(context.tr('No deliverer is available now.')),
                for (final d in list)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.directions_bike_rounded),
                      ),
                      title: Text(d.fullName),
                      subtitle: Text('${d.areas} · ₦${d.fee}'),
                      trailing: FilledButton.tonal(
                        onPressed: () => _ask(d),
                        child: Text(context.tr('Choose')),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
