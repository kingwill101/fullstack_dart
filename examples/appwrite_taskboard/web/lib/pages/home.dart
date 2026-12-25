import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/login_form.dart';

class Home extends StatelessComponent {
  const Home({super.key});

  @override
  Component build(BuildContext context) {
    return section([
      img(src: 'images/logo.svg', width: 80),
      h1([.text('Appwrite Taskboard')]),
      p([
        .text(
          'Sign in with Appwrite. On success the session JWT is verified '
          'against the taskboard server.',
        ),
      ]),
      const LoginForm(),
    ]);
  }
}
