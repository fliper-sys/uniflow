import 'package:supabase_flutter/supabase_flutter.dart';

import 'enrolment_repository.dart';

class AdminProgramme extends Option {
  const AdminProgramme(super.id, super.name, {required this.published});

  final bool published;
}

class AdminCatalogue {
  const AdminCatalogue({
    required this.categories,
    required this.departments,
    required this.programmes,
  });

  final List<Option> categories;
  final List<Option> departments;
  final List<AdminProgramme> programmes;
}

/// Permission is enforced by Row Level Security, not by this class.
abstract interface class CatalogueRepository {
  Future<List<Option>> adminInstitutions();
  Future<AdminCatalogue> load(String institutionId);
  Future<void> addDepartment(String institutionId, String name);
  Future<void> addProgramme({
    required String institutionId,
    required String name,
    required String categoryId,
    String? departmentId,
    int? durationYears,
  });
  Future<void> setPublished(String programmeId, bool published);
  Future<List<Option>> levels(String programmeId);
  Future<void> addLevel(String programmeId, String label);
  Future<void> generateYearLevels(String programmeId);
}

class SupabaseCatalogueRepository implements CatalogueRepository {
  SupabaseCatalogueRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  List<Option> _options(List<Map<String, dynamic>> rows, [String key = 'name']) {
    return [
      for (final row in rows) Option(row['id'] as String, row[key] as String),
    ];
  }

  @override
  Future<List<Option>> adminInstitutions() async {
    final memberships = await _client
        .from('institution_memberships')
        .select('institution_id')
        .eq('user_id', _userId)
        .eq('status', 'approved')
        .inFilter('role', ['institution_admin', 'platform_admin']);
    if (memberships.isEmpty) return const [];
    final rows = await _client
        .from('institutions')
        .select('id, name')
        .inFilter('id', [
          for (final row in memberships) row['institution_id'] as String,
        ])
        .order('name', ascending: true);
    return _options(rows);
  }

  @override
  Future<AdminCatalogue> load(String institutionId) async {
    final categories = await _client
        .from('programme_categories')
        .select('id, name')
        .eq('institution_id', institutionId)
        .eq('status', 'active')
        .order('sort_order', ascending: true);
    final departments = await _client
        .from('departments')
        .select('id, name')
        .eq('institution_id', institutionId)
        .eq('status', 'active')
        .order('name', ascending: true);
    final programmes = await _client
        .from('programmes')
        .select('id, name, status')
        .eq('institution_id', institutionId)
        .order('name', ascending: true);
    return AdminCatalogue(
      categories: _options(categories),
      departments: _options(departments),
      programmes: [
        for (final row in programmes)
          AdminProgramme(
            row['id'] as String,
            row['name'] as String,
            published: row['status'] == 'active',
          ),
      ],
    );
  }

  @override
  Future<void> addDepartment(String institutionId, String name) async {
    await _client.from('departments').insert({
      'institution_id': institutionId,
      'name': name,
    });
  }

  @override
  Future<void> addProgramme({
    required String institutionId,
    required String name,
    required String categoryId,
    String? departmentId,
    int? durationYears,
  }) async {
    await _client.from('programmes').insert({
      'institution_id': institutionId,
      'name': name,
      'category_id': categoryId,
      'department_id': departmentId,
      'duration_years': durationYears,
    });
  }

  @override
  Future<void> setPublished(String programmeId, bool published) async {
    // single() makes a change blocked by Row Level Security fail loudly.
    await _client
        .from('programmes')
        .update({'status': published ? 'active' : 'draft'})
        .eq('id', programmeId)
        .select('id')
        .single();
  }

  @override
  Future<List<Option>> levels(String programmeId) async {
    final rows = await _client
        .from('programme_levels')
        .select('id, label')
        .eq('programme_id', programmeId)
        .order('sequence', ascending: true);
    return _options(rows, 'label');
  }

  @override
  Future<void> addLevel(String programmeId, String label) async {
    final last = await _client
        .from('programme_levels')
        .select('sequence')
        .eq('programme_id', programmeId)
        .order('sequence', ascending: false)
        .limit(1);
    await _client.from('programme_levels').insert({
      'programme_id': programmeId,
      'label': label,
      'sequence': last.isEmpty ? 1 : (last.first['sequence'] as int) + 1,
    });
  }

  @override
  Future<void> generateYearLevels(String programmeId) async {
    await _client.rpc<dynamic>(
      'generate_default_year_levels',
      params: {'target_programme': programmeId},
    );
  }
}
