import 'package:flutter/material.dart';

import '../../l10n/language.dart';
import '../../theme/art.dart';
import '../../theme/status_sheet.dart';
import '../market/market_repository.dart';
import 'campus_repository.dart';
import 'form_kit.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String clock(int hour, int minute) =>
    '${hour % 12 == 0 ? 12 : hour % 12}:${minute.toString().padLeft(2, '0')} '
    '${hour < 12 ? 'AM' : 'PM'}';

String whenLabel(BuildContext context, DateTime at) =>
    '${context.tr(_weekdays[at.weekday - 1])} ${at.day} '
    '${context.tr(_months[at.month - 1])}, ${clock(at.hour, at.minute)}';

/// Choosing a day and time for a service.
class BookServiceScreen extends StatefulWidget {
  const BookServiceScreen({
    super.key,
    required this.repository,
    required this.product,
    this.now,
  });

  final CampusRepository repository;
  final Product product;

  /// Fixed in tests.
  final DateTime? now;

  @override
  State<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends State<BookServiceScreen> {
  final _phone = TextEditingController();
  final _note = TextEditingController();
  late final DateTime _now = widget.now ?? DateTime.now();
  Hours? _hours;
  List<DateTime> _days = const [];
  DateTime? _day;
  List<DateTime>? _slots;
  DateTime? _slot;
  bool _failed = false;

  int get _minutes => widget.product.duration ?? 60;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final hours = await widget.repository.hours(widget.product.vendor.id);
      final days = [
        for (var i = 0; i < 21; i++)
          DateTime(_now.year, _now.month, _now.day + i),
      ].where((d) => hours.days.contains(d.weekday)).take(14).toList();
      if (!mounted) return;
      setState(() {
        _hours = hours;
        _days = days;
        _failed = false;
      });
      if (days.isNotEmpty) await _pick(days.first);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _pick(DateTime day) async {
    setState(() {
      _day = day;
      _slot = null;
      _slots = null;
    });
    try {
      final busy = await widget.repository.busyTimes(
        widget.product.vendor.id,
        day,
      );
      if (!mounted || _day != day) return;
      setState(() => _slots = _hours!.slots(day, _minutes, busy, _now));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _book() async {
    final slot = _slot;
    final phone = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (slot == null || phone.length < 10 || phone.length > 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              slot == null ? 'Choose a time.' : 'Enter a valid number',
            ),
          ),
        ),
      );
      return;
    }
    final outcome = await runWithStatus(
      context,
      working: 'Sending your booking',
      busy: 'Sending…',
      successTitle: 'Booking requested',
      successMessage: 'You will see it confirmed under My bookings.',
      task: () => widget.repository.book(
        widget.product.id,
        slot,
        phone,
        _note.text.trim(),
      ),
    );
    if (!mounted) return;
    if (outcome != StatusOutcome.failed) {
      Navigator.pop(context);
    } else {
      // Someone may have just taken the time.
      await _pick(_day!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = widget.product;
    final slots = _slots;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Book'))),
      body: _hours == null
          ? _failed
                ? ErrorState(onRetry: _load)
                : const LogoLoader()
          : PageColumn(
              children: [
                Text(product.name, style: theme.textTheme.headlineSmall),
                Text(
                  '${product.vendor.name} · ₦${product.finalPrice} · '
                  '$_minutes min',
                ),
                const SizedBox(height: 14),
                Text(context.tr('Day'), style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final day in _days)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            showCheckmark: false,
                            label: Text(
                              '${context.tr(_weekdays[day.weekday - 1])} '
                              '${day.day}',
                            ),
                            selected: _day == day,
                            onSelected: (_) => _pick(day),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(context.tr('Time'), style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (slots == null)
                  const Center(child: CircularProgressIndicator())
                else if (slots.isEmpty)
                  Text(context.tr('No free time that day. Try another.'))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final slot in slots)
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(clock(slot.hour, slot.minute)),
                          selected: _slot == slot,
                          onSelected: (_) => setState(() => _slot = slot),
                        ),
                    ],
                  ),
                const SizedBox(height: 18),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: context.tr('Phone number'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _note,
                  maxLength: 300,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: context.tr('Note (optional)'),
                  ),
                ),
                Text(
                  context.tr('You pay the provider directly.'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _book,
                  child: Text(
                    _slot == null
                        ? context.tr('Request booking')
                        : '${context.tr('Request')} · '
                              '${whenLabel(context, _slot!)}',
                  ),
                ),
              ],
            ),
    );
  }
}

