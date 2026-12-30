import 'package:supabase_flutter/supabase_flutter.dart';

class PendingRequest {
  const PendingRequest({
    required this.id,
    required this.studentName,
    required this.programmeName,
    this.levelLabel,
  });

  final String id;
  final String studentName;
  final String programmeName;
  final String? levelLabel;
}

abstract interface class ReviewRepository {
  Future<bool> isAdmin();
  Future<List<PendingRequest>> pending();
  Future<void> review(String id, {required bool approve});
}

class SupabaseReviewRepository implements ReviewRepository {
  SupabaseReviewRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  /// Only controls what the app shows. The database enforces permission.
  @override
  Future<bool> isAdmin() async {
    final rows = await _client
        .from('institution_memberships')
        .select('id')
        .eq('user_id', _userId)
        .eq('status', 'approved')
        .inFilter('role', ['institution_admin', 'platform_admin'])
        .limit(1);
    return rows.isNotEmpty;
  }

  @override
  Future<List<PendingRequest>> pending() async {
    final rows = await _client.rpc<List<dynamic>>('pending_enrolments');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        PendingRequest(
          id: row['enrolment_id'] as String,
          studentName: row['student_name'] as String,
          programmeName: row['programme_name'] as String,
          levelLabel: row['level_label'] as String?,
        ),
    ];
  }

  @override
  Future<void> review(String id, {required bool approve}) async {
    await _client.rpc<void>(
      'review_enrolment',
      params: {'target_enrolment': id, 'approve': approve},
    );
  }
}
