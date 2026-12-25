import 'dart:async';
import 'dart:io';

import 'package:appwrite_taskboard_server/app.dart';
import 'package:routed/routed.dart';
import 'package:server_native/server_native.dart';

/// Runs the taskboard server.
///
/// Configuration (environment):
/// - `APPWRITE_ENDPOINT` (default `https://cloud.appwrite.io/v1`)
/// - `APPWRITE_PROJECT_ID` (required)
/// - `HOST` (default `127.0.0.1`), `PORT` (default `8080`)
/// - `SERVER_NATIVE=1` binds via server_native (Rust transport) instead of
///   dart:io; both paths dispatch through `Engine.handleRequest`.
Future<void> main() async {
  final endpoint =
      Platform.environment['APPWRITE_ENDPOINT'] ??
      'https://cloud.appwrite.io/v1';
  final projectId = Platform.environment['APPWRITE_PROJECT_ID'];
  if (projectId == null || projectId.isEmpty) {
    stderr.writeln('APPWRITE_PROJECT_ID is required');
    exitCode = 64;
    return;
  }
  final host = Platform.environment['HOST'] ?? '127.0.0.1';
  final port = int.tryParse(Platform.environment['PORT'] ?? '8080') ?? 8080;

  final engine = createEngine(
    verifier: SessionVerifier(endpoint: endpoint, projectId: projectId),
  );

  if (Platform.environment['SERVER_NATIVE'] == '1') {
    final server = await NativeHttpServer.bind(host, port, http3: false);
    print('Engine listening on http://$host:$port (server_native)');
    await for (final request in server) {
      unawaited(
        engine.handleRequest(request).catchError((
          Object error,
          StackTrace stack,
        ) {
          stderr.writeln('request failed: $error');
        }),
      );
    }
  } else {
    await engine.serve(host: host, port: port);
  }
}
