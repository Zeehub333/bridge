import 'package:postgres/postgres.dart';

void main() async {
  print('Attempting to connect to Neon DB...');
  try {
    final conn = await Connection.open(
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
    print('Connection SUCCESSFUL!');
    await conn.close();
  } catch (e) {
    print('Connection FAILED:');
    print(e);
  }
}
