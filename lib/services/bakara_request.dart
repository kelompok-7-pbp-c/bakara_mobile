import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

/// Klien API Bakara dengan autentikasi token DRF (Tutorial 10).
///
/// Login ke `POST /api/v1/auth/token/` menghasilkan token; setiap request
/// berikutnya membawa header `Authorization: Token <token>`. Tidak ada cookie
/// sesi dan tidak perlu CSRF, jadi aman dipakai di Chrome (Flutter web),
/// emulator Android, maupun iOS.
///
/// Instance yang sama didaftarkan di Provider sebagai `CookieRequest` dan
/// `BakaraRequest`, jadi kode ala tutorial (`context.watch<CookieRequest>()`,
/// `request.get(...)`, `request.postJson(...)`) tetap jalan. Kirim path relatif
/// (mis. `ApiConfig.transaksi`) atau URL penuh.
class BakaraRequest extends CookieRequest {
  BakaraRequest({String? baseUrl}) : baseUrl = baseUrl ?? ApiConfig.baseUrl;

  static const String _tokenKey = 'bakara_token';

  final String baseUrl;
  final http.Client _client = http.Client();
  SharedPreferences? _prefs;

  /// Token DRF milik pengguna yang sedang login (null jika belum login).
  String? token;

  /// Status login yang bisa didengarkan widget (drawer, shell, dsb.).
  /// Contoh: `ValueListenableBuilder(valueListenable: request.session, ...)`.
  final ValueNotifier<bool> session = ValueNotifier(false);

  /// Skema deep link aplikasi (sama dengan MOBILE_SSO_APP_SCHEME di Django
  /// dan intent-filter CallbackActivity di AndroidManifest.xml).
  static const String ssoCallbackScheme = 'bakara';
  static const String ssoFailedMessage = 'Login SSO UI gagal. Silakan coba lagi.';

