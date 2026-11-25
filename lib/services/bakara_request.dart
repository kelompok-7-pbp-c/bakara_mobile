import 'dart:convert';

import 'package:flutter/foundation.dart';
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
///   * menambah method `patchJson`, `putJson`, dan `delete`.
///
/// Instance yang sama didaftarkan di Provider sebagai `CookieRequest` dan
/// `BakaraRequest`, jadi kode ala tutorial (`context.watch<CookieRequest>()`)
/// tetap jalan. Kirim path relatif (mis. `ApiConfig.barang`) atau URL penuh.
class BakaraRequest extends CookieRequest {
  BakaraRequest({String? baseUrl}) : baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final String baseUrl;
  final http.Client _client = http.Client();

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
  Future<dynamic> login(String url, dynamic data) =>
      _withCsrf(() => super.login(_url(url), data));

  @override
  Future<dynamic> post(String url, dynamic data) =>
      _withCsrf(() => super.post(_url(url), data));

  @override
  Future<dynamic> postJson(String url, dynamic data) =>
      _withCsrf(() => super.postJson(_url(url), data));

  @override
  Future<dynamic> logout(String url) async {
    final result = await _withCsrf(() => super.logout(_url(url)));
    // CookieRequest.logout mengosongkan `cookies` tapi tidak header & storage,
    // sehingga sesi lama masih terkirim / dianggap login setelah app restart.
    headers.remove('cookie');
    headers.remove('X-CSRFToken');
    await persist('{}');
    return result;
  }

  Future<dynamic> patchJson(String url, dynamic data) =>
      _withCsrf(() => _send('PATCH', url, data));

  Future<dynamic> putJson(String url, dynamic data) =>
      _withCsrf(() => _send('PUT', url, data));

  Future<dynamic> delete(String url) =>
      _withCsrf(() => _send('DELETE', url, null));

  Future<dynamic> _send(String method, String url, dynamic data) async {
    if (kIsWeb) {
      dynamic c = _client;
      c.withCredentials = true;
    }
    final request = http.Request(method, Uri.parse(_url(url)))
      ..headers.addAll(headers);
    if (data != null) {
      request.headers['Content-Type'] = 'application/json; charset=UTF-8';
      request.body = data is String ? data : jsonEncode(data);
    }
    final response = await http.Response.fromStream(await _client.send(request));
    if (response.body.isEmpty) return <String, dynamic>{};
    return jsonDecode(utf8.decode(response.bodyBytes));
  }
}
