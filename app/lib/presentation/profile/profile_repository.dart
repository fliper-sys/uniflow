import 'package:supabase_flutter/supabase_flutter.dart';

import '../shop/shop_repository.dart';
import 'avatar_storage.dart';

abstract interface class ProfileRepository {
  /// The address of the user's picture, or null if they have none.
  Future<String?> photoUrl();
  Future<void> setPhoto(Photo photo);
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  Future<String?> _path() async {
    final row = await _client
        .from('profiles')
        .select('avatar_path')
        .eq('id', _userId)
        .maybeSingle();
    return row?['avatar_path'] as String?;
  }

  @override
  Future<String?> photoUrl() async {
    final path = await _path();
    return path == null ? null : avatarUrl(_client, path);
  }

  @override
  Future<void> setPhoto(Photo photo) async {
    final old = await _path();
    final path = await uploadAvatar(_client, _userId, 'profile', photo);
    await _client
        .from('profiles')
        .update({'avatar_path': path})
        .eq('id', _userId)
        .select('id')
        .single();
    await removeAvatar(_client, old);
  }
}
