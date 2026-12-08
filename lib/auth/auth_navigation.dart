import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../services/bakara_request.dart';
import '../widgets/bakara_widgets.dart';
import 'screens/login_page.dart';

/// Pindah halaman seperti redirect di web (riwayat sebelumnya dibuang).
///
/// Halaman autentikasi & profil berjalan di Navigator milik tab Profile,
/// jadi bottom nav, drawer, dan app bar aplikasi tetap terlihat.
void goTo(BuildContext context, Widget page) {
  Navigator.of(context).pushAndRemoveUntil(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    ),
    (_) => false,
  );
}

/// Menandai halaman auth yang tampil saat aplikasi dibuka (AppEntry), di luar
/// tab Profile. Setelah login, AppEntry sendiri yang berpindah ke aplikasi.
class AuthEntryScope extends InheritedWidget {
  const AuthEntryScope({super.key, required this.onGuest, required super.child});

  final VoidCallback onGuest;

  static AuthEntryScope? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AuthEntryScope>();

  @override
  bool updateShouldNotify(AuthEntryScope oldWidget) => false;
}

/// Tombol "Keluar": sama seperti `logout_user` di web. [context] adalah
/// context di dalam Navigator tab Profile.
Future<void> logoutAndGoToLogin(BuildContext context) async {
  final request = context.read<BakaraRequest>();
  try {
    await request.logout(ApiConfig.logout);
  } catch (_) {
    // Tetap keluar di sisi aplikasi walau server tidak bisa dihubungi.
  }
  if (!context.mounted) return;
  goTo(context, const LoginPage(messages: [FlashMessage.info('Kamu telah keluar dari akun.')]));
}

/// Pesan error form Django saat field kosong (web memakai `novalidate`).
const requiredFieldMessage = 'This field is required.';
