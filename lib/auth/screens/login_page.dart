import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../services/api_errors.dart';
import '../../services/bakara_request.dart';
import '../../widgets/bakara_widgets.dart';
import '../auth_navigation.dart';
import '../../profile/screens/profile_page.dart';
import 'register_page.dart';

import '../../info/widgets/info_footer_links.dart';

/// Sama dengan templates/login.html di web.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.messages = const []});

  final List<FlashMessage> messages;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  late List<FlashMessage> _messages = widget.messages;
  ApiErrors _errors = ApiErrors.empty;
  bool _loading = false;

  // SSO: di web tab SSO bisa ditutup tanpa kabar, jadi percobaan lama
  // diabaikan bila pengguna menekan tombol lagi.
  int _ssoAttempt = 0;
  bool _ssoWaiting = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _username.text.trim();
    final password = _password.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() => _errors = ApiErrors({
            if (username.isEmpty) 'username': [requiredFieldMessage],
            if (password.isEmpty) 'password': [requiredFieldMessage],
          }, const []));
      return;
    }
    setState(() {
      _loading = true;
      _errors = ApiErrors.empty;
    });
    final request = context.read<BakaraRequest>();
    try {
      // Server menerima username atau email pada field `username`.
      final response = await request.login(ApiConfig.login, {
        'username': username,
        'password': password,
      });
      if (!mounted) return;
      if (request.loggedIn) {
        goTo(context, ProfilePage(messages: [FlashMessage.success(response['message'])]));
        return;
      }
      setState(() => _errors = ApiErrors.fromResponse(response));
    } catch (_) {
      if (mounted) {
        setState(() => _errors = ApiErrors(const {}, ['Tidak dapat terhubung ke server Bakara.']));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginSso() async {
    final attempt = ++_ssoAttempt;
    setState(() {
      _ssoWaiting = true;
      _messages = const [];
    });
    final request = context.read<BakaraRequest>();
    try {
      final response = await request.loginWithSso();
      if (!mounted || attempt != _ssoAttempt) return;
      if (response == null) return; // dibatalkan
      if (request.loggedIn && response['status'] == true) {
        goTo(context, ProfilePage(messages: [
          FlashMessage(response['level'] ?? 'success', response['message']),
        ]));
        return;
      }
      setState(() => _messages = const [FlashMessage.error(BakaraRequest.ssoFailedMessage)]);
    } catch (_) {
      if (mounted && attempt == _ssoAttempt) {
        setState(() => _messages = const [FlashMessage.error(BakaraRequest.ssoFailedMessage)]);
      }
    } finally {
      if (mounted && attempt == _ssoAttempt) setState(() => _ssoWaiting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      messages: _messages,
      children: [
        const AuthTitle('Masuk', 'Selamat datang kembali di Bakara!'),
        for (final e in _errors.general) BakaraAlert(FlashMessage.error(e)),
        FormGroup(
          label: 'Username atau Email',
          errors: _errors.of('username') + _errors.of('email'),
          child: TextField(
            controller: _username,
            autocorrect: false,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username],
          ),
        ),
        FormGroup(
          label: 'Password',
          errors: _errors.of('password'),
          child: TextField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _submit(),
          ),
        ),
        BakaraButton(label: 'Masuk', loading: _loading, onPressed: _submit),
        const AuthDivider(),
        BakaraButton(
          label: _ssoWaiting ? 'Menunggu login SSO UI…' : 'Masuk dengan SSO UI',
          ghost: true,
          onPressed: _loading ? null : _loginSso,
        ),
        AuthSwitch(
          text: 'Belum punya akun?',
          link: 'Daftar sekarang',
          onTap: () => goTo(context, const RegisterPage()),
        ),
        const InfoFooterLinks(),
      ],
    );
  }
}
