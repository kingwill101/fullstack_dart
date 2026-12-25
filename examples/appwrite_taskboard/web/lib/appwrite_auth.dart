import 'dart:convert';

import 'package:appwrite_taskboard_shared/appwrite_taskboard_shared.dart';
import 'package:dart_appwrite/dart_appwrite.dart' as aw;
import 'package:http/http.dart' as http;

/// [AuthGateway] backed by the Appwrite Dart SDK (package:dart_appwrite),
/// which is pure Dart and therefore compiles into the Jaspr web bundle
/// (unlike the Flutter-coupled `appwrite` package).
class AppwriteAuthGateway implements AuthGateway {
  AppwriteAuthGateway(this.config)
    : _account = aw.Account(
        aw.Client().setEndpoint(config.endpoint).setProject(config.projectId),
      );

  final AppwriteTaskboardConfig config;
  final aw.Account _account;

  @override
  Future<UserProfile> signIn({required String email, required String password}) async {
    await _account.createEmailPasswordSession(email: email, password: password);
    final user = await _account.get();
    return UserProfile(id: user.$id, name: user.name, email: user.email);
  }

  @override
  Future<String> createJwt() async {
    // dart_appwrite 32 removed Account.createJWT (only the server-side
    // Users.createJWT remains), so mint the JWT with one REST call. The
    // browser client carries the Appwrite session cookie from sign-in.
    final response = await http.post(
      Uri.parse('${config.endpoint}/account/jwts'),
      headers: {
        'content-type': 'application/json',
        'x-appwrite-project': config.projectId,
      },
      body: '{}',
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AuthException('JWT creation failed', statusCode: response.statusCode);
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return json['jwt'] as String;
  }

  @override
  Future<UserProfile?> currentUser() async {
    try {
      final user = await _account.get();
      return UserProfile(id: user.$id, name: user.name, email: user.email);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> signOut() => _account.deleteSession(sessionId: 'current');
}
