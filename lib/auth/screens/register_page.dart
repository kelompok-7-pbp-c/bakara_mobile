import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../services/api_errors.dart';
import '../../services/bakara_request.dart';
import '../../widgets/bakara_widgets.dart';
import 'login_page.dart';
import '../auth_navigation.dart';
import '../validators.dart';

import '../../info/widgets/info_footer_links.dart';

/// Sama dengan templates/register.html (RegisterForm) di web.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password1 = TextEditingController();
  final _password2 = TextEditingController();
  ApiErrors _errors = ApiErrors.empty;
  bool _loading = false;
  final _debouncer = FieldDebouncer();

  String? _validate(String field) => switch (field) {
        'username' => Validators.username(_username.text),
        'email' => Validators.email(_email.text),
        'password1' => Validators.password(_password1.text),
        _ => Validators.confirmation(_password2.text, _password1.text),
      };

  /// Cek field setelah pengguna berhenti mengetik.
  void _onChanged(String field) => _debouncer.run(field, () {
        if (!mounted) return;
        setState(() {
          _errors = _errors.withField(field, _validate(field));
          if (field == 'password1' && _password2.text.isNotEmpty) {
            _errors = _errors.withField('password2', _validate('password2'));
          }
        });
      });

  @override
  void dispose() {
    _debouncer.cancel();
    for (final c in [_username, _email, _password1, _password2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final data = {
      'username': _username.text.trim(),
      'email': _email.text.trim(),
      'password1': _password1.text,
      'password2': _password2.text,
    };
    if (_loading) return;
    _debouncer.cancel();
    final invalid = {for (final f in data.keys) f: ?_validate(f)};
    if (invalid.isNotEmpty) {
      setState(() => _errors =
          ApiErrors({for (final e in invalid.entries) e.key: [e.value]}, const []));
      return;
    }
    setState(() {
      _loading = true;
      _errors = ApiErrors.empty;
    });
    try {
      final response =
          await context.read<BakaraRequest>().postJson(ApiConfig.register, jsonEncode(data));
      if (!mounted) return;
      if (response['status'] == true) {
        goTo(context,
            const LoginPage(messages: [FlashMessage.success('Akun berhasil dibuat! Silakan masuk.')]));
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

  void _backToLogin() {
    if (!_loading) goTo(context, const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      onBack: _backToLogin,
      children: [
        const AuthTitle('Daftar', 'Buat akun Bakara dengan email UI kamu.'),
        for (final e in _errors.general) BakaraAlert(FlashMessage.error(e)),
        // Label & teks bantuan diambil persis dari RegisterForm (Django).
        FormGroup(
          label: 'Username',
          help: const ['Required. 150 characters or fewer. Letters, digits and @/./+/-/_ only.'],
          errors: _errors.of('username'),
          child: TextField(
            controller: _username,
            onChanged: (_) => _onChanged('username'),
            maxLength: 150,
            autocorrect: false,
            decoration: const InputDecoration(counterText: ''),
          ),
        ),
        FormGroup(
          label: 'Email UI',
          help: const ['Gunakan email @ui.ac.id kamu.'],
          errors: _errors.of('email'),
          child: TextField(
            controller: _email,
            onChanged: (_) => _onChanged('email'),
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
          ),
        ),
        FormGroup(
          label: 'Password',
          help: const [
            'Your password can’t be too similar to your other personal information.',
            'Your password must contain at least 8 characters.',
            'Your password can’t be a commonly used password.',
            'Your password can’t be entirely numeric.',
          ],
          errors: _errors.of('password1') + _errors.of('password'),
          child: TextField(
            controller: _password1,
            obscureText: true,
            onChanged: (_) => _onChanged('password1'),
          ),
        ),
        FormGroup(
          label: 'Password confirmation',
          help: const ['Enter the same password as before, for verification.'],
          errors: _errors.of('password2') + _errors.of('password_confirm'),
          child: TextField(
            controller: _password2,
            onChanged: (_) => _onChanged('password2'),
            obscureText: true,
            onSubmitted: (_) => _submit(),
          ),
        ),
        BakaraButton(label: 'Daftar', loading: _loading, onPressed: _submit),
        AuthSwitch(
          text: 'Sudah punya akun?',
          link: 'Masuk',
          onTap: _backToLogin,
        ),
        const InfoFooterLinks(),
      ],
    );
  }
}
