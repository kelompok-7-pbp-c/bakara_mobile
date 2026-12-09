import '../../config/api_config.dart';
import '../../services/bakara_request.dart';
import '../models/barang.dart';

/// Model opsi sederhana untuk dropdown kategori, jenis, dan kondisi barang.
class KatalogOption {
  const KatalogOption({required this.value, required this.label});

  final String value;
  final String label;
}

/// Exception khusus ketika request API Katalog gagal.
class KatalogApiException implements Exception {
  const KatalogApiException(this.message, {this.unauthorized = false});

  final String message;
  final bool unauthorized;

  @override
  String toString() => message;
}

/// Service HTTP untuk komunikasi modul Katalog dengan backend DRF Bakara.
class KatalogService {
  KatalogService._();

  static const List<KatalogOption> kategoriChoices = [
    KatalogOption(value: 'buku', label: 'Buku & Alat Belajar'),
    KatalogOption(value: 'elektronik', label: 'Elektronik & Gadget'),
    KatalogOption(value: 'pakaian', label: 'Pakaian & Aksesoris'),
    KatalogOption(value: 'furnitur', label: 'Furnitur & Dekorasi'),
    KatalogOption(value: 'alat_tulis', label: 'Alat Tulis & Kantor'),
    KatalogOption(value: 'kebutuhan_kos', label: 'Kebutuhan Kos'),
    KatalogOption(value: 'olahraga', label: 'Olahraga & Hobi'),
    KatalogOption(value: 'lainnya', label: 'Lainnya'),
  ];

  static const List<KatalogOption> jenisChoices = [
    KatalogOption(value: 'jual', label: 'Dijual'),
    KatalogOption(value: 'pinjam', label: 'Dipinjamkan'),
    KatalogOption(value: 'donasi', label: 'Didonasikan'),
  ];

  static const List<KatalogOption> kondisiChoices = [
    KatalogOption(value: 'baru', label: 'Baru / Belum Dipakai'),
    KatalogOption(value: 'baik', label: 'Baik (sedikit bekas)'),
    KatalogOption(value: 'layak_pakai', label: 'Layak Pakai (bekas, tapi oke)'),
  ];

  static bool _isUnauthorized(dynamic response, String message) {
    if (response is Map && response['status_code'] == 401) {
      return true;
    }
    final lower = message.toLowerCase();
    return lower.contains('invalid token') ||
        lower.contains('authentication credentials') ||
        lower.contains('token');
  }

  static String _extractErrorMessage(dynamic response, String fallback) {
    if (response is! Map) {
      return fallback;
    }
    if (response['detail'] != null) {
      return response['detail'].toString();
    }
    if (response['message'] != null) {
      return response['message'].toString();
    }

    final messages = <String>[];
    final source =
        response['errors'] is Map ? response['errors'] as Map : response;

    for (final entry in source.entries) {
      if (entry.key == 'status' || entry.key == 'status_code') {
        continue;
      }
      final dynamic value = entry.value;
      if (value is List) {
        for (final item in value) {
          if (item != null) {
            messages.add(item.toString());
          }
        }
      } else if (value != null) {
        messages.add(value.toString());
      }
    }

    return messages.isNotEmpty ? messages.join('\n') : fallback;
  }

  static Never _throwApiError(
    BakaraRequest request,
    dynamic response,
    String fallback, {
    String? usedToken,
  }) {
    final message = _extractErrorMessage(response, fallback);
    if (_isUnauthorized(response, message)) {
      if (usedToken != null && request.token == usedToken) {
        request.markLoggedOut();
      }
      throw const KatalogApiException(
        'Sesi telah berakhir. Silakan masuk kembali.',
        unauthorized: true,
      );
    }
    throw KatalogApiException(message);
  }

