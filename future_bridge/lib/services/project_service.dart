import 'database_helper.dart';

class ProjectService {
  final _db = DatabaseHelper();

  Future<List<Map<String, dynamic>>> getStudentProjects(int studentId) async {
    try {
      final result = await _db.query(
        'SELECT * FROM student_projects WHERE student_id = @studentId ORDER BY created_at DESC',
        params: {'studentId': studentId},
      );
      
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get student projects error: $e');
      return [];
    }
  }

  Future<bool> addProject(int studentId, String title, String description) async {
    try {
      await _db.query(
        'INSERT INTO student_projects (student_id, title, description) VALUES (@studentId, @title, @description)',
        params: {
          'studentId': studentId, 
          'title': title, 
          'description': description
          // Note: File upload implementation would typically involve an API call or localized path storage
          // For this direct DB implementation, we'll store null for filenames initially
        },
      );
      return true;
    } catch (e) {
      print('Add project error: $e');
      return false;
    }
  }

  Future<bool> deleteProject(int projectId) async {
    try {
      await _db.query(
        'DELETE FROM student_projects WHERE id = @projectId',
        params: {'projectId': projectId},
      );
      return true;
    } catch (e) {
      print('Delete project error: $e');
      return false;
    }
  }
}
