import 'package:postgres/postgres.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  Connection? _connection;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Future<Connection> get connection async {
    if (_connection != null && _connection!.isOpen) {
      return _connection!;
    }
    _connection = await _initDatabase();
    return _connection!;
  }

  // Static method for easy access
  static Future<Connection> getConnection() async {
    return await Connection.open(
      Endpoint(
        host: 'ep-nameless-fog-ahsttcpd-pooler.c-3.us-east-1.aws.neon.tech',
        database: 'neondb',
        username: 'neondb_owner',
        password: 'npg_OhJc7tZfU8IK',
      ),
      settings: ConnectionSettings(
        sslMode: SslMode.require,
      ),
    );
  }

  Future<Connection> _initDatabase() async {
    // START: Database Configuration
    return await Connection.open(
      Endpoint(
        host: 'ep-nameless-fog-ahsttcpd-pooler.c-3.us-east-1.aws.neon.tech',
        database: 'neondb',
        username: 'neondb_owner',
        password: 'npg_OhJc7tZfU8IK',
      ),
      settings: ConnectionSettings(
        sslMode: SslMode.require,
      ),
    );
    // END: Database Configuration
  }

  Future<Result> query(String sql, {Map<String, dynamic>? params}) async {
    final conn = await connection;
    try {
      if (params != null) {
        return await conn.execute(Sql.named(sql), parameters: params);
      } else {
        return await conn.execute(sql);
      }
    } catch (e) {
      print('Database execute error: $e');
      rethrow;
    }
  }

  Future<void> close() async {
    if (_connection != null && _connection!.isOpen) {
      await _connection!.close();
      _connection = null;
    }
  }
}