  /// GET `/api/v1/barang/` — Mengambil daftar barang publik (bisa tanpa login).
  static Future<List<Barang>> fetchBarang(
    BakaraRequest request, {
    String search = '',
    String kategori = 'semua',
    String jenis = 'semua',
    String sort = '-dibuat_pada',
    String? penjualId,
  }) async {
    final queryParams = <String, String>{};
    if (search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (kategori.isNotEmpty && kategori != 'semua') {
      queryParams['kategori'] = kategori;
    }
    if (jenis.isNotEmpty && jenis != 'semua') {
      queryParams['jenis'] = jenis;
    }
    if (sort.isNotEmpty) {
      queryParams['sort'] = sort;
    }
    if (penjualId != null && penjualId.isNotEmpty) {
      queryParams['penjual'] = penjualId;
    }

    final path = Uri(
      path: ApiConfig.barang,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    ).toString();

    final usedToken = request.token;
    final response =
        await request.get(path).timeout(const Duration(seconds: 10));

    if (response is List) {
      return barangFromJson(response);
    }
    if (response is Map && response['barang'] is List) {
      return barangFromJson(response);
    }
    _throwApiError(
      request,
      response,
      'Gagal memuat daftar katalog.',
      usedToken: usedToken,
    );
  }

  /// POST `/api/v1/barang/` — Menambah barang baru (wajib login, multipart foto).
  static Future<Barang> createBarang(
    BakaraRequest request, {
    required Map<String, String> fields,
    required String filename,
    required List<int> fileBytes,
  }) async {
    final usedToken = request.token;
    if (!request.loggedIn || usedToken == null) {
      throw const KatalogApiException(
        'Silakan masuk terlebih dahulu.',
        unauthorized: true,
      );
    }

    final response = await request
        .sendMultipart(
          'POST',
          ApiConfig.barang,
          fields: fields,
          files: {'foto': (filename, fileBytes)},
        )
        .timeout(const Duration(seconds: 15));

    if (response is Map && response.containsKey('id')) {
      return Barang.fromJson(Map<String, dynamic>.from(response));
    }
    _throwApiError(
      request,
      response,
      'Gagal mengunggah barang.',
      usedToken: usedToken,
    );
  }

  /// PATCH `/api/v1/barang/<id>/` — Mengubah data barang milik sendiri.
  static Future<Barang> updateBarang(
    BakaraRequest request, {
    required String barangId,
    required Map<String, String> fields,
    String? filename,
    List<int>? fileBytes,
  }) async {
    final usedToken = request.token;
    if (!request.loggedIn || usedToken == null) {
      throw const KatalogApiException(
        'Silakan masuk terlebih dahulu.',
        unauthorized: true,
      );
    }

    final url = '${ApiConfig.barang}$barangId/';
    final dynamic response;

    if (filename != null && fileBytes != null) {
      response = await request
          .sendMultipart(
            'PATCH',
            url,
            fields: fields,
            files: {'foto': (filename, fileBytes)},
          )
          .timeout(const Duration(seconds: 15));
    } else {
      final payload = <String, dynamic>{...fields};
      if (payload['jenis'] != 'jual') {
        payload['harga'] = null;
      } else if (payload['harga'] != null) {
        payload['harga'] = int.tryParse(payload['harga'].toString());
      }
      response = await request
          .patchJson(url, payload)
          .timeout(const Duration(seconds: 10));
    }

    if (response is Map && response.containsKey('id')) {
      return Barang.fromJson(Map<String, dynamic>.from(response));
    }
    _throwApiError(
      request,
      response,
      'Gagal memperbarui barang.',
      usedToken: usedToken,
    );
  }

  /// DELETE `/api/v1/barang/<id>/` — Menghapus barang milik sendiri.
  static Future<void> deleteBarang(
    BakaraRequest request,
    String barangId,
  ) async {
    final usedToken = request.token;
    if (!request.loggedIn || usedToken == null) {
      throw const KatalogApiException(
        'Silakan masuk terlebih dahulu.',
        unauthorized: true,
      );
    }

    final response = await request
        .delete('${ApiConfig.barang}$barangId/')
        .timeout(const Duration(seconds: 10));

    if (response is Map && response.isNotEmpty) {
      _throwApiError(
        request,
        response,
        'Gagal menghapus barang.',
        usedToken: usedToken,
      );
    }
  }

  /// POST `/api/v1/minat/` — Menandai minat pada barang dari halaman katalog.
  static Future<void> tandaiMinat(
    BakaraRequest request,
    String barangId,
  ) async {
    final usedToken = request.token;
    if (!request.loggedIn || usedToken == null) {
      throw const KatalogApiException(
        'Silakan masuk untuk menandai minat.',
        unauthorized: true,
      );
    }

    final response = await request
        .postJson(ApiConfig.minat, {'barang': barangId})
        .timeout(const Duration(seconds: 10));

    if (response is Map && response.containsKey('id')) {
      return;
    }
    _throwApiError(
      request,
      response,
      'Gagal menandai minat.',
      usedToken: usedToken,
    );
  }
}