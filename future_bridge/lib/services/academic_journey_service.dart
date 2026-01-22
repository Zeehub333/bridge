import 'database_helper.dart';

class AcademicJourneyService {
  final _db = DatabaseHelper();

  /// Get student's enrolled courses grouped by academic year
  Future<Map<int, List<Map<String, dynamic>>>> getStudentCoursesByYear(int studentId) async {
    try {
      final result = await _db.query('''
        SELECT sc.*, c.code, c.title, c.description, c.level
        FROM student_courses sc
        JOIN courses c ON sc.course_id = c.id
        WHERE sc.student_id = @studentId
        ORDER BY sc.academic_year, sc.semester
      ''', params: {'studentId': studentId});
      
      Map<int, List<Map<String, dynamic>>> coursesByYear = {};
      
      for (var row in result) {
        final map = row.toColumnMap();
        final year = map['academic_year'] as int;
        coursesByYear.putIfAbsent(year, () => []);
        
        // Get skills for this course
        final skills = await getCourseSkills(map['course_id'] as int, studentId);
        map['skills'] = skills;
        
        coursesByYear[year]!.add(map);
      }
      
      return coursesByYear;
    } catch (e) {
      print('Get student courses error: $e');
      return {};
    }
  }

  /// Get skills linked to a course with evaluations
  Future<List<Map<String, dynamic>>> getCourseSkills(int courseId, int studentId) async {
    try {
      final result = await _db.query('''
        SELECT s.id, s.name,
               (SELECT level FROM skill_evaluations 
                WHERE student_id = @studentId AND skill_id = s.id 
                ORDER BY created_at DESC LIMIT 1) as evaluation_level,
               (SELECT c.company_name FROM skill_evaluations se 
                JOIN companies c ON se.company_id = c.user_id
                WHERE se.student_id = @studentId AND se.skill_id = s.id 
                ORDER BY se.created_at DESC LIMIT 1) as evaluator_name
        FROM course_skills cs
        JOIN skills s ON cs.skill_id = s.id
        WHERE cs.course_id = @courseId
      ''', params: {'courseId': courseId, 'studentId': studentId});
      
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get course skills error: $e');
      return [];
    }
  }

  /// Get all skill evaluations for a student
  Future<List<Map<String, dynamic>>> getStudentEvaluations(int studentId) async {
    try {
      final result = await _db.query('''
        SELECT se.*, s.name as skill_name, c.company_name
        FROM skill_evaluations se
        JOIN skills s ON se.skill_id = s.id
        JOIN companies c ON se.company_id = c.user_id
        WHERE se.student_id = @studentId
        ORDER BY se.created_at DESC
      ''', params: {'studentId': studentId});
      
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get student evaluations error: $e');
      return [];
    }
  }

  /// Get available courses not yet enrolled by student
  Future<List<Map<String, dynamic>>> getAvailableCourses(int studentId) async {
    try {
      final result = await _db.query('''
        SELECT c.id, c.code, c.title, c.level FROM courses c
        WHERE c.id NOT IN (SELECT course_id FROM student_courses WHERE student_id = @studentId)
        ORDER BY c.level, c.code
      ''', params: {'studentId': studentId});
      
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get available courses error: $e');
      return [];
    }
  }

  /// Add a course to student's journey
  Future<bool> addCourseToJourney(int studentId, int courseId, int academicYear, int semester, String? grade) async {
    try {
      await _db.query('''
        INSERT INTO student_courses (student_id, course_id, academic_year, semester, grade, status)
        VALUES (@studentId, @courseId, @year, @semester, @grade, 'completed')
        ON CONFLICT (student_id, course_id) DO NOTHING
      ''', params: {
        'studentId': studentId,
        'courseId': courseId,
        'year': academicYear,
        'semester': semester,
        'grade': grade,
      });
      return true;
    } catch (e) {
      print('Add course to journey error: $e');
      return false;
    }
  }

  /// Get journey statistics
  Future<Map<String, int>> getJourneyStats(int studentId) async {
    try {
      // Total courses
      final coursesResult = await _db.query(
        'SELECT COUNT(*) as count FROM student_courses WHERE student_id = @id',
        params: {'id': studentId}
      );
      int totalCourses = coursesResult.first.toColumnMap()['count'] ?? 0;

      // Total unique skills
      final skillsResult = await _db.query('''
        SELECT COUNT(DISTINCT cs.skill_id) as count
        FROM student_courses sc
        JOIN course_skills cs ON sc.course_id = cs.course_id
        WHERE sc.student_id = @id
      ''', params: {'id': studentId});
      int totalSkills = skillsResult.first.toColumnMap()['count'] ?? 0;

      // Total evaluations
      final evalsResult = await _db.query(
        'SELECT COUNT(*) as count FROM skill_evaluations WHERE student_id = @id',
        params: {'id': studentId}
      );
      int totalEvaluations = evalsResult.first.toColumnMap()['count'] ?? 0;

      return {
        'courses': totalCourses,
        'skills': totalSkills,
        'evaluations': totalEvaluations,
      };
    } catch (e) {
      print('Get journey stats error: $e');
      return {'courses': 0, 'skills': 0, 'evaluations': 0};
    }
  }
}
