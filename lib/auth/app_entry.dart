import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/bakara_request.dart';
import '../widgets/bakara_logo_intro.dart';
import 'auth_navigation.dart';
import 'screens/login_page.dart';

enum _EntryStage { splash, login, app }

/// Alur pembuka aplikasi.
///
/// * Belum login: halaman Masuk dengan animasi pembuka (logo dibangun di
///   tengah, pindah ke tempatnya, lalu formulir tersusun).
/// * Sesi tersimpan masih valid: hanya logo yang dibangun, lalu langsung masuk
///   ke aplikasi utama.
///
/// Halaman Masuk
/// berjalan di Navigator sendiri sehingga pindah ke Daftar dan kembali tetap
/// di layar penuh; begitu pengguna login (password, SSO, atau setelah daftar),
/// aplikasi utama muncul dengan transisi memudar.
class AppEntry extends StatefulWidget {
  const AppEntry({super.key, required this.app});

  /// Aplikasi utama (BakaraShell).
  final Widget app;

  @override
  State<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<AppEntry> {
  late final BakaraRequest _request = context.read<BakaraRequest>();
  final _navigator = GlobalKey<NavigatorState>();
  late _EntryStage _stage = _request.loggedIn
      ? _EntryStage.splash
      : _EntryStage.login;

  @override
  void initState() {
    super.initState();
    _request.session.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    _request.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (_stage == _EntryStage.login && _request.loggedIn) {
      setState(() => _stage = _EntryStage.app);
    }
  }

  void _enterApp() => setState(() => _stage = _EntryStage.app);

  @override
  Widget build(BuildContext context) {
    final Widget child = switch (_stage) {
      _EntryStage.splash => BakaraLogoSplash(
        key: const ValueKey('splash'),
        onFinished: _enterApp,
      ),
      _EntryStage.login => AuthEntryScope(
        key: const ValueKey('login'),
        onGuest: _enterApp,
        child: NavigatorPopHandler(
          onPopWithResult: (_) => _navigator.currentState?.maybePop(),
          child: Navigator(
            key: _navigator,
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => LoginPage(animateIntro: true, onGuest: _enterApp),
            ),
          ),
        ),
      ),
      _EntryStage.app => KeyedSubtree(
        key: const ValueKey('app'),
        child: widget.app,
      ),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );
  }
}
