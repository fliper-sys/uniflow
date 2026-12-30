import 'package:supabase_flutter/supabase_flutter.dart';

class PastPaper {
  const PastPaper({
    required this.id,
    required this.courseCode,
    required this.courseTitle,
    required this.year,
    required this.hasText,
    this.levelLabel,
    this.filePath,
  });

  final String id;
  final String courseCode;
  final String courseTitle;
  final int year;
  final bool hasText;
  final String? levelLabel;
  final String? filePath;
}

abstract interface class PapersRepository {
  Future<List<PastPaper>> papers();
  Future<Uri> fileLink(String filePath);
}

class SupabasePapersRepository implements PapersRepository {
  SupabasePapersRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PastPaper>> papers() async {
    final rows = await _client
        .from('past_papers')
        .select(
          'id, course_code, course_title, year, level_label, file_path, has_text',
        )
        .eq('status', 'published')
        .order('course_code', ascending: true)
        .order('year', ascending: false);
    return [
      for (final row in rows)
        PastPaper(
          id: row['id'] as String,
          courseCode: row['course_code'] as String,
          courseTitle: row['course_title'] as String,
          year: row['year'] as int,
          hasText: row['has_text'] as bool,
          levelLabel: row['level_label'] as String?,
          filePath: row['file_path'] as String?,
        ),
    ];
  }

  @override
  Future<Uri> fileLink(String filePath) async {
    final url = await _client.storage
        .from('past-papers')
        .createSignedUrl(filePath, 600);
    return Uri.parse(url);
  }
}
