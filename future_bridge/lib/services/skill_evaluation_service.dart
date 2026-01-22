import 'database_helper.dart';

class SkillEvaluationService {
  final _db = DatabaseHelper();

  /// Get all approved students
  Future<List<Map<String, dynamic>>> getStudents() async {
    try {
      final result = await _db.query('''
        SELECT u.id, u.full_name, u.email
        FROM users u
        JOIN students s ON u.id = s.user_id
        WHERE s.status = 'approved'
        ORDER BY u.full_name
      ''');
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get students error: $e');
      return [];
    }
  }

  /// Get skills for a student based on their enrolled courses
  Future<List<Map<String, dynamic>>> getStudentSkills(int studentId) async {
    try {
      final result = await _db.query('''
        SELECT DISTINCT s.id, s.name, c.code as course_code
        FROM student_courses sc
        JOIN course_skills cs ON sc.course_id = cs.course_id
        JOIN skills s ON cs.skill_id = s.id
        LEFT JOIN courses c ON sc.course_id = c.id
        WHERE sc.student_id = @studentId
        ORDER BY s.name
      ''', params: {'studentId': studentId});
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get student skills error: $e');
      return [];
    }
  }

  /// Get all evaluations by a company
  Future<List<Map<String, dynamic>>> getCompanyEvaluations(int companyId) async {
    try {
      final result = await _db.query('''
        SELECT se.*, u.full_name as student_name, s.name as skill_name
        FROM skill_evaluations se
        JOIN users u ON se.student_id = u.id
        JOIN skills s ON se.skill_id = s.id
        WHERE se.company_id = @companyId
        ORDER BY se.created_at DESC
      ''', params: {'companyId': companyId});
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get company evaluations error: $e');
      return [];
    }
  }

  /// Add a skill evaluation
  Future<bool> addEvaluation(int companyId, int studentId, int skillId, int level, String? notes) async {
    try {
      await _db.query('''
        INSERT INTO skill_evaluations (company_id, student_id, skill_id, level, notes)
        VALUES (@companyId, @studentId, @skillId, @level, @notes)
      ''', params: {
        'companyId': companyId,
        'studentId': studentId,
        'skillId': skillId,
        'level': level,
        'notes': notes,
      });
      return true;
    } catch (e) {
      print('Add evaluation error: $e');
      return false;
    }
  }

  /// Delete an evaluation
  Future<bool> deleteEvaluation(int evaluationId, int companyId) async {
    try {
      await _db.query(
        'DELETE FROM skill_evaluations WHERE id = @id AND company_id = @companyId',
        params: {'id': evaluationId, 'companyId': companyId},
      );
      return true;
    } catch (e) {
      print('Delete evaluation error: $e');
      return false;
    }
  }
}
