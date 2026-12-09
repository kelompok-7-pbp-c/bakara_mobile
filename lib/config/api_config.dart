import 'package:flutter/foundation.dart';

/// Alamat server Django Bakara dan daftar endpoint DRF (`/api/v1/...`).
///
/// Base URL bisa diganti tanpa ubah kode:
///   flutter run --dart-define=BAKARA_BASE_URL=https://darrel-rifathir-bakara.pws.cs.ui.ac.id
///
/// Build release (`flutter build apk`) otomatis memakai server PWS, karena
/// 10.0.2.2 hanya ada di emulator dan tidak bisa dibuka dari HP sungguhan.
class ApiConfig {
  ApiConfig._();

  static const String _override = String.fromEnvironment('BAKARA_BASE_URL');
  static const String _apiUrlOverride = String.fromEnvironment('API_URL');

  static const String production = 'https://darrel-rifathir-bakara.pws.cs.ui.ac.id';

  static String get baseUrl {
    if (_override.isNotEmpty) return _override.replaceFirst(RegExp(r'/+$'), '');
    if (_apiUrlOverride.isNotEmpty) {
      return _apiUrlOverride.replaceFirst(RegExp(r'/+$'), '');
    }
    if (kReleaseMode) return production;
    if (kIsWeb) return 'http://localhost:8000';
    // Emulator Android mengakses komputer host lewat 10.0.2.2.
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static String url(String path) => '$baseUrl$path';

  // Autentikasi token (Tutorial 10): login menghasilkan token, request
  // berikutnya membawa header `Authorization: Token <token>`.
  static const String login = '/api/v1/auth/token/';
  static const String register = '/api/v1/auth/token/register/';
  static const String logout = '/api/v1/auth/logout/';
  static const String profile = '/api/v1/auth/profile/';
  static const String ssoLogin = '/api/v1/auth/sso/login/';
  static const String ssoToken = '/api/v1/auth/sso/token/';

  // Modul lain (sudah ada di web)
  static const String barang = '/api/v1/barang/';
  static const String transaksi = '/api/v1/transaksi/';
  static const String reviews = '/api/v1/reviews/';
  static const String minat = '/api/v1/minat/';
}