/// Bookings a customer made, or, with [vendorId], those a provider received.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, required this.repository, this.vendorId});

  final CampusRepository repository;
  final String? vendorId;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  List<Booking>? _bookings;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await widget.repository.bookings(vendorId: widget.vendorId);
      if (mounted) {
        setState(() {
          _bookings = list;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _set(Booking booking, String status) async {
    await runWithStatus(
      context,
      working: 'Saving',
      busy: 'Saving…',
      task: () => widget.repository.setBookingStatus(booking.id, status),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final bookings = _bookings;
    final provider = widget.vendorId != null;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(provider ? 'Bookings' : 'My bookings')),
      ),
      body: bookings == null
          ? _failed
                ? ErrorState(onRetry: _load)
                : const LogoLoader()
          : RefreshIndicator(
              onRefresh: _load,
              child: PageColumn(
                children: [
                  if (bookings.isEmpty)
                    EmptyState(
                      context.tr(
                        provider
                            ? 'Bookings from customers appear here.'
                            : 'Services you book appear here.',
                      ),
                    ),
                  for (final booking in bookings)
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
                                    booking.serviceName,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                StatusPill(booking.status),
                              ],
                            ),
                            Text(
                              provider
                                  ? '₦${booking.price}'
                                  : '${booking.vendorName} · ₦${booking.price}',
                            ),
                            const SizedBox(height: 4),
                            Text(
                              whenLabel(context, booking.startsAt),
                              style: theme.textTheme.titleSmall,
                            ),
                            if (booking.note case final note?
                                when note.isNotEmpty)
                              Text(note),
                            if (provider) ...[
                              const SizedBox(height: 8),
                              ContactButtons(phone: booking.phone),
                            ],
                            Wrap(
                              spacing: 8,
                              children: [
                                if (provider && booking.status == 'requested')
                                  for (final (status, label) in const [
                                    ('confirmed', 'Confirm'),
                                    ('declined', 'Decline'),
                                  ])
                                    FilledButton.tonal(
                                      onPressed: () => _set(booking, status),
                                      child: Text(context.tr(label)),
                                    ),
                                if (provider && booking.status == 'confirmed')
                                  FilledButton.tonal(
                                    onPressed: () =>
                                        _set(booking, 'completed'),
                                    child: Text(context.tr('Mark completed')),
                                  ),
                                if (provider
                                    ? booking.status == 'confirmed'
                                    : booking.status == 'requested' ||
                                          booking.status == 'confirmed')
                                  TextButton(
                                    onPressed: () =>
                                        _set(booking, 'cancelled'),
                                    child: Text(context.tr('Cancel booking')),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// The days and hours a provider takes bookings.
class OpeningHoursScreen extends StatefulWidget {
  const OpeningHoursScreen({
    super.key,
    required this.repository,
    required this.vendorId,
  });

  final CampusRepository repository;
  final String vendorId;

  @override
  State<OpeningHoursScreen> createState() => _OpeningHoursScreenState();
}

class _OpeningHoursScreenState extends State<OpeningHoursScreen> {
  Set<int> _days = {};
  int _opens = 540;
  int _closes = 1080;
  bool _loaded = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final hours = await widget.repository.hours(widget.vendorId);
      if (!mounted) return;
      setState(() {
        _days = hours.days.toSet();
        _opens = hours.opens;
        _closes = hours.closes;
        _loaded = true;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _time(bool opening) async {
    final at = opening ? _opens : _closes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: at ~/ 60 % 24, minute: at % 60),
    );
    if (picked == null || !mounted) return;
    final minutes = picked.hour * 60 + picked.minute;
    setState(() => opening ? _opens = minutes : _closes = minutes);
  }

  Future<void> _save() async {
    if (_days.isEmpty || _opens >= _closes) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Check the days and hours.'))),
      );
      return;
    }
    final outcome = await runWithStatus(
      context,
      working: 'Saving',
      busy: 'Saving…',
      task: () => widget.repository.setHours(
        Hours(days: _days.toList()..sort(), opens: _opens, closes: _closes),
      ),
    );
    if (outcome != StatusOutcome.failed && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Opening hours'))),
    body: !_loaded
        ? _failed
              ? ErrorState(onRetry: _load)
              : const LogoLoader()
        : PageColumn(
            children: [
              Text(context.tr('Customers can book these days and hours.')),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (i, name) in _weekdays.indexed)
                    FilterChip(
                      label: Text(context.tr(name)),
                      selected: _days.contains(i + 1),
                      onSelected: (on) => setState(
                        () => on ? _days.add(i + 1) : _days.remove(i + 1),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              for (final (label, value, opening) in [
                ('Opens', _opens, true),
                ('Closes at', _closes, false),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr(label)),
                  trailing: Text(clock(value ~/ 60 % 24, value % 60)),
                  onTap: () => _time(opening),
                ),
              const SizedBox(height: 14),
              FilledButton(onPressed: _save, child: Text(context.tr('Save'))),
            ],
          ),
  );
}
