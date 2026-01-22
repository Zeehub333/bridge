import 'database_helper.dart';

class AuthService {
  final _db = DatabaseHelper();

  Future<Map<String, dynamic>?> login(String email, String password) async {
    // In a real app, password hashing verification should happen here using bcrypt/argon2
    // For this prototype, we're assuming direct comparison or simple hash passed from client (not secure)
    // Based on db.txt, passwords are stored as 'hashed_pass' for demo.
    
    final result = await _db.query(
      'SELECT id, full_name, role FROM users WHERE email = @email AND password_hash = @password',
      params: {'email': email, 'password': password},
    );

    if (result.isEmpty) {
      return null;
    }

    final user = result.first.toColumnMap();

    // If student, fetch status
    if (user['role'] == 'student') {
      final studentData = await _db.query(
        'SELECT status, student_university_id, university_name FROM students WHERE user_id = @id',
        params: {'id': user['id']},
      );
      if (studentData.isNotEmpty) {
        user['status'] = studentData.first[0]; // status column
        // Merging other details
        // user['university_name'] = studentData.first[2]; 
      }
    }
    
    // If college, query college_name if needed for matching (later)
    if (user['role'] == 'college') {
       final collegeData = await _db.query(
        'SELECT college_name FROM colleges WHERE user_id = @id',
        params: {'id': user['id']},
      );
      if (collegeData.isNotEmpty) {
        user['college_name'] = collegeData.first[0];
      }
    }

    return user;
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    required String role,
    Map<String, dynamic>? extraData,
  }) async {
    try {
      // 1. Insert into users table
      final result = await _db.query(
        'INSERT INTO users (email, password_hash, full_name, role, address) VALUES (@email, @password, @fullName, @role, @address) RETURNING id',
        params: {
          'email': email,
          'password': password,
          'fullName': fullName,
          'role': role,
          'address': extraData?['address'],
        },
      );
      
      if (result.isEmpty) return false;
      
      final userId = result.first[0] as int;

      // 2. Insert into role-specific table with values
      if (role == 'student') {
        await _db.query(
          '''
          INSERT INTO students (
            user_id, university_name, college_name, major, academic_level, status,
            national_id, gender, date_of_birth, phone, address, enrollment_year
          ) VALUES (
            @id, @university, @college, @major, @level, @status,
            @nationalId, @gender, @dob, @phone, @address, @enrollmentYear
          )
          ''',
          params: {
            'id': userId,
            'university': extraData?['university'],
            'college': extraData?['college'],
            'major': extraData?['major'],
            'level': extraData?['academicLevel'],
            'status': extraData?['status'] ?? 'pending',
            'nationalId': extraData?['national_id'],
            'gender': extraData?['gender'],
            'dob': extraData?['date_of_birth'],
            'phone': extraData?['phone'],
            'address': extraData?['address'],
            'enrollmentYear': extraData?['enrollment_year'],
          },
        );
      } else if (role == 'college') {
        await _db.query(
          '''
          INSERT INTO colleges (
            user_id, college_name, university_name, dean, phone, address, established_year, majors_list
          ) VALUES (
            @id, @name, @university, @dean, @phone, @address, @year, @majors
          )
          ''',
          params: {
            'id': userId,
            'name': extraData?['name'],
            'university': extraData?['university'],
            'dean': extraData?['dean'],
            'phone': extraData?['phone'],
            'address': extraData?['address'],
            'year': extraData?['established_year'],
            'majors': extraData?['majors'],
          },
        );
      } else if (role == 'company') {
        await _db.query(
          '''
          INSERT INTO companies (
            user_id, company_name, company_type, commercial_register, tax_number, 
            phone, address, established_year, employees_count, status
          ) VALUES (
            @id, @name, @type, @cr, @tn, @phone, @address, @year, @count, @status
          )
          ''',
          params: {
            'id': userId,
            'name': extraData?['name'],
            'type': extraData?['type'],
            'cr': extraData?['commercial_register'],
            'tn': extraData?['tax_number'],
            'phone': extraData?['phone'],
            'address': extraData?['address'],
            'year': extraData?['established_year'],
            'count': extraData?['employees_count'],
            'status': extraData?['status'] ?? 'active',
          },
        );
      }

      return true;
    } catch (e) {
      print('Registration error: $e');
      return false;
    }
  }

  // --- College Approval Methods ---
  
  Future<List<Map<String, dynamic>>> getPendingStudents(String collegeName) async {
    // Fetch students who have applied to this college and are pending
    final result = await _db.query(
      '''
      SELECT u.id, u.full_name, u.email, s.major, s.academic_level, s.university_name 
      FROM users u
      JOIN students s ON u.id = s.user_id
      WHERE s.college_name = @collegeName AND s.status = 'pending'
      ''',
      params: {'collegeName': collegeName},
    );
    
    return result.map((row) => {
      'id': row[0],
      'full_name': row[1],
      'email': row[2],
      'major': row[3],
      'academic_level': row[4],
      'university_name': row[5],
    }).toList();
  }

  Future<bool> approveStudent(int studentId) async {
    try {
      await _db.query(
        "UPDATE students SET status = 'approved' WHERE user_id = @id",
        params: {'id': studentId},
      );
      return true;
    } catch (e) {
      print('Approval error: $e');
      return false;
    }
  }
  Future<List<Map<String, dynamic>>> getAllStudents(String collegeName) async {
    final result = await _db.query(
      '''
      SELECT u.id, u.full_name, u.email, s.major, s.academic_level, s.status, s.university_name 
      FROM users u
      JOIN students s ON u.id = s.user_id
      WHERE s.college_name = @collegeName
      ORDER BY u.full_name ASC
      ''',
      params: {'collegeName': collegeName},
    );
    
    return result.map((row) => {
      'id': row[0],
      'full_name': row[1],
      'email': row[2],
      'major': row[3],
      'academic_level': row[4],
      'status': row[5],
      'university_name': row[6],
    }).toList();
  }

  Future<bool> updateStudent(int userId, {
    required String fullName,
    required String major,
    required int academicLevel,
  }) async {
    try {
      await _db.query(
        'UPDATE users SET full_name = @fullName WHERE id = @id',
        params: {'id': userId, 'fullName': fullName},
      );
      await _db.query(
        'UPDATE students SET major = @major, academic_level = @level WHERE user_id = @id',
        params: {'id': userId, 'major': major, 'level': academicLevel},
      );
      return true;
    } catch (e) {
      print('Update student error: $e');
      return false;
    }
  }

  Future<bool> deleteStudent(int userId) async {
    try {
      // ON DELETE CASCADE in schema handles students records
      await _db.query('DELETE FROM users WHERE id = @id', params: {'id': userId});
      return true;
    } catch (e) {
      print('Delete student error: $e');
      return false;
    }
  }

  Future<bool> addStudentByCollege({
    required String fullName,
    required String email,
    required String password,
    required String studentId,
    required String major,
    required String phone,
    required int academicLevel,
    required String collegeName,
  }) async {
    try {
      // Create user account
      final result = await _db.query(
        '''INSERT INTO users (email, password_hash, full_name, role, phone)
           VALUES (@email, @password, @fullName, 'student', @phone) RETURNING id''',
        params: {
          'email': email,
          'password': password.isEmpty ? '123456' : password,
          'fullName': fullName,
          'phone': phone,
        },
      );
      
      if (result.isEmpty) return false;
      final userId = result.first[0] as int;
      
      // Create student profile with approved status
      await _db.query(
        '''INSERT INTO students (user_id, student_university_id, major, academic_level, college_name, status)
           VALUES (@id, @studentId, @major, @level, @college, 'approved')''',
        params: {
          'id': userId,
          'studentId': studentId,
          'major': major,
          'level': academicLevel,
          'college': collegeName,
        },
      );
      
      return true;
    } catch (e) {
      print('Add student by college error: $e');
      return false;
    }
  }
}
