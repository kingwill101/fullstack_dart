import 'package:appwrite_taskboard_shared/appwrite_taskboard_shared.dart';
import 'package:dart_appwrite/dart_appwrite.dart' as aw;
import 'package:routed_core/routed_core.dart';

/// Verifies Appwrite JWTs by asking Appwrite who the token belongs to.
///
/// The taskboard server is the trusted side of the stack: clients sign in
/// directly against Appwrite, then present a short-lived Appwrite JWT
/// (see `Account.createJWT`) to this server, which resolves it to a user
/// profile with the Appwrite API. The server API key never leaves the
/// server; this verifier needs only the endpoint + project ID.
class SessionVerifier {
  SessionVerifier({required this.endpoint, required this.projectId});

  final String endpoint;
  final String projectId;

  Future<UserProfile> verify(String jwt) async {
    final client = aw.Client()
        .setEndpoint(endpoint)
        .setProject(projectId)
        .setJWT(jwt);
    final user = await aw.Account(client).get();
    return UserProfile(id: user.$id, name: user.name, email: user.email);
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
