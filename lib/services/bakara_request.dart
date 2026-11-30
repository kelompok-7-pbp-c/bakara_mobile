import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../config/api_config.dart';

/// [CookieRequest] dari pbp_django_auth + dukungan CSRF untuk DRF Bakara.
///
/// Semua endpoint Bakara memakai SessionAuthentication, jadi setiap
/// POST/PUT/PATCH/DELETE wajib membawa header `X-CSRFToken`. CookieRequest
/// bawaan tidak mengirimnya, sehingga kelas ini:
///   * mengambil token dari `/api/v1/auth/csrf/` sebelum request pertama,
///   * memperbarui token setelah login (Django merotasi token saat login),
///   * menambah method `patchJson`, `putJson`, `delete`, dan `sendMultipart`.
///
/// Instance yang sama didaftarkan di Provider sebagai `CookieRequest` dan
/// `BakaraRequest`, jadi kode ala tutorial (`context.watch<CookieRequest>()`)
/// tetap jalan. Kirim path relatif (mis. `ApiConfig.barang`) atau URL penuh.
class BakaraRequest extends CookieRequest {
  BakaraRequest({String? baseUrl}) : baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final String baseUrl;
  final http.Client _client = http.Client();

  /// Status login yang bisa didengarkan widget (drawer, shell, dsb.).
  /// Contoh: `ValueListenableBuilder(valueListenable: request.session, ...)`.
  final ValueNotifier<bool> session = ValueNotifier(false);

  /// Tandai sesi berakhir (mis. server membalas 403 karena sesi habis).
  void markLoggedOut() {
    loggedIn = false;
    jsonData = {};
    session.value = false;
  }

  /// Skema deep link aplikasi (sama dengan MOBILE_SSO_APP_SCHEME di Django
  /// dan intent-filter CallbackActivity di AndroidManifest.xml).
  static const String ssoCallbackScheme = 'bakara';
  static const String ssoFailedMessage = 'Login SSO UI gagal. Silakan coba lagi.';

  /// Cek ke server apakah sesi tersimpan masih berlaku. Di Flutter web cookie
  /// dipegang browser, jadi status login hanya bisa diketahui lewat server.
  Future<bool> restoreSession() async {
    await init();
    try {
      final response = await get(ApiConfig.profile).timeout(const Duration(seconds: 8));
      loggedIn = response is Map && response['status'] == true;
      if (loggedIn) jsonData = Map<String, dynamic>.from(response);
    } catch (_) {
      // Server tidak bisa dihubungi: pakai status dari cookie tersimpan.
    }
    session.value = loggedIn;
    return loggedIn;
  }

  /// Login SSO UI. Membuka halaman SSO UI (tab baru di web, in-app browser di
  /// Android/iOS), lalu menukar kode sekali pakai dengan sesi login (PKCE).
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
    final response = await login(ApiConfig.ssoExchange, {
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

  /// Simpan token CSRF terbaru (dari body respons atau cookie `csrftoken`)
  /// ke header yang dipakai semua request berikutnya.
  void _syncCsrf([dynamic body]) {
    String? token;
    if (body is Map && body['csrfToken'] is String) {
      token = body['csrfToken'] as String;
    }
    token ??= cookies['csrftoken']?.value;
    if (token != null && token.isNotEmpty) headers['X-CSRFToken'] = token;
    // Di HTTP client native tidak ada header Origin; Django butuh Origin/
    // Referer untuk cek CSRF di HTTPS. Browser (Flutter web) mengisinya sendiri.
    if (!kIsWeb) headers['Origin'] = Uri.parse(baseUrl).origin;
  }

  Future<void> ensureCsrf({bool refresh = false}) async {
    await init();
    if (!refresh) _syncCsrf();
    if (refresh || !headers.containsKey('X-CSRFToken')) {
      _syncCsrf(await super.get(_url(ApiConfig.csrf)));
    }
  }

  /// Jalankan request yang butuh CSRF; jika Django membalas halaman HTML 403
  /// (token kedaluwarsa), ambil token baru lalu ulangi sekali.
  Future<dynamic> _withCsrf(Future<dynamic> Function() send) async {
    await ensureCsrf();
    try {
      final result = await send();
      _syncCsrf(result);
      return result;
    } on FormatException {
      await ensureCsrf(refresh: true);
      final result = await send();
      _syncCsrf(result);
      return result;
    }
  }

  @override
  Future<dynamic> get(String url) async {
    final result = await super.get(_url(url));
    _syncCsrf();
    return result;
  }

  @override
  Future<dynamic> login(String url, dynamic data) async {
    final result = await _withCsrf(() => super.login(_url(url), data));
    session.value = loggedIn;
    return result;
  }

  @override
  Future<dynamic> post(String url, dynamic data) =>
      _withCsrf(() => super.post(_url(url), data));

  /// Bisa diberi Map atau String JSON (CookieRequest asli hanya String).
  @override
  Future<dynamic> postJson(String url, dynamic data) => _withCsrf(
      () => super.postJson(_url(url), data is String ? data : jsonEncode(data)));

  @override
  Future<dynamic> logout(String url) async {
    final result = await _withCsrf(() => super.logout(_url(url)));
    // CookieRequest.logout mengosongkan `cookies` tapi tidak header & storage,
    // sehingga sesi lama masih terkirim / dianggap login setelah app restart.
    headers.remove('cookie');
    headers.remove('X-CSRFToken');
    await persist('{}');
    markLoggedOut();
    return result;
  }

  Future<dynamic> patchJson(String url, dynamic data) =>
      _withCsrf(() => _send('PATCH', url, data));

  Future<dynamic> putJson(String url, dynamic data) =>
      _withCsrf(() => _send('PUT', url, data));

  Future<dynamic> delete(String url) =>
      _withCsrf(() => _send('DELETE', url, null));

  /// Kirim form multipart (mis. upload foto profil). [files] berisi
  /// nama field → (nama file, isi file).
  Future<dynamic> sendMultipart(
    String method,
    String url, {
    Map<String, String> fields = const {},
    Map<String, (String filename, List<int> bytes)> files = const {},
  }) =>
      _withCsrf(() {
        final request = http.MultipartRequest(method, Uri.parse(_url(url)))
          ..headers.addAll(headers)
          ..fields.addAll(fields);
        files.forEach((field, file) => request.files
            .add(http.MultipartFile.fromBytes(field, file.$2, filename: file.$1)));
        return _dispatch(request);
      });

  Future<dynamic> _send(String method, String url, dynamic data) {
    final request = http.Request(method, Uri.parse(_url(url)))
      ..headers.addAll(headers);
    if (data != null) {
      request.headers['Content-Type'] = 'application/json; charset=UTF-8';
      request.body = data is String ? data : jsonEncode(data);
    }
    return _dispatch(request);
  }

  Future<dynamic> _dispatch(http.BaseRequest request) async {
    if (kIsWeb) {
      dynamic c = _client;
      c.withCredentials = true;
    }
    final response = await http.Response.fromStream(await _client.send(request));
    if (response.body.isEmpty) return <String, dynamic>{};
    return jsonDecode(utf8.decode(response.bodyBytes));
  }
}
