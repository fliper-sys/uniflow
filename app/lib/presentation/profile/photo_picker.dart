import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../shop/shop_repository.dart';

const maxPhotoBytes = 3 * 1024 * 1024;

/// A photo from the gallery, or null if none was chosen. Throws a
/// [FormatException] when it is too big to upload.
Future<Photo?> pickPhoto({double maxWidth = 800}) async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: maxWidth,
    imageQuality: 82,
  );
  if (file == null) return null;
  final Uint8List bytes = await file.readAsBytes();
  if (bytes.length > maxPhotoBytes) {
    throw const FormatException('Choose a photo under 3 MB.');
  }
  final name = file.name.toLowerCase();
  return Photo(
    bytes,
    name.endsWith('.png')
        ? 'png'
        : name.endsWith('.webp')
        ? 'webp'
        : 'jpg',
  );
}
