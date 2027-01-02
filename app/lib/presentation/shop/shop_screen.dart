import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/language.dart';
import '../enrolment/enrolment_repository.dart';
import '../market/share_shop.dart';
import '../orders/order_repository.dart';
import '../orders/orders_screen.dart';
import '../orders/payment_screen.dart';
import '../orders/zones_screen.dart';
import 'shop_repository.dart';
import '../../theme/art.dart';
import '../../theme/status_sheet.dart';
import '../../theme/anim.dart';
import '../../theme/photo_avatar.dart';
import '../../theme/svg_icon.dart';
import '../profile/photo_picker.dart';

/// Turns a local number such as 0801... into the 234801... form WhatsApp needs.
String? whatsappNumber(String input) {
  var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 11 && digits.startsWith('0')) {
    digits = '234${digits.substring(1)}';
  }
  return digits.length >= 10 && digits.length <= 15 ? digits : null;
}

class MyShopScreen extends StatefulWidget {
  const MyShopScreen({super.key, required this.repository, this.orders});

  final ShopRepository repository;
  final OrderRepository? orders;

  @override
  State<MyShopScreen> createState() => _MyShopScreenState();
}

class _MyShopScreenState extends State<MyShopScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _whatsapp = TextEditingController();
  final _fullName = TextEditingController();
  final _studentNumber = TextEditingController();
  final _department = TextEditingController();
  final _level = TextEditingController();
  Photo? _idCard;

  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _formError;
  Shop? _shop;
  List<Option> _institutions = const [];
  String? _institutionId;
  List<ShopProduct> _products = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _whatsapp.dispose();
    _fullName.dispose();
    _studentNumber.dispose();
    _department.dispose();
    _level.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final shop = await widget.repository.myShop();
      var institutions = const <Option>[];
      var products = const <ShopProduct>[];
      if (shop == null) {
        institutions = await widget.repository.institutions();
      } else if (shop.status == 'approved') {
        products = await widget.repository.products(shop.id);
      } else if (shop.status == 'rejected' || shop.needsDetails) {
        _name.text = shop.name;
        _bio.text = shop.bio ?? '';
        _whatsapp.text = shop.whatsapp ?? '';
        if (shop.applicant case final applicant?) {
          _fullName.text = applicant.fullName;
          _studentNumber.text = applicant.studentNumber;
          _department.text = applicant.department;
          _level.text = applicant.level;
        }
      }
      if (!mounted) return;
      setState(() {
        _shop = shop;
        _institutions = institutions;
        if (institutions.length == 1) _institutionId = institutions.first.id;
        _products = products;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'We could not load your shop. Check your connection.';
        });
      }
    }
  }

  Future<void> _run(
    Future<void> Function() action, {
    String working = 'Saving your changes',
    String busy = 'Saving…',
    String? successTitle,
    String? successMessage,
  }) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    await runWithStatus(
      context,
      working: working,
      busy: busy,
      task: () async {
        await action();
        if (mounted) await _load();
      },
      successTitle: successTitle,
      successMessage: successMessage,
      failure: 'That did not work. Please try again.',
    );
    if (!mounted) return;
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _changePhoto() async {
    setState(() => _error = null);
    try {
      final photo = await pickPhoto();
      if (photo == null || !mounted) return;
      await _run(
        () => widget.repository.setShopPhoto(photo),
        working: 'Uploading your photo',
        busy: 'Uploading…',
        successTitle: 'Photo updated',
      );
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'We could not open that photo.');
    }
  }

  Widget _shopPhoto(Shop shop) => Center(
    child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PhotoAvatar(
        url: shop.photoUrl,
        radius: 44,
        label: context.tr('Change shop photo'),
        onTap: _busy ? null : _changePhoto,
        child: const SvgIcon(SvgIcon.shop, size: 36),
      ),
    ),
  );

  Future<void> _pickIdCard() async {
    setState(() => _formError = null);
    try {
      // Larger than other photos, so the writing on the card stays readable.
      final photo = await pickPhoto(maxWidth: 1600);
      if (photo != null && mounted) setState(() => _idCard = photo);
    } on FormatException catch (error) {
      if (mounted) setState(() => _formError = error.message);
    } catch (_) {
      if (mounted) setState(() => _formError = 'We could not open that photo.');
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_idCard == null && _shop?.applicant == null) {
      setState(() => _formError = 'Add a photo of your student ID card.');
      return;
    }
    final name = _name.text.trim();
    final bio = _bio.text.trim();
    final number = whatsappNumber(_whatsapp.text)!;
    final details = Applicant(
      fullName: _fullName.text.trim(),
      studentNumber: _studentNumber.text.trim(),
      department: _department.text.trim(),
      level: _level.text.trim(),
    );
    await _run(
      () => widget.repository.apply(
        _institutionId,
        name,
        bio,
        number,
        details,
        _idCard,
      ),
      working: 'Sending your application',
      busy: 'Sending…',
      successTitle: 'Application sent',
      successMessage: 'Your shop will open once it is approved.',
    );
  }

  List<Widget> _studentFields(Shop? shop) {
    Widget field(TextEditingController controller, String label, int max) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: controller,
            maxLength: max,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.tr(label),
              counterText: '',
            ),
            validator: (value) => (value?.trim().isEmpty ?? true)
                ? context.tr('Required')
                : null,
          ),
        );
    final chosen = _idCard != null;
    return [
      Text(
        context.tr('Your student details'),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Text(context.tr('Only you and your school admins can see these.')),
      const SizedBox(height: 12),
      field(_fullName, 'Full name', 80),
      field(_studentNumber, 'Student ID or matric number', 40),
      field(_department, 'Department or programme', 80),
      field(_level, 'Level (for example ND1)', 20),
      OutlinedButton.icon(
        onPressed: _busy ? null : _pickIdCard,
        icon: Icon(
          chosen ? Icons.check_circle_rounded : Icons.badge_outlined,
        ),
        label: Text(
          context.tr(
            chosen
                ? 'ID card added. Tap to change'
                : shop?.applicant != null
                ? 'Replace ID card photo'
                : 'Add student ID card photo',
          ),
        ),
      ),
      if (chosen)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(_idCard!.bytes, height: 140, fit: BoxFit.cover),
          ),
        ),
    ];
  }

  Future<void> _pay(int months) async {
    await _run(
      () async {
        final url = await widget.repository.checkout(months);
        if (!await launchUrl(url, webOnlyWindowName: '_self')) {
          throw StateError('Could not open payment page');
        }
      },
      working: 'Opening secure payment',
      busy: 'Opening…',
    );
  }

  Future<void> _edit([ShopProduct? product]) async {
    final shop = _shop!;
    final result = await showDialog<(ShopProduct, Photo?)>(
      context: context,
      builder: (_) => _ProductDialog(product: product),
    );
    if (result == null || !mounted) return;
    await _run(
      () => widget.repository.saveProduct(shop.id, result.$1, result.$2),
      successTitle: 'Saved',
    );
  }

  Future<void> _delete(ShopProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Delete product?')),
        content: Text(product.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => widget.repository.deleteProduct(product.id!));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('My shop'))),
      body: _loading
          ? const LogoLoader()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (_error != null) ...[
                      Text(context.tr(_error!)),
                      TextButton(
                        onPressed: _load,
                        child: Text(context.tr('Try again')),
                      ),
                    ],
                    ..._content(context),
                  ],
                ),
              ),
            ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final shop = _shop;
    final titles = Theme.of(context).textTheme;
    if (shop == null || shop.status == 'rejected' || shop.needsDetails) {
      return [
        const Center(child: Motion(Anim.rocket, height: 150, times: 2)),
        Text(context.tr('Open your shop'), style: titles.headlineMedium),
        const SizedBox(height: 8),
        Text(
          context.tr(
            shop == null
                ? 'Free for 2 weeks after approval, then ₦300 a month.'
                : shop.needsDetails
                ? 'Add your student details so your shop can be approved.'
                : 'Your shop was not approved. Update it and send it again.',
          ),
        ),
        const SizedBox(height: 16),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (shop == null) ...[
                DropdownButtonFormField<String>(
                  initialValue: _institutionId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: context.tr('Institution'),
                  ),
                  items: [
                    for (final option in _institutions)
                      DropdownMenuItem(
                        value: option.id,
                        child: Text(option.name),
                      ),
                  ],
                  onChanged: (value) => _institutionId = value,
                  validator: (value) =>
                      value == null ? context.tr('Required') : null,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _name,
                maxLength: 60,
                decoration: InputDecoration(labelText: context.tr('Shop name')),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? context.tr('Required')
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _bio,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: context.tr('What do you sell?'),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _whatsapp,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: context.tr('WhatsApp number'),
                ),
                validator: (value) => whatsappNumber(value ?? '') == null
                    ? context.tr('Enter a valid number')
                    : null,
              ),
              const SizedBox(height: 20),
              ..._studentFields(shop),
              const SizedBox(height: 20),
              if (_formError case final message?) ...[
                Text(
                  context.tr(message),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 8),
              ],
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(context.tr('Send application')),
              ),
            ],
          ),
        ),
      ];
    }
    if (shop.status != 'approved') {
      return [
        _shopPhoto(shop),
        if (shop.status == 'pending')
          const Center(child: Motion(Anim.teamwork, height: 220, times: 2)),
        Text(shop.name, style: titles.headlineMedium),
        const SizedBox(height: 8),
        Text(
          context.tr(
            shop.status == 'pending'
                ? 'Your application is waiting for approval.'
                : 'Your shop is suspended.',
          ),
        ),
      ];
    }

    final paid = shop.paidUntil;
    final until = paid ?? shop.trialEndsAt;
    return [
      _shopPhoto(shop),
      Text(shop.name, style: titles.headlineMedium),
      const SizedBox(height: 8),
      Text(
        shop.live && until != null
            ? '${context.tr(paid == null ? 'Free until' : 'Paid until')} '
                  '${until.day}/${until.month}/${until.year}'
            : context.tr('Your shop is hidden. Pay to show it again.'),
      ),
      if (shop.live) ...[
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => showShareShop(
              context,
              shopId: shop.id,
              name: shop.name,
              photoUrl: shop.photoUrl,
            ),
            icon: const Icon(Icons.share_rounded, size: 18),
            label: Text(context.tr('Share my shop')),
          ),
        ),
      ],
      const SizedBox(height: 12),
      Text(context.tr('₦300 a month')),
      Wrap(
        spacing: 8,
        children: [
          for (final months in const [1, 6, 12])
            OutlinedButton(
              onPressed: _busy ? null : () => _pay(months),
              child: Text(
                '$months ${context.tr('months')} · ₦${months * 300}',
              ),
            ),
        ],
      ),
      TextButton(onPressed: _load, child: Text(context.tr('I have paid, refresh'))),
      if (widget.orders case final orders?) ...[
        FutureBuilder<List<DeliveryZone>>(
          future: orders.zones(shop.id),
          builder: (context, snapshot) {
            if (snapshot.data?.isEmpty != true) return const SizedBox.shrink();
            return Card(
              child: ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text(
                  context.tr('Students cannot order yet. Add a delivery area.'),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ZonesScreen(repository: orders, shopId: shop.id),
                    ),
                  );
                  if (mounted) setState(() {});
                },
              ),
            );
          },
        ),
        const Divider(height: 32),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  OrdersScreen(repository: orders, shopId: shop.id),
            ),
          ),
          icon: const Icon(Icons.receipt_long_outlined),
          label: Text(context.tr('Shop orders')),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  ZonesScreen(repository: orders, shopId: shop.id),
            ),
          ),
          icon: const Icon(Icons.local_shipping_outlined),
          label: Text(context.tr('Delivery areas')),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  PaymentScreen(repository: orders, shopId: shop.id),
            ),
          ),
          icon: const Icon(Icons.payments_outlined),
          label: Text(context.tr('Payment options')),
        ),
      ],
      const Divider(height: 32),
      FilledButton.icon(
        onPressed: _busy ? null : () => _edit(),
        icon: const Icon(Icons.add_a_photo_outlined),
        label: Text(context.tr('Add product')),
      ),
      for (final product in _products)
        ListTile(
          title: Text(product.name),
          subtitle: Text(
            '₦${product.price} · ${product.category}'
            '${product.published ? '' : ' · ${context.tr('Hidden')}'}',
          ),
          onTap: _busy ? null : () => _edit(product),
          trailing: IconButton(
            tooltip: context.tr('Delete'),
            onPressed: _busy ? null : () => _delete(product),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ),
    ];
  }
}

