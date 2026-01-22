import 'database_helper.dart';

class ExperienceService {
  final _db = DatabaseHelper();

  Future<List<Map<String, dynamic>>> getStudentExperiences(int studentId) async {
    try {
      final result = await _db.query(
        'SELECT * FROM user_experiences WHERE student_id = @studentId ORDER BY start_date DESC',
        params: {'studentId': studentId},
      );
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get experiences error: $e');
      return [];
    }
  }

  Future<bool> addExperience({
    required int studentId,
    required String title,
    required String companyName,
    required DateTime startDate,
    DateTime? endDate,
    String? description,
  }) async {
    try {
      await _db.query(
        '''
        INSERT INTO user_experiences (student_id, title, company_name, start_date, end_date, description)
        VALUES (@studentId, @title, @companyName, @startDate, @endDate, @description)
        ''',
        params: {
          'studentId': studentId,
          'title': title,
          'companyName': companyName,
          'startDate': startDate,
          'endDate': endDate,
          'description': description,
        },
      );
      return true;
    } catch (e) {
      print('Add experience error: $e');
      return false;
    }
  }

  Future<bool> deleteExperience(int id) async {
    try {
      await _db.query('DELETE FROM user_experiences WHERE id = @id', params: {'id': id});
      return true;
    } catch (e) {
      print('Delete experience error: $e');
      return false;
    }
  }
}
