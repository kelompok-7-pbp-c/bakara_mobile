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
    MaterialPageRoute(builder: (_) => page),
    (_) => false,
  );
}

/// Tombol "Keluar": sama seperti `logout_user` di web. [context] adalah
/// context di dalam Navigator tab Profile.
Future<void> logoutAndGoToLogin(BuildContext context) async {
  final request = context.read<BakaraRequest>();
  try {
    await request.logout(ApiConfig.logout);
  } catch (_) {
    // Tetap keluar di sisi aplikasi walau server tidak bisa dihubungi.
    request.markLoggedOut();
  }
  if (!context.mounted) return;
  goTo(context, const LoginPage(messages: [FlashMessage.info('Kamu telah keluar dari akun.')]));
}

/// Pesan error form Django saat field kosong (web memakai `novalidate`).
const requiredFieldMessage = 'This field is required.';
