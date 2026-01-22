import '../models/course.dart';
import 'database_helper.dart';

class CourseService {
  final _db = DatabaseHelper();

  Future<List<Course>> getAllCourses() async {
    try {
      final result = await _db.query('SELECT * FROM courses ORDER BY level ASC, code ASC');
      
      return result.map((row) => Course.fromMap(row.toColumnMap())).toList();
    } catch (e) {
      print('Get courses error: $e');
      return [];
    }
  }

  Future<List<Course>> searchCourses(String query) async {
    try {
      final result = await _db.query(
        '''
        SELECT * FROM courses 
        WHERE title ILIKE @query OR code ILIKE @query OR description ILIKE @query
        ORDER BY level ASC, code ASC
        ''',
        params: {'query': '%$query%'},
      );
      return result.map((row) => Course.fromMap(row.toColumnMap())).toList();
    } catch (e) {
      print('Search courses error: $e');
      return [];
    }
  }

  Future<bool> addCourse(Course course, int collegeId) async {
    try {
      await _db.query(
        'INSERT INTO courses (college_id, code, title, level, description, skills_covered) VALUES (@collegeId, @code, @title, @level, @description, @skillsCovered)',
        params: {
          'collegeId': collegeId,
          'code': course.code,
          'title': course.title,
          'level': course.level,
          'description': course.description,
          'skillsCovered': course.skillsCovered,
        },
      );
      return true;
    } catch (e) {
      print('Add course error: $e');
      return false;
    }
  }

  Future<bool> updateCourse(Course course) async {
    try {
      await _db.query(
        'UPDATE courses SET code = @code, title = @title, level = @level, description = @description, skills_covered = @skillsCovered WHERE id = @id',
        params: {
          'id': course.id,
          'code': course.code,
          'title': course.title,
          'level': course.level,
          'description': course.description,
          'skillsCovered': course.skillsCovered,
        },
      );
      return true;
    } catch (e) {
      print('Update course error: $e');
      return false;
    }
  }

  Future<bool> deleteCourse(int id) async {
    try {
      await _db.query('DELETE FROM courses WHERE id = @id', params: {'id': id});
      return true;
    } catch (e) {
      print('Delete course error: $e');
      return false;
    }
  }
}
