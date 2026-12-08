import 'dart:async';

import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../services/bakara_request.dart';
import '../models/minat.dart';

/// Error dari modul Minat. [unauthorized] berarti sesi sudah berakhir dan
/// pengguna perlu masuk lagi.
class MinatException implements Exception {
  const MinatException(this.message, {this.unauthorized = false});

  final String message;
  final bool unauthorized;

  @override
  String toString() => message;
}

class MinatService {
  MinatService._();

  static const _timeout = Duration(seconds: 12);
  static const pesanSesiBerakhir =
      'Sesi kamu telah berakhir. Silakan masuk kembali.';

  static Future<List<Minat>> fetch(BakaraRequest request, String peran) async {
    final (code, response) = await _kirim(
      request,
      () => request.get('${ApiConfig.minat}?peran=$peran'),
    );
    if (_sukses(code) && response is Map && response['minat'] is List) {
      return (response['minat'] as List)
          .whereType<Map>()
          .map((item) => Minat.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }
    throw _error(response, 'Gagal memuat daftar minat.');
  }

  static Future<void> tandai(BakaraRequest request, String barangId) async {
    final (code, response) = await _kirim(
      request,
      () => request.postJson(ApiConfig.minat, {'barang': barangId}),
    );
    if (_sukses(code) && response is Map && response.containsKey('id')) {
      return;
    }
    throw _error(response, 'Gagal menandai minat.');
  }

  /// Server membalas 204 tanpa body bila berhasil. Hanya status 200/204 yang
  /// dianggap sukses: body kosong atau error validasi bukan tanda berhasil.
  static Future<void> batalkan(BakaraRequest request, String minatId) async {
    final (code, response) = await _kirim(
      request,
      () => request.delete('${ApiConfig.minat}$minatId/'),
    );
    if (code == 204 || code == 200) return;
    throw _error(response, 'Gagal membatalkan minat.');
  }

  static Future<void> proses(BakaraRequest request, String minatId) async {
    final (code, response) = await _kirim(
      request,
      () =>
          request.postJson('${ApiConfig.minat}$minatId/proses-transaksi/', {}),
    );
    if (_sukses(code) && response is Map && response['transaksi'] != null) {
      return;
    }
    throw _error(response, 'Gagal memproses peminat.');
  }

  static bool _sukses(int? code) => code != null && code >= 200 && code < 300;

  /// Kirim request dan ubah gangguan jaringan / sesi kedaluwarsa menjadi
  /// [MinatException] yang pesannya bisa langsung ditampilkan.
  static Future<(int?, dynamic)> _kirim(
    BakaraRequest request,
    Future<dynamic> Function() kirim,
  ) async {
    final usedToken = request.token;
    final dynamic response;
    try {
      response = await kirim().timeout(_timeout);
    } on TimeoutException {
      throw const MinatException(
        'Server tidak merespons. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException catch (error) {
      if (error.message == 'Sesi sudah berganti.') {
        throw const MinatException('Sesi sudah berganti. Memuat ulang data.');
      }
      throw const MinatException(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    }
    final code = request.lastStatusCode;
    if (_sesiDitolak(code, response)) {
      // BakaraRequest biasanya sudah mengeluarkan pengguna. Guard token
      // mencegah respons lama akun A mengeluarkan akun B yang baru masuk.
      if (usedToken != null && usedToken == request.token) {
        request.markLoggedOut();
      }
      throw const MinatException(pesanSesiBerakhir, unauthorized: true);
    }
    return (code, response);
  }

  static bool _sesiDitolak(int? code, dynamic response) =>
      code == 401 ||
      (code == 403 &&
          response is Map &&
          const {
            'Invalid token.',
            'User inactive or deleted.',
          }.contains(response['detail']));

  static MinatException _error(dynamic response, String fallback) {
    if (response is Map) {
      final detail = response['detail'];
      if (detail != null && detail.toString().isNotEmpty) {
        return MinatException(detail.toString());
      }
      final errors = response.entries
          .where(
            (entry) =>
                entry.value != null &&
                !const {'detail', 'status', 'message'}.contains(entry.key),
          )
          .map(
            (entry) => entry.value is List
                ? (entry.value as List)
                      .where((value) => value != null)
                      .join(' ')
                : entry.value.toString(),
          )
          .where((value) => value.isNotEmpty)
          .join('\n');
      if (errors.isNotEmpty) return MinatException(errors);
      final message = response['message'];
      if (message != null && message.toString().isNotEmpty) {
        return MinatException(message.toString());
      }
    }
    return MinatException(fallback);
  }
}
