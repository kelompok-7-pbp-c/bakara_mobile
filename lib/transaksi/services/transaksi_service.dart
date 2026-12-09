import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import '../../services/bakara_request.dart';
import '../models/transaksi.dart';

// Hasil pengambilan daftar transaksi beserta indikator apakah berasal dari cache offline.
class TransaksiFetchResult {
  const TransaksiFetchResult({
    required this.items,
    this.isFromCache = false,
  });

  final List<Transaksi> items;
  final bool isFromCache;
}

// Exception khusus ketika pemanggilan API transaksi gagal.
class TransaksiException implements Exception {
  const TransaksiException(this.message, {this.unauthorized = false});

  final String message;
  final bool unauthorized;

  @override
  String toString() => message;
}

class TransaksiService {
  TransaksiService._();

  static String _userScope(String? token) {
    if (token == null || token.isEmpty) return 'anon';
    return sha256.convert(utf8.encode(token)).toString().substring(0, 12);
  }

  static String _cacheKey(String? token, String peran, String status) =>
      'bakara_cache_trx_${_userScope(token)}_${peran}_$status';

  static bool _isAuthError(String detail) {
    final lower = detail.toLowerCase();
    return lower.contains('token') ||
        lower.contains('authentication') ||
        lower.contains('credentials');
  }

  // Mengambil daftar transaksi dari DRF menggunakan sesi/token BakaraRequest.
  static Future<List<Transaksi>> fetchTransaksi(
    BakaraRequest request, {
    String status = 'semua',
    String peran = 'semua',
    String search = '',
  }) async {
    final usedToken = request.token;
    if (!request.loggedIn || usedToken == null) {
      throw const TransaksiException(
        'Silakan masuk dengan akun Bakara Anda untuk melihat transaksi.',
        unauthorized: true,
      );
    }

    final queryParams = <String, String>{};
    if (status.isNotEmpty && status != 'semua') {
      queryParams['status'] = status;
    }
    if (peran.isNotEmpty && peran != 'semua') {
      queryParams['peran'] = peran;
    }
    if (search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }

    final path = Uri(
      path: ApiConfig.transaksi,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    ).toString();

    final response = await request
        .get(path)
        .timeout(const Duration(seconds: 10));

    if (response is Map && response['transaksi'] is List) {
      return transaksiFromJson(response);
    }

    if (response is List) {
      return transaksiFromJson(response);
    }

    // DRF mengembalikan {'detail': '...'} saat token tidak valid / kedaluwarsa (401/403).
    if (response is Map && response['detail'] != null) {
      final detail = response['detail'].toString();
      if (_isAuthError(detail)) {
        if (request.token == usedToken) {
          request.markLoggedOut();
        }
        throw const TransaksiException(
          'Sesi telah berakhir. Silakan masuk kembali.',
          unauthorized: true,
        );
      }
      throw TransaksiException(detail);
    }

    if (response is Map && response['status'] == false) {
      throw TransaksiException(
        response['message']?.toString() ?? 'Gagal memuat daftar transaksi.',
      );
    }

    throw const TransaksiException('Format respons transaksi tidak dikenali.');
  }

  // Mengambil daftar transaksi dari server dan menyimpannya ke cache lokal.
  // Jika koneksi gagal/offline (bukan error autentikasi), otomatis memuat cache terakhir.
  static Future<TransaksiFetchResult> fetchTransaksiWithCache(
    BakaraRequest request, {
    String status = 'semua',
    String peran = 'semua',
    String search = '',
  }) async {
    final usedToken = request.token;
    final trimmedSearch = search.trim();
    final key = _cacheKey(usedToken, peran, status);

    try {
      final items = await fetchTransaksi(
        request,
        status: status,
        peran: peran,
        search: trimmedSearch,
      );

      // Jangan tulis cache bila user sudah logout atau berganti akun saat request berlangsung.
      if (trimmedSearch.isEmpty &&
          request.loggedIn &&
          request.token == usedToken) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final encoded = json.encode(items.map((e) => e.toJson()).toList());
          await prefs.setString(key, encoded);
        } catch (_) {}
      }

