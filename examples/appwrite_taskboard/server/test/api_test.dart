import 'dart:io';

import 'package:appwrite_taskboard_server/app.dart';
import 'package:appwrite_taskboard_shared/appwrite_taskboard_shared.dart';
import 'package:routed_testing/routed_testing.dart';
import 'package:server_testing/server_testing.dart';

class _FakeVerifier extends SessionVerifier {
  _FakeVerifier()
    : super(endpoint: 'https://example.invalid/v1', projectId: 'test-project');

  @override
  Future<UserProfile> verify(String jwt) async {
    if (jwt == 'good-jwt') {
      return const UserProfile(id: 'u1', name: 'Ada', email: 'ada@example.com');
    }
    throw StateError('invalid jwt');
  }
}

void main() {
  group('taskboard server', () {
    late TestClient client;

    setUp(() async {
      final engine = createEngine(verifier: _FakeVerifier());
      client = TestClient(RoutedRequestHandler(engine));
    });

    tearDown(() async {
      await client.close();
    });

    test('GET /health returns ok', () async {
      final response = await client.get('/health');
      response.assertStatus(HttpStatus.ok).assertJson((json) {
        json.has('status').where('status', 'ok');
      });
    });

    test('GET /api/me without a token is unauthorized', () async {
      final response = await client.get('/api/me');
      response.assertStatus(HttpStatus.unauthorized).assertJson((json) {
        json.has('error').where('error', 'unauthorized');
      });
    });

    test('GET /api/me with a bad token is unauthorized', () async {
      final response = await client.get(
        '/api/me',
        headers: {
          'authorization': ['Bearer bad-jwt'],
        },
      );
      response.assertStatus(HttpStatus.unauthorized).assertJson((json) {
        json.has('error').where('error', 'invalid token');
      });
    });

    test('GET /api/me with a valid token returns the profile', () async {
      final response = await client.get(
        '/api/me',
        headers: {
          'authorization': ['Bearer good-jwt'],
        },
      );
      response.assertStatus(HttpStatus.ok).assertJson((json) {
        json
            .has('id')
            .where('id', 'u1')
            .has('name')
            .where('name', 'Ada')
            .has('email')
            .where('email', 'ada@example.com');
      });
    });
  });
}
