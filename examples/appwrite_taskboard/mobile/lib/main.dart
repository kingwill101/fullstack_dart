import 'package:appwrite_taskboard_shared/appwrite_taskboard_shared.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'appwrite_auth.dart';
import 'config.dart';

void main() {
  runApp(const TaskboardMobileApp());
}

class TaskboardMobileApp extends StatelessWidget {
  const TaskboardMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Appwrite Taskboard',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const LoginPage(),
    );
  }
}

/// Email/password sign-in against Appwrite, followed by verification of the
/// resulting JWT against the taskboard server's `GET /api/me` — the same
/// flow as the Jaspr web shell, using the shared package's contracts.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _busy = false;
  String? _error;
  UserProfile? _profile;
  String? _serverMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final config = mobileConfig();
      final gateway = AppwriteAuthGateway(config);
      final profile = await gateway.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final jwt = await gateway.createJwt();
      final api = TaskboardApi(
        config,
        httpGet: (url, headers) async {
          final response = await http.get(url, headers: headers);
          return (response.statusCode, response.body);
        },
      );
      final verified = await api.me(jwt);
      setState(() {
        _profile = profile;
        _serverMessage = 'Server verified ${verified.email} via /api/me';
      });
    } catch (e) {
      setState(() => _error = 'Sign-in failed: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    await AppwriteAuthGateway(mobileConfig()).signOut();
    setState(() {
      _profile = null;
      _serverMessage = null;
      _passwordController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Appwrite Taskboard')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: profile == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _signIn,
                    child: Text(_busy ? 'Signing in…' : 'Sign in'),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Signed in as ${profile.name} (${profile.email})'),
                  if (_serverMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(_serverMessage!),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _signOut,
                    child: const Text('Sign out'),
                  ),
                ],
              ),
      ),
    );
  }
}