const _categories = [
  'Food',
  'Fashion',
  'Books',
  'Electronics',
  'Beauty',
  'Services',
  'Other',
];

class _ProductDialog extends StatefulWidget {
  const _ProductDialog({this.product});

  final ShopProduct? product;

  @override
  State<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<_ProductDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price = TextEditingController(
    text: widget.product?.price.toString(),
  );
  late final _description = TextEditingController(
    text: widget.product?.description,
  );
  late final _discount = TextEditingController(
    text: (widget.product?.discount ?? 0) == 0
        ? ''
        : '${widget.product!.discount}',
  );
  late String _category = _categories.contains(widget.product?.category)
      ? widget.product!.category
      : 'Other';
  late bool _published = widget.product?.published ?? true;
  Photo? _photo;
  String? _photoError;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    _discount.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final name = file.name.toLowerCase();
      final extension = name.endsWith('.png')
          ? 'png'
          : name.endsWith('.webp')
          ? 'webp'
          : 'jpg';
      if (!mounted) return;
      setState(() {
        final tooBig = bytes.length > 3 * 1024 * 1024;
        _photo = tooBig ? null : Photo(bytes, extension);
        _photoError = tooBig ? 'Choose a photo under 3 MB.' : null;
      });
    } catch (_) {
      if (mounted) setState(() => _photoError = 'We could not open that photo.');
    }
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final description = _description.text.trim();
    Navigator.pop(context, (
      ShopProduct(
        id: widget.product?.id,
        name: _name.text.trim(),
        category: _category,
        price: int.parse(_price.text.trim()),
        description: description.isEmpty ? null : description,
        imageUrl: widget.product?.imageUrl,
        published: _published,
        discount: int.tryParse(_discount.text.trim()) ?? 0,
      ),
      _photo,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return AlertDialog(
      scrollable: true,
      title: Text(
        context.tr(widget.product == null ? 'Add product' : 'Edit product'),
      ),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (photo != null)
              Image.memory(photo.bytes, height: 120, fit: BoxFit.cover),
            TextButton.icon(
              onPressed: _pick,
              icon: const Icon(Icons.photo_outlined),
              label: Text(context.tr('Choose photo')),
            ),
            if (_photoError != null) Text(context.tr(_photoError!)),
            TextFormField(
              controller: _name,
              maxLength: 80,
              decoration: InputDecoration(labelText: context.tr('Product name')),
              validator: (value) => (value?.trim().isEmpty ?? true)
                  ? context.tr('Required')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.tr('Price (₦)')),
              validator: (value) {
                final price = int.tryParse(value?.trim() ?? '');
                return price == null || price <= 0 || price > 100000000
                    ? context.tr('Enter a valid price')
                    : null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _discount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: context.tr('Discount % (optional)'),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                final discount = int.tryParse(text);
                return text.isEmpty ||
                        (discount != null && discount >= 0 && discount <= 90)
                    ? null
                    : context.tr('Enter 0 to 90');
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(labelText: context.tr('Category')),
              items: [
                for (final category in _categories)
                  DropdownMenuItem(value: category, child: Text(category)),
              ],
              onChanged: (value) => _category = value ?? 'Other',
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _description,
              maxLength: 500,
              maxLines: 3,
              decoration: InputDecoration(labelText: context.tr('Description')),
            ),
            SwitchListTile(
              value: _published,
              onChanged: (value) => setState(() => _published = value),
              title: Text(context.tr('Show in market')),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Cancel')),
        ),
        TextButton(onPressed: _save, child: Text(context.tr('Save'))),
      ],
    );
  }
}

