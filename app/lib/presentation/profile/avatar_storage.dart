import 'package:supabase_flutter/supabase_flutter.dart';

import '../shop/shop_repository.dart';

/// Profile and shop photos share one public bucket, in a folder per user.
const avatarBucket = 'avatars';

String avatarUrl(SupabaseClient client, String path) =>
    client.storage.from(avatarBucket).getPublicUrl(path);

/// Uploads under a new name, so nobody is shown a cached old picture.
Future<String> uploadAvatar(
  SupabaseClient client,
  String userId,
  String kind,
  Photo photo,
) async {
  final path =
      '$userId/$kind-${DateTime.now().microsecondsSinceEpoch}.${photo.extension}';
  await client.storage
      .from(avatarBucket)
      .uploadBinary(
        path,
        photo.bytes,
        fileOptions: FileOptions(
          contentType: photo.extension == 'jpg'
              ? 'image/jpeg'
              : 'image/${photo.extension}',
        ),
      );
  return path;
}

/// Tidies up a replaced picture. Failure only leaves an unused file behind.
Future<void> removeAvatar(SupabaseClient client, String? path) async {
  if (path == null) return;
  try {
    await client.storage.from(avatarBucket).remove([path]);
  } catch (_) {}
}
