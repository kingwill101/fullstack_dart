import 'dart:convert';

import 'package:appwrite_taskboard_shared/appwrite_taskboard_shared.dart';
import 'package:http/http.dart' as http;

/// [AuthGateway] backed by direct Appwrite REST calls.
///
/// package:appwrite 29.x pulls in Flutter (`dart:ui`) types, which cannot
/// compile into a Jaspr web bundle, so the web shell talks to the same
/// `/account/*` endpoints over HTTP instead. The session secret is kept
/// in memory for the page's lifetime and sent back as the
/// `X-Appwrite-Session` header.
class AppwriteAuthGateway implements AuthGateway {
  AppwriteAuthGateway(this.config);

  final AppwriteTaskboardConfig config;
  String? _sessionSecret;

  Map<String, String> get _headers => {
    'content-type': 'application/json',
    'x-appwrite-project': config.projectId,
    if (_sessionSecret != null) 'x-appwrite-session': _sessionSecret!,
  };

  @override
  Future<UserProfile> signIn({required String email, required String password}) async {
    final response = await http.post(
      Uri.parse('${config.endpoint}/account/sessions'),
      headers: _headers,
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AuthException('Sign-in failed', statusCode: response.statusCode);
    }
    final session = jsonDecode(response.body) as Map<String, dynamic>;
    _sessionSecret = session['secret'] as String?;
    return currentUser().then(
      (user) => user ?? (throw AuthException('No session after sign-in')),
    );
  }

  @override
  Future<String> createJwt() async {
    final response = await http.post(
      Uri.parse('${config.endpoint}/account/jwts'),
      headers: _headers,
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
    if (_sessionSecret == null) return null;
    final response = await http.get(
      Uri.parse('${config.endpoint}/account'),
      headers: _headers,
    );
    if (response.statusCode != 200) return null;
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return UserProfile.fromJson({
      'id': json['\$id'],
      'name': json['name'],
      'email': json['email'],
    });
  }

  @override
  Future<void> signOut() async {
    try {
      await http.delete(
        Uri.parse('${config.endpoint}/account/sessions/current'),
        headers: _headers,
      );
    } finally {
      _sessionSecret = null;
    }
  }
}