  /// Header untuk request terautentikasi, bisa juga dipakai langsung dengan
  /// package http: `http.get(uri, headers: request.authHeaders)`.
  Map<String, String> get authHeaders => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      };

  /// Muat token tersimpan (SharedPreferences).
  @override
  Future init() async {
    if (_prefs != null) return;
    _prefs = await SharedPreferences.getInstance();
    _setToken(_prefs!.getString(_tokenKey), save: false);
  }

  void _setToken(String? value, {bool save = true}) {
    token = (value == null || value.isEmpty) ? null : value;
    loggedIn = token != null;
    headers
      ..clear()
      ..addAll(authHeaders);
    if (!loggedIn) jsonData = {};
    session.value = loggedIn;
    if (save) {
      if (token == null) {
        _prefs?.remove(_tokenKey);
      } else {
        _prefs?.setString(_tokenKey, token!);
      }
    }
  }

  /// Tandai sesi berakhir (mis. server menolak token / logout).
  void markLoggedOut() => _setToken(null);

  /// Cek ke server apakah token tersimpan masih berlaku.
  Future<bool> restoreSession() async {
    await init();
    if (token == null) return false;
    try {
      final response = await get(ApiConfig.profile).timeout(const Duration(seconds: 8));
      if (response is Map && response['status'] == true) {
        jsonData = Map<String, dynamic>.from(response);
      } else if (response is Map && response.containsKey('detail')) {
        markLoggedOut(); // token dicabut / tidak valid
      }
    } catch (_) {
      // Server tidak bisa dihubungi: tetap pakai token tersimpan.
    }
    session.value = loggedIn;
    return loggedIn;
  }

  /// Login username/email + password. [url] biasanya `ApiConfig.login`
  /// (`/api/v1/auth/token/`). Respons: `status`, `message`, `token`, `user`, ...
  @override
  Future<dynamic> login(String url, dynamic data) async {
    await init();
    final response = await _send('POST', url, data, withToken: false);
    if (response is Map && response['status'] == true && response['token'] is String) {
      _setToken(response['token'] as String);
      jsonData = Map<String, dynamic>.from(response);
    }
    return response;
  }

  /// Login SSO UI. Membuka halaman SSO UI (tab baru di web, in-app browser di
  /// Android/iOS), lalu menukar kode sekali pakai dengan token (PKCE).
  ///
  /// Mengembalikan respons login (`status`, `message`, `level`, `user`, ...),
  /// atau `null` jika pengguna membatalkan.
  Future<Map<String, dynamic>?> loginWithSso() async {
    // Tanpa `await` sebelum membuka halaman SSO agar tidak diblokir popup blocker.
    final verifier = _randomVerifier();
    final challenge =
        base64Url.encode(sha256.convert(ascii.encode(verifier)).bytes).replaceAll('=', '');
    final redirectUri =
        kIsWeb ? '${Uri.base.origin}/auth.html' : '$ssoCallbackScheme://sso';
    final url = Uri.parse(_url(ApiConfig.ssoLogin)).replace(queryParameters: {
      'redirect_uri': redirectUri,
      'code_challenge': challenge,
    });

    final String callback;
    try {
      callback = await FlutterWebAuth2.authenticate(
        url: url.toString(),
        callbackUrlScheme: ssoCallbackScheme,
      );
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') return null;
      rethrow;
    }

    final code = Uri.parse(callback).queryParameters['code'];
    if (code == null || code.isEmpty) {
      return {'status': false, 'message': ssoFailedMessage};
    }
    final response = await login(ApiConfig.ssoToken, {
      'code': code,
      'code_verifier': verifier,
    });
    return Map<String, dynamic>.from(response as Map);
  }

  static String _randomVerifier() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', ''); // 43 karakter
  }

  String _url(String pathOrUrl) =>
      pathOrUrl.startsWith('http') ? pathOrUrl : '$baseUrl$pathOrUrl';

  @override
  Future<dynamic> get(String url) => _send('GET', url, null);

  /// Body Map dikirim sebagai JSON (DRF menerima JSON maupun form).
  @override
  Future<dynamic> post(String url, dynamic data) => _send('POST', url, data);

  /// Bisa diberi Map atau String JSON.
  @override
  Future<dynamic> postJson(String url, dynamic data) => _send('POST', url, data);

  /// Logout: token dicabut di server, lalu dihapus dari perangkat.
  @override
  Future<dynamic> logout(String url) async {
    await init();
    try {
      return await _send('POST', url, null);
    } finally {
      markLoggedOut();
    }
  }

  Future<dynamic> patchJson(String url, dynamic data) => _send('PATCH', url, data);

  Future<dynamic> putJson(String url, dynamic data) => _send('PUT', url, data);

  Future<dynamic> delete(String url) => _send('DELETE', url, null);

  /// Kirim form multipart (mis. upload foto profil). [files] berisi
  /// nama field → (nama file, isi file).
  Future<dynamic> sendMultipart(
    String method,
    String url, {
    Map<String, String> fields = const {},
    Map<String, (String filename, List<int> bytes)> files = const {},
  }) async {
    await init();
    final request = http.MultipartRequest(method, Uri.parse(_url(url)))
      ..headers.addAll(authHeaders)
      ..fields.addAll(fields);
    files.forEach((field, file) => request.files
        .add(http.MultipartFile.fromBytes(field, file.$2, filename: file.$1)));
    return _dispatch(request);
  }

  Future<dynamic> _send(String method, String url, dynamic data,
      {bool withToken = true}) async {
    await init();
    final request = http.Request(method, Uri.parse(_url(url)))
      ..headers.addAll(withToken ? authHeaders : {'Accept': 'application/json'});
    if (data != null) {
      request.headers['Content-Type'] = 'application/json; charset=UTF-8';
      request.body = data is String ? data : jsonEncode(data);
    }
    return _dispatch(request);
  }

  Future<dynamic> _dispatch(http.BaseRequest request) async {
    final response = await http.Response.fromStream(await _client.send(request));
    if (response.body.isEmpty) return <String, dynamic>{};
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // Bukan JSON (mis. halaman error HTML 404/500 dari Django).
      return <String, dynamic>{
        'status': false,
        'message': 'Server mengembalikan error ${response.statusCode}. '
            'Pastikan server Django Bakara sudah versi terbaru dan berjalan.',
      };
    }
  }
}