      return TransaksiFetchResult(items: items, isFromCache: false);
    } on TransaksiException catch (e) {
      if (e.unauthorized || request.token != usedToken || !request.loggedIn) {
        rethrow;
      }
      final cached = await _loadCached(
        usedToken,
        peran: peran,
        status: status,
        searchQuery: trimmedSearch,
      );
      if (cached != null) {
        return TransaksiFetchResult(items: cached, isFromCache: true);
      }
      rethrow;
    } catch (_) {
      if (request.token != usedToken || !request.loggedIn) {
        rethrow;
      }
      final cached = await _loadCached(
        usedToken,
        peran: peran,
        status: status,
        searchQuery: trimmedSearch,
      );
      if (cached != null) {
        return TransaksiFetchResult(items: cached, isFromCache: true);
      }
      throw const TransaksiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda lalu coba lagi.',
      );
    }
  }

  static Future<List<Transaksi>?> _loadCached(
    String? token, {
    required String peran,
    required String status,
    required String searchQuery,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final exactKey = _cacheKey(token, peran, status);
      var raw = prefs.getString(exactKey);
      var usedAllFallback = false;

      if ((raw == null || raw.isEmpty) &&
          (peran != 'semua' || status != 'semua')) {
        raw = prefs.getString(_cacheKey(token, 'semua', 'semua'));
        usedAllFallback = raw != null && raw.isNotEmpty;
      }

      if (raw == null || raw.isEmpty) return null;
      var items = transaksiFromJson(raw);

      if (usedAllFallback) {
        if (peran == 'penjual') {
          items = items.where((t) => t.isPenjual).toList();
        } else if (peran == 'pembeli') {
          items = items.where((t) => !t.isPenjual).toList();
        }

        if (status.isNotEmpty && status != 'semua') {
          final allowedStatuses = status
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toSet();
          items = items
              .where((t) => allowedStatuses.contains(t.status))
              .toList();
        }
      }

      if (searchQuery.isNotEmpty) {
        final q = searchQuery.toLowerCase();
        items = items
            .where(
              (t) =>
                  t.barangNama.toLowerCase().contains(q) ||
                  t.partnerName.toLowerCase().contains(q),
            )
            .toList();
      }
      return items;
    } catch (_) {
      return null;
    }
  }

  // Mengirim aksi transaksi ('setujui' | 'tolak' | 'selesai' | 'batalkan').
  static Future<Map<String, dynamic>> kirimAksi(
    BakaraRequest request, {
    required String transaksiId,
    required String aksi,
  }) async {
    final usedToken = request.token;
    if (!request.loggedIn || usedToken == null) {
      return {
        'success': false,
        'unauthorized': true,
        'message': 'Anda belum masuk ke akun Bakara.',
      };
    }

    try {
      final response = await request
          .postJson('${ApiConfig.transaksi}$transaksiId/aksi/', {'aksi': aksi})
          .timeout(const Duration(seconds: 10));

      if (response is Map && response.containsKey('id')) {
        return {
          'success': true,
          'message': 'Aksi berhasil diproses.',
          'data': Transaksi.fromJson(Map<String, dynamic>.from(response)),
        };
      }

      if (response is Map && response['detail'] != null) {
        final detail = response['detail'].toString();
        if (_isAuthError(detail)) {
          if (request.token == usedToken) {
            request.markLoggedOut();
          }
          return {
            'success': false,
            'unauthorized': true,
            'message': 'Sesi telah berakhir. Silakan masuk kembali.',
          };
        }
        return {
          'success': false,
          'message': detail,
        };
      }

      return {
        'success': false,
        'message': response is Map && response['message'] != null
            ? response['message'].toString()
            : 'Gagal memproses aksi transaksi.',
      };
    } catch (_) {
      return {
        'success': false,
        'message':
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda lalu coba lagi.',
      };
    }
  }
}
