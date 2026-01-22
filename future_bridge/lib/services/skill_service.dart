import 'database_helper.dart';

class SkillService {
  final _db = DatabaseHelper();

  Future<List<Map<String, dynamic>>> getStudentSkills(int studentId) async {
    try {
      final result = await _db.query(
        '''
        SELECT s.name, ss.proficiency 
        FROM student_skills ss
        JOIN skills s ON ss.skill_id = s.id
        WHERE ss.student_id = @studentId
        ''',
        params: {'studentId': studentId},
      );
      
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get student skills error: $e');
      return [];
    }
  }
  
  Future<List<Map<String, dynamic>>> getAllSkills() async {
     try {
      final result = await _db.query('SELECT * FROM skills ORDER BY name');
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get all skills error: $e');
      return [];
    }
  }

  Future<bool> addSkill(String name) async {
    try {
      // Check duplicate
      final check = await _db.query('SELECT id FROM skills WHERE name = @name', params: {'name': name});
      if (check.isNotEmpty) return true;

      await _db.query('INSERT INTO skills (name) VALUES (@name)', params: {'name': name});
      return true;
    } catch (e) {
      print('Add skill error: $e');
      return false;
    }
  }

  Future<bool> addStudentSkill(int studentId, int skillId, int proficiency) async {
    try {
      // Check duplicate
      final check = await _db.query(
        'SELECT * FROM student_skills WHERE student_id = @studentId AND skill_id = @skillId',
        params: {'studentId': studentId, 'skillId': skillId},
      );
      
      if (check.isNotEmpty) {
        // Update if exists
        await _db.query(
          'UPDATE student_skills SET proficiency = @proficiency WHERE student_id = @studentId AND skill_id = @skillId',
          params: {'studentId': studentId, 'skillId': skillId, 'proficiency': proficiency},
        );
      } else {
        await _db.query(
          'INSERT INTO student_skills (student_id, skill_id, proficiency) VALUES (@studentId, @skillId, @proficiency)',
          params: {'studentId': studentId, 'skillId': skillId, 'proficiency': proficiency},
        );
      }
      return true;
    } catch (e) {
      print('Add student skill error: $e');
      return false;
    }
  }

  Future<bool> deleteStudentSkill(int studentId, int skillId) async {
    try {
      await _db.query(
        'DELETE FROM student_skills WHERE student_id = @studentId AND skill_id = @skillId',
        params: {'studentId': studentId, 'skillId': skillId},
      );
      return true;
    } catch (e) {
      print('Delete student skill error: $e');
      return false;
    }
  }
}
