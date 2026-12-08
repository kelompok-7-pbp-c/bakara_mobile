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

class BakaraRequest extends CookieRequest {
  BakaraRequest({String? baseUrl, http.Client? client})
    : baseUrl = baseUrl ?? ApiConfig.baseUrl,
      _client = client ?? http.Client();

  static const String _tokenKey = 'bakara_token';
  static const String _profileKey = 'bakara_cache_profile';
  static const String accountCachePrefix = 'bakara_cache_';
  static const Duration _timeout = Duration(seconds: 30);

  final String baseUrl;
  final http.Client _client;
  SharedPreferences? _prefs;

  String? token;

  /// HTTP status code dari respons terakhir.
  int? lastStatusCode;

  /// Status login yang bisa didengarkan widget (drawer, shell, dsb.).
  /// Contoh: `ValueListenableBuilder(valueListenable: request.session, ...)`.
  final ValueNotifier<bool> session = ValueNotifier(false);

  static const String ssoCallbackScheme = 'bakara';
  static const String ssoFailedMessage =
      'Login SSO UI gagal. Silakan coba lagi.';

  Map<String, String> get authHeaders => {
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Token $token',
  };

  String? get currentUsername {
    final user = jsonData['user'];
    if (user is Map && user['username'] != null) {
      final name = user['username'].toString().trim();
      if (name.isNotEmpty) return name;
    }
    final profile = jsonData['profile'];
    if (profile is Map && profile['username'] != null) {
      final name = profile['username'].toString().trim();
      if (name.isNotEmpty) return name;
    }
    if (jsonData['username'] != null) {
      final name = jsonData['username'].toString().trim();
      if (name.isNotEmpty) return name;
    }
    final cached = cachedProfile?['username']?.toString().trim();
    if (cached != null && cached.isNotEmpty) return cached;
    return null;
  }

  @override
  Future init() async {
    if (_prefs != null) return;
    _prefs = await SharedPreferences.getInstance();
    _setToken(_prefs!.getString(_tokenKey), save: false);
    final profile = loggedIn ? cachedProfile : null;
    if (profile != null) saveProfile(profile);
  }

  /// [session] diubah paling akhir supaya pendengarnya membaca data yang benar.
  void _setToken(
    String? value, {
    bool save = true,
    Map<String, dynamic>? loginData,
  }) {
    final previous = token;
    token = (value == null || value.isEmpty) ? null : value;
    loggedIn = token != null;
    headers
      ..clear()
      ..addAll(authHeaders);
    if (!loggedIn || (save && token != previous)) {
      jsonData = {};
      for (final key in _prefs?.getKeys().toList() ?? const <String>[]) {
        if (key.startsWith(accountCachePrefix)) _prefs?.remove(key);
      }
    }
    if (loginData != null) {
      jsonData = loginData;
      final profile = loginData['profile'];
      if (profile is Map) saveProfile(Map<String, dynamic>.from(profile));
    }
    if (save) {
      if (token == null) {
        _prefs?.remove(_tokenKey);
      } else {
        _prefs?.setString(_tokenKey, token!);
      }
    }
    session.value = loggedIn;
  }

  void markLoggedOut() => _setToken(null);

  Future<bool> restoreSession() async {
    await init();
    if (token == null) return false;
    try {
      await fetchProfile().timeout(const Duration(seconds: 3));
    } catch (_) {}
    session.value = loggedIn;
    return loggedIn;
  }

