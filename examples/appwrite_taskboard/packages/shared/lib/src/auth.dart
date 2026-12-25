import 'dart:convert';

import 'config.dart';
import 'models.dart';

/// Error thrown by [AuthGateway] implementations and [TaskboardApi].
class AuthException implements Exception {
  AuthException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      'AuthException(statusCode: $statusCode, message: $message)';
}

/// Sign-in operations the web and mobile shells need.
///
/// Each shell implements this with the Appwrite client SDK appropriate to
/// its platform (package:appwrite on web, package:appwrite in Flutter).
/// The shared package stays platform-neutral.
abstract interface class AuthGateway {
  /// Signs in with email/password and returns the current user profile.
  Future<UserProfile> signIn({required String email, required String password});

  /// Creates a short-lived Appwrite JWT for the signed-in session, suitable
  /// for authenticating calls to the taskboard server.
  Future<String> createJwt();

  /// Returns the signed-in user, or null when there is no session.
  Future<UserProfile?> currentUser();

  /// Signs out the current session.
  Future<void> signOut();
}

/// Signature for the HTTP GET performed by [TaskboardApi]: given a URL and
/// headers, return (statusCode, body). Shells adapt package:http to this.
typedef HttpGet = Future<(int, String)> Function(
  Uri url,
  Map<String, String> headers,
);

/// Client for the Routed taskboard server API.
class TaskboardApi {
  TaskboardApi(this.config, {required this.httpGet});

  final AppwriteTaskboardConfig config;
  final HttpGet httpGet;

  /// Calls `GET /api/me` with [jwt] and returns the verified profile.
  Future<UserProfile> me(String jwt) async {
    final url = Uri.parse('${config.serverBaseUrl}/api/me');
    final (statusCode, body) = await httpGet(url, {
      'authorization': 'Bearer $jwt',
      'accept': 'application/json',
    });
    if (statusCode == 401) {
      throw AuthException('Server rejected the Appwrite JWT', statusCode: 401);
    }
    if (statusCode != 200) {
      throw AuthException('GET /api/me failed', statusCode: statusCode);
    }
    return UserProfile.fromJson(jsonDecode(body) as Map<String, dynamic>);
  }
}