/// Admin list of shops waiting for approval.
class ShopApplicationsScreen extends StatefulWidget {
  const ShopApplicationsScreen({super.key, required this.repository});

  final ShopRepository repository;

  @override
  State<ShopApplicationsScreen> createState() => _ShopApplicationsScreenState();
}

class _ShopApplicationsScreenState extends State<ShopApplicationsScreen> {
  List<Shop>? _shops;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final shops = await widget.repository.pendingShops();
      if (mounted) setState(() => _shops = shops);
    } catch (_) {
      if (mounted) {
        setState(() {
          _shops = const [];
          _error = 'That did not work. Please try again.';
        });
      }
    }
  }

  Future<void> _review(Shop shop, bool approve) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.review(shop.id, approve: approve);
    } catch (_) {
      _error = 'That did not work. Please try again.';
    }
    if (!mounted) return;
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final shops = _shops;
    return Scaffold(
      appBar: AppBar(title: const Text('Shop applications')),
      body: shops == null
          ? const LogoLoader()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) Text(_error!),
                if (shops.isEmpty) const Text('No applications are waiting.'),
                for (final shop in shops)
                  _ApplicationCard(
                    shop: shop,
                    busy: _busy,
                    onReview: (approve) => _review(shop, approve),
                  ),
              ],
            ),
    );
  }
}