  Map<String, dynamic>? get cachedProfile {
    final current = jsonData['profile'];
    if (current is Map) return Map<String, dynamic>.from(current);
    final saved = _prefs?.getString(_profileKey);
    if (saved == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(saved) as Map);
    } catch (_) {
      return null;
    }
  }

  void saveProfile(Map<String, dynamic> profile) {
    final user = jsonData['user'];
    jsonData = {
      ...jsonData,
      'profile': profile,
      'user': {
        if (user is Map) ...user,
        for (final key in const ['id', 'username', 'email']) key: profile[key],
      },
    };
    _prefs?.setString(_profileKey, jsonEncode(profile));
  }

  Future<Map<String, dynamic>?> fetchProfile() async {
    await init();
    final request = http.Request('GET', Uri.parse(_url(ApiConfig.profile)))
      ..headers.addAll(authHeaders);
    final (code, body) = await _exchange(request);
    if (code == 401 || code == 403) {
      markLoggedOut();
      return null;
    }
    if (code == 200 && body is Map && body['profile'] is Map) {
      final profile = Map<String, dynamic>.from(body['profile'] as Map);
      saveProfile(profile);
      return profile;
    }
    throw http.ClientException('HTTP $code', request.url);
  }

  Future<dynamic> deactivateAccount(String username) async {
    final response = await _send('DELETE', ApiConfig.profile, {
      'confirm': username,
    });
    if (response is Map && response['status'] == true) markLoggedOut();
    return response;
  }

  @override
  Future<dynamic> login(String url, dynamic data) async {
    await init();
    final response = await _send('POST', url, data, withToken: false);
    if (response is Map &&
        response['status'] == true &&
        response['token'] is String) {
      _setToken(
        response['token'] as String,
        loginData: Map<String, dynamic>.from(response),
      );
    }
    return response;
  }

  Future<Map<String, dynamic>?> loginWithSso() async {
    final verifier = _randomVerifier();
    final challenge = base64Url
        .encode(sha256.convert(ascii.encode(verifier)).bytes)
        .replaceAll('=', '');
    final redirectUri = kIsWeb
        ? '${Uri.base.origin}/auth.html'
        : '$ssoCallbackScheme://sso';
    final url = Uri.parse(_url(ApiConfig.ssoLogin)).replace(
      queryParameters: {
        'redirect_uri': redirectUri,
        'code_challenge': challenge,
      },
    );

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
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  String _url(String pathOrUrl) =>
      pathOrUrl.startsWith('http') ? pathOrUrl : '$baseUrl$pathOrUrl';

  /// Token hanya boleh terkirim ke server Bakara, bukan ke URL luar.
  Map<String, String> _headersFor(Uri uri) =>
      uri.origin == Uri.parse(baseUrl).origin
      ? authHeaders
      : {'Accept': 'application/json'};

  @override
  Future<dynamic> get(String url) => _send('GET', url, null);

  @override
  Future<dynamic> post(String url, dynamic data) => _send('POST', url, data);

  @override
  Future<dynamic> postJson(String url, dynamic data) =>
      _send('POST', url, data);

  @override
  Future<dynamic> logout(String url) async {
    await init();
    final usedToken = token;
    try {
      return await _send('POST', url, null).timeout(const Duration(seconds: 5));
    } finally {
      if (token == usedToken) markLoggedOut();
    }
  }

  Future<dynamic> patchJson(String url, dynamic data) =>
      _send('PATCH', url, data);

  Future<dynamic> putJson(String url, dynamic data) => _send('PUT', url, data);

  Future<dynamic> delete(String url) => _send('DELETE', url, null);

  Future<dynamic> sendMultipart(
    String method,
    String url, {
    Map<String, String> fields = const {},
    Map<String, (String filename, List<int> bytes)> files = const {},
  }) async {
    await init();
    final uri = Uri.parse(_url(url));
    final request = http.MultipartRequest(method, uri)
      ..headers.addAll(_headersFor(uri))
      ..fields.addAll(fields);
    files.forEach(
      (field, file) => request.files.add(
        http.MultipartFile.fromBytes(field, file.$2, filename: file.$1),
      ),
    );
    return _dispatch(request);
  }

  Future<dynamic> _send(
    String method,
    String url,
    dynamic data, {
    bool withToken = true,
  }) async {
    await init();
    final uri = Uri.parse(_url(url));
    final request = http.Request(method, uri)
      ..headers.addAll(
        withToken ? _headersFor(uri) : {'Accept': 'application/json'},
      );
    if (data != null) {
      request.headers['Content-Type'] = 'application/json; charset=UTF-8';
      request.body = data is String ? data : jsonEncode(data);
    }
    return _dispatch(request);
  }

  Future<dynamic> _dispatch(http.BaseRequest request) async =>
      (await _exchange(request)).$2;

  static bool _isTokenRejected(int code, dynamic body) =>
      code == 401 ||
      (code == 403 &&
          body is Map &&
          const {
            'Invalid token.',
            'User inactive or deleted.',
          }.contains(body['detail']));

  Future<(int, dynamic)> _exchange(http.BaseRequest request) async {
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(_timeout);
    final code = response.statusCode;
    lastStatusCode = code;
    final sentAuth = request.headers['Authorization'];
    if (sentAuth != null && sentAuth != authHeaders['Authorization']) {
      throw http.ClientException('Sesi sudah berganti.', request.url);
    }
    if (response.bodyBytes.isEmpty) {
      if (sentAuth != null && code == 401) markLoggedOut();
      // Map kosong berarti sukses (204) bagi modul lain, jadi error harus berisi.
      return (
        code,
        <String, dynamic>{
          if (code >= 400) ...{
            'status': false,
            if (code == 401) 'detail': 'Invalid token.',
            'message': 'Server mengembalikan error $code.',
          },
        },
      );
    }
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (sentAuth != null && _isTokenRejected(code, body)) markLoggedOut();
      return (code, body);
    } on FormatException {
      if (sentAuth != null && code == 401) markLoggedOut();
      // Bukan JSON (mis. halaman error HTML 404/500 dari Django).
      return (
        code,
        <String, dynamic>{
          'status': false,
          'message':
              'Server mengembalikan error $code. '
              'Pastikan server Django Bakara sudah versi terbaru dan berjalan.',
        },
      );
    }
  }
}