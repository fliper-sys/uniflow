import 'package:supabase_flutter/supabase_flutter.dart';

class Option {
  const Option(this.id, this.name);

  final String id;
  final String name;
}

class Programme extends Option {
  const Programme(super.id, super.name, {this.departmentId});

  final String? departmentId;
}

class Catalogue {
  const Catalogue({required this.departments, required this.programmes});

  final List<Option> departments;
  final List<Programme> programmes;
}

class Enrolment {
  const Enrolment({required this.programmeName, required this.status});

  final String programmeName;

  /// One of the database `review_status` values.
  final String status;
}

abstract interface class EnrolmentRepository {
  Future<Enrolment?> currentEnrolment();
  Future<List<Option>> institutions();
  Future<Catalogue> catalogue(String institutionId);
  Future<List<Option>> levels(String programmeId);
  Future<void> submit({
    required String institutionId,
    required String programmeId,
    String? levelId,
  });
}

class SupabaseEnrolmentRepository implements EnrolmentRepository {
  SupabaseEnrolmentRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  @override
  Future<Enrolment?> currentEnrolment() async {
    final rows = await _client
        .from('student_enrolments')
        .select('programme_id, status')
        .eq('user_id', _userId)
        .isFilter('ended_at', null)
        .order('created_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;

    // Row Level Security hides programmes that are no longer active.
    final programme = await _client
        .from('programmes')
        .select('name')
        .eq('id', rows.first['programme_id'] as String)
        .maybeSingle();
    return Enrolment(
      programmeName: programme?['name'] as String? ?? 'Your programme',
      status: rows.first['status'] as String,
    );
  }

  @override
  Future<List<Option>> institutions() async {
    final rows = await _client
        .from('institutions')
        .select('id, name')
        .inFilter('status', ['pilot', 'active'])
        .order('name', ascending: true);
    return [
      for (final row in rows)
        Option(row['id'] as String, row['name'] as String),
    ];
  }

  @override
  Future<Catalogue> catalogue(String institutionId) async {
    final departments = await _client
        .from('departments')
        .select('id, name')
        .eq('institution_id', institutionId)
        .eq('status', 'active')
        .order('name', ascending: true);
    final programmes = await _client
        .from('programmes')
        .select('id, name, department_id')
        .eq('institution_id', institutionId)
        .eq('status', 'active')
        .order('name', ascending: true);
    return Catalogue(
      departments: [
        for (final row in departments)
          Option(row['id'] as String, row['name'] as String),
      ],
      programmes: [
        for (final row in programmes)
          Programme(
            row['id'] as String,
            row['name'] as String,
            departmentId: row['department_id'] as String?,
          ),
      ],
    );
  }

  @override
  Future<List<Option>> levels(String programmeId) async {
    final rows = await _client
        .from('programme_levels')
        .select('id, label')
        .eq('programme_id', programmeId)
        .eq('is_active', true)
        .order('sequence', ascending: true);
    return [
      for (final row in rows)
        Option(row['id'] as String, row['label'] as String),
    ];
  }

  @override
  Future<void> submit({
    required String institutionId,
    required String programmeId,
    String? levelId,
  }) async {
    await _client.from('student_enrolments').insert({
      'institution_id': institutionId,
      'user_id': _userId,
      'programme_id': programmeId,
      'level_id': levelId,
    });
  }
}
