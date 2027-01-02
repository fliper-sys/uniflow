import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/language.dart';
import 'shop_repository.dart';

const productCategories = [
  'Food',
  'Fashion',
  'Books',
  'Electronics',
  'Beauty',
  'Nails',
  'Hair',
  'Makeup',
  'Tailoring',
  'Photography',
  'Services',
  'Other',
];

/// What the vendor chose. A null [product] asks for it to be deleted.
typedef ProductEdit = ({ShopProduct? product, Photo? photo});

/// A full page for adding a product or changing anything about it.
class ProductEditor extends StatefulWidget {
  const ProductEditor({super.key, this.product});

  final ShopProduct? product;

  @override
  State<ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<ProductEditor> {
  final _form = GlobalKey<FormState>();
  late final _old = widget.product;
  late final _name = TextEditingController(text: _old?.name);
  late final _price = TextEditingController(text: _old?.price.toString());
  late final _description = TextEditingController(text: _old?.description);
  late final _discount = TextEditingController(
    text: (_old?.discount ?? 0) == 0 ? '' : '${_old!.discount}',
  );
  late final _stock = TextEditingController(text: _old?.stock?.toString());
  late String _category = productCategories.contains(_old?.category)
      ? _old!.category
      : 'Other';
  late bool _published = _old?.published ?? true;
  late bool _inMarket = _old?.inMarket ?? true;
  late bool _counted = _old?.stock != null;
  late bool _service = _old?.isService ?? false;
  late int _duration = _old?.duration ?? 60;
  late String? _imageUrl = _old?.imageUrl;
  Photo? _photo;
  String? _photoError;

  @override
  void dispose() {
    for (final controller in [_name, _price, _description, _discount, _stock]) {
      controller.dispose();
    }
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

  void _step(int change) {
    final now = int.tryParse(_stock.text.trim()) ?? 0;
    setState(() => _stock.text = '${(now + change).clamp(0, 100000)}');
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final description = _description.text.trim();
    final stock = _counted && !_service
        ? int.parse(_stock.text.trim())
        : null;
    final duration = _service ? _duration : null;
    Navigator.pop<ProductEdit>(context, (
      product: ShopProduct(
        id: _old?.id,
        name: _name.text.trim(),
        category: _category,
        price: int.parse(_price.text.trim()),
        description: description.isEmpty ? null : description,
        imageUrl: _imageUrl,
        published: _published,
        discount: int.tryParse(_discount.text.trim()) ?? 0,
        stock: stock,
        inMarket: _inMarket,
        // Left alone unless changed, so sales made meanwhile are kept.
        stockEdited: stock != _old?.stock,
        marketEdited: _inMarket != (_old?.inMarket ?? true),
        isService: _service,
        duration: duration,
        serviceEdited:
            _service != (_old?.isService ?? false) ||
            duration != _old?.duration,
      ),
      photo: _photo,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final photo = _photo;
    final address = _imageUrl;
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(_old == null ? 'Add product' : 'Edit product')),
        actions: [
          if (_old != null)
            IconButton(
              tooltip: context.tr('Delete'),
              onPressed: () => Navigator.pop<ProductEdit>(context, (
                product: null,
                photo: null,
              )),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: colors.secondaryContainer,
                    borderRadius: BorderRadius.circular(24),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _pick,
                      child: SizedBox(
                        height: 190,
                        child: photo != null
                            ? Image.memory(photo.bytes, fit: BoxFit.cover)
                            : address != null
                            ? Image.network(
                                address,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.broken_image_outlined,
                                  size: 40,
                                ),
                              )
                            : const Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 48,
                              ),
                      ),
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: _pick,
                        icon: const Icon(Icons.photo_outlined, size: 18),
                        label: Text(context.tr('Choose photo')),
                      ),
                      if (photo != null || address != null)
                        TextButton.icon(
                          onPressed: () => setState(() {
                            _photo = null;
                            _imageUrl = null;
                          }),
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: Text(context.tr('Remove photo')),
                        ),
                    ],
                  ),
                  if (_photoError != null) Text(context.tr(_photoError!)),
                  gap,
                  TextFormField(
                    controller: _name,
                    maxLength: 80,
                    decoration: InputDecoration(
                      labelText: context.tr('Product name'),
                    ),
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? context.tr('Required')
                        : null,
                  ),
                  gap,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: context.tr('Price (₦)'),
                          ),
                          validator: (value) {
                            final price = int.tryParse(value?.trim() ?? '');
                            return price == null ||
                                    price <= 0 ||
                                    price > 100000000
                                ? context.tr('Enter a valid price')
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _discount,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: context.tr('Discount % (optional)'),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            final discount = int.tryParse(text);
                            return text.isEmpty ||
                                    (discount != null &&
                                        discount >= 0 &&
                                        discount <= 90)
                                ? null
                                : context.tr('Enter 0 to 90');
                          },
                        ),
                      ),
                    ],
                  ),
                  gap,
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: context.tr('Category'),
                    ),
                    items: [
                      for (final category in productCategories)
                        DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                    ],
                    onChanged: (value) => _category = value ?? 'Other',
                  ),
                  gap,
                  TextFormField(
                    controller: _description,
                    maxLength: 500,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: context.tr('Description'),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _service,
                    onChanged: (value) => setState(() => _service = value),
                    title: Text(context.tr('This is a booked service')),
                    subtitle: Text(
                      context.tr(
                        'For nails, hair and the like. Customers pick a time.',
                      ),
                    ),
                  ),
                  if (_service)
                    DropdownButtonFormField<int>(
                      initialValue: _duration,
                      decoration: InputDecoration(
                        labelText: context.tr('How long it takes'),
                      ),
                      items: [
                        for (final minutes in {
                          15, 30, 45, 60, 90, 120, 180, 240, 360, 480, //
                          _duration,
                        }.toList()..sort())
                          DropdownMenuItem(
                            value: minutes,
                            child: Text('$minutes min'),
                          ),
                      ],
                      onChanged: (value) => _duration = value ?? 60,
                    ),
                  if (!_service)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _counted,
                    onChanged: (value) => setState(() {
                      _counted = value;
                      if (value && _stock.text.isEmpty) _stock.text = '1';
                    }),
                    title: Text(context.tr('Track quantity')),
                    subtitle: Text(
                      context.tr('Orders reduce it. At 0 it shows as sold out.'),
                    ),
                  ),
                  if (_counted && !_service)
                    Row(
                      children: [
                        IconButton.outlined(
                          tooltip: context.tr('Less'),
                          onPressed: () => _step(-1),
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _stock,
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: context.tr('Quantity'),
                            ),
                            validator: (value) {
                              final count = int.tryParse(value?.trim() ?? '');
                              return count == null ||
                                      count < 0 ||
                                      count > 100000
                                  ? context.tr('Enter a valid number')
                                  : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.outlined(
                          tooltip: context.tr('More'),
                          onPressed: () => _step(1),
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _published,
                    onChanged: (value) => setState(() => _published = value),
                    title: Text(context.tr('Visible to customers')),
                    subtitle: Text(context.tr('Off keeps it as a draft.')),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _published && _inMarket,
                    onChanged: _published
                        ? (value) => setState(() => _inMarket = value)
                        : null,
                    title: Text(context.tr('Show on market screen')),
                    subtitle: Text(
                      context.tr('Off shows it only on your shop page.'),
                    ),
                  ),
                  gap,
                  FilledButton(
                    onPressed: _save,
                    child: Text(context.tr('Save')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
