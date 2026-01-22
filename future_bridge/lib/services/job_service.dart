import 'database_helper.dart';

class JobService {
  final _db = DatabaseHelper();

  Future<List<Map<String, dynamic>>> getAllJobs() async {
    final result = await _db.query(
      '''
      SELECT j.*, c.company_name 
      FROM jobs j
      JOIN companies c ON j.company_id = c.user_id
      ORDER BY j.created_at DESC
      '''
    );
    
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<bool> applyToJob(int jobId, int studentId) async {
    try {
      // Check if already applied
      final check = await _db.query(
        'SELECT id FROM job_applications WHERE job_id = @jobId AND student_id = @studentId',
        params: {'jobId': jobId, 'studentId': studentId},
      );
      
      if (check.isNotEmpty) return true; // Already applied, consider success or specific error

      await _db.query(
        'INSERT INTO job_applications (job_id, student_id) VALUES (@jobId, @studentId)',
        params: {'jobId': jobId, 'studentId': studentId},
      );
      return true;
    } catch (e) {
      print('Apply job error: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> searchJobs(String query) async {
    try {
      final result = await _db.query(
        '''
        SELECT j.*, c.company_name 
        FROM jobs j
        JOIN companies c ON j.company_id = c.user_id
        WHERE j.title ILIKE @query OR j.description ILIKE @query OR c.company_name ILIKE @query
        ORDER BY j.created_at DESC
        ''',
        params: {'query': '%$query%'},
      );
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Search jobs error: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getJobsByCompany(int companyId) async {
    try {
      final result = await _db.query(
        '''
        SELECT j.*, c.company_name 
        FROM jobs j
        JOIN companies c ON j.company_id = c.user_id
        WHERE j.company_id = @companyId
        ORDER BY j.created_at DESC
        ''',
        params: {'companyId': companyId},
      );
      return result.map((row) => row.toColumnMap()).toList();
    } catch (e) {
      print('Get company jobs error: $e');
      return [];
    }
  }

  Future<bool> addJob({
    required int companyId,
    required String title,
    required String description,
    String? requiredMajor,
  }) async {
    try {
      await _db.query(
        'INSERT INTO jobs (company_id, title, description, required_major) VALUES (@companyId, @title, @description, @requiredMajor)',
        params: {
          'companyId': companyId,
          'title': title,
          'description': description,
          'requiredMajor': requiredMajor,
        },
      );
      return true;
    } catch (e) {
      print('Add job error: $e');
      return false;
    }
  }

  Future<bool> updateJob({
    required int id,
    required String title,
    required String description,
    String? requiredMajor,
  }) async {
    try {
      await _db.query(
        'UPDATE jobs SET title = @title, description = @description, required_major = @requiredMajor WHERE id = @id',
        params: {
          'id': id,
          'title': title,
          'description': description,
          'requiredMajor': requiredMajor,
        },
      );
      return true;
    } catch (e) {
      print('Update job error: $e');
      return false;
    }
  }

  Future<bool> deleteJob(int id) async {
    try {
      await _db.query('DELETE FROM jobs WHERE id = @id', params: {'id': id});
      return true;
    } catch (e) {
      print('Delete job error: $e');
      return false;
    }
  }
}
