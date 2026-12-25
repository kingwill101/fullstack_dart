import 'dart:convert';

import 'package:appwrite_taskboard_shared/appwrite_taskboard_shared.dart';
import 'package:http/http.dart' as http;
import 'package:routed_core/routed_core.dart';

/// Verifies Appwrite JWTs by asking Appwrite who the token belongs to.
///
/// The taskboard server is the trusted side of the stack: clients sign in
/// directly against Appwrite, then present a short-lived Appwrite JWT
/// (see `Account.createJWT`) to this server, which resolves it to a user
/// profile with the Appwrite API. The server API key never leaves the
/// server; this verifier needs only the endpoint + project ID.
///
/// Implemented as a direct REST call (`GET /account` with the JWT header)
/// so the server stays Flutter-free and unit-testable without the
/// Appwrite client SDK.
class SessionVerifier {
  SessionVerifier({
    required this.endpoint,
    required this.projectId,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final String endpoint;
  final String projectId;
  final http.Client _httpClient;

  Future<UserProfile> verify(String jwt) async {
    final response = await _httpClient.get(
      Uri.parse('$endpoint/account'),
      headers: {
        'content-type': 'application/json',
        'x-appwrite-project': projectId,
        'x-appwrite-jwt': jwt,
      },
    );
    if (response.statusCode != 200) {
      throw StateError('Appwrite rejected the JWT (${response.statusCode})');
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return UserProfile.fromJson({
      'id': json['\$id'],
      'name': json['name'],
      'email': json['email'],
    });
  }
}

/// Builds the taskboard API engine.
///
/// Routes:
/// - `GET /health` → `{"status": "ok"}`
/// - `GET /api/me` → the authenticated user profile, or 401 without a
///   valid `Authorization: Bearer <appwrite-jwt>` header.
Engine createEngine({required SessionVerifier verifier}) {
  final engine = Engine()
    ..get('/health', (ctx) => ctx.json({'status': 'ok'}))
    ..get('/api/me', (ctx) async {
      final authorization = ctx.requestHeader('authorization') ?? '';
      final jwt = authorization.startsWith('Bearer ')
          ? authorization.substring('Bearer '.length).trim()
          : '';
      if (jwt.isEmpty) {
        return ctx.json({'error': 'unauthorized'}, statusCode: 401);
      }
      try {
        final user = await verifier.verify(jwt);
        return ctx.json(user.toJson());
      } catch (_) {
        return ctx.json({'error': 'invalid token'}, statusCode: 401);
      }
    });
  return engine;
}
