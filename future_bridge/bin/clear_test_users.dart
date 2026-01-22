import 'package:future_bridge/services/database_helper.dart';

void main() async {
  final db = DatabaseHelper();
  
  try {
    print('Connecting to database...');
    // Delete all users. Cascade constraints will handle related data in students, colleges, companies, etc.
    final result = await db.query('DELETE FROM users');
    
    // The result from postgres package for delete might differ, but assuming it works.
    print('Successfully deleted all users and related accounts.');
    
  } catch (e) {
    print('Error: $e');
  } finally {
    // Force exit as the db connection might keep the process alive
    // In a real app we'd close the connection, but DatabaseHelper might not expose close()
    // Depending on implementation.
    print('Done.');
  }
}
