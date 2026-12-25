import 'package:appwrite_taskboard_shared/appwrite_taskboard_shared.dart';
import 'package:http/http.dart' as http;
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../appwrite_auth.dart';
import '../config.dart';

/// Email/password sign-in against Appwrite, followed by verification of the
/// resulting JWT against the taskboard server's `GET /api/me`.
class LoginForm extends StatefulComponent {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => LoginFormState();
}

class LoginFormState extends State<LoginForm> {
  String _email = '';
  String _password = '';
  bool _busy = false;
  String? _error;
  UserProfile? _profile;
  String? _serverMessage;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final config = webConfig();
      final gateway = AppwriteAuthGateway(config);
      final profile = await gateway.signIn(email: _email, password: _password);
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
    await AppwriteAuthGateway(webConfig()).signOut();
    setState(() {
      _profile = null;
      _serverMessage = null;
      _password = '';
    });
  }

  @override
  Component build(BuildContext context) {
    final profile = _profile;
    if (profile != null) {
      return div(classes: 'login-form', [
        p([.text('Signed in as ${profile.name} (${profile.email})')]),
        if (_serverMessage != null) p([.text(_serverMessage!)]),
        button(onClick: _signOut, [.text('Sign out')]),
      ]);
    }
    return div(classes: 'login-form', [
      label([.text('Email')]),
      input<String>(
        type: .email,
        value: _email,
        attributes: {'autocomplete': 'email'},
        onInput: (value) => setState(() => _email = value),
      ),
      label([.text('Password')]),
      input<String>(
        type: .password,
        value: _password,
        attributes: {'autocomplete': 'current-password'},
        onInput: (value) => setState(() => _password = value),
      ),
      if (_error != null) p(classes: 'error', [.text(_error!)]),
      button(onClick: _signIn, [
        .text(_busy ? 'Signing in…' : 'Sign in'),
      ]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.login-form', [
      css('&').styles(
        display: .flex,
        flexDirection: .column,
        gap: .all(0.5.em),
        maxWidth: 24.em,
      ),
      css('input').styles(
        padding: .all(0.5.em),
        border: .all(color: const Color('#999999'), width: 1.px),
        radius: .all(.circular(0.25.em)),
      ),
      css('button').styles(
        padding: .symmetric(vertical: 0.5.em, horizontal: 1.em),
        cursor: .pointer,
      ),
      css('.error').styles(color: const Color('#b00020')),
    ]),
  ];
}