/// One application: the shop asked for and who is asking.
class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({
    required this.shop,
    required this.busy,
    required this.onReview,
  });

  final Shop shop;
  final bool busy;
  final ValueChanged<bool> onReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final applicant = shop.applicant;
    final card = applicant?.idCardUrl;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(shop.name, style: theme.textTheme.titleLarge),
            if (shop.bio case final bio?) Text(bio),
            if (shop.whatsapp case final number?) Text('WhatsApp: $number'),
            const Divider(height: 24),
            if (applicant == null)
              Text(
                'No student details yet. The student is asked for them under '
                'My shop.',
                style: TextStyle(color: theme.colorScheme.error),
              )
            else ...[
              SelectableText(
                'Name: ${applicant.fullName}\n'
                'Student ID: ${applicant.studentNumber}\n'
                'Department: ${applicant.department}\n'
                'Level: ${applicant.level}',
              ),
              const SizedBox(height: 12),
              if (card == null)
                const Text('The ID card photo could not be loaded.')
              else
                GestureDetector(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => Dialog(
                      child: InteractiveViewer(
                        maxScale: 5,
                        child: Image.network(card),
                      ),
                    ),
                  ),
                  child: Semantics(
                    button: true,
                    label: 'View student ID card',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        card,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Text(
                          'The ID card photo could not be loaded.',
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : () => onReview(false),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Reject'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: busy || applicant == null
                      ? null
                      : () => onReview(true),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Approve'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
