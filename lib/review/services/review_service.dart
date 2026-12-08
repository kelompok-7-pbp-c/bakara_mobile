import '../../config/api_config.dart';
import '../../services/bakara_request.dart';
import '../models/review.dart';

/// Exception khusus ketika pemanggilan API review gagal.
class ReviewException implements Exception {
  const ReviewException(this.message, {this.unauthorized = false});

  final String message;
  final bool unauthorized;

  @override
  String toString() => message;
}

/// Service HTTP untuk komunikasi modul Rating & Review dengan DRF Bakara.
class ReviewService {
  ReviewService._();

  /// Batas panjang komentar yang sama dengan `ReviewForm.MAX_KOMENTAR` di Django.
  static const int maxKomentarLength = 500;

  static bool _isAuthError(int? statusCode, String message) {
    if (statusCode == 401) return true;
    final lower = message.toLowerCase();
    return lower.contains('token') ||
        lower.contains('authentication') ||
        lower.contains('credentials');
  }

  /// Mengambil daftar ulasan dari `GET /api/v1/reviews/`. Boleh dipanggil tanpa login.
  /// [transaksiId] dan [rating] diteruskan sebagai query parameter ke DRF.
  /// [revieweeId] dan [reviewerId] memfilter hasil di sisi klien bila diisi.
  static Future<List<Review>> fetchReviews(
    BakaraRequest request, {
    String? transaksiId,
    int? rating,
    String? revieweeId,
    String? reviewerId,
  }) async {
    final queryParams = <String, String>{};
    if (transaksiId != null && transaksiId.isNotEmpty) {
      queryParams['transaksi'] = transaksiId;
    }
    if (rating != null && rating >= 1 && rating <= 5) {
      queryParams['rating'] = rating.toString();
    }

    final path = Uri(
      path: ApiConfig.reviews,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    ).toString();

    final usedToken = request.token;
    final response = await request
        .get(path)
        .timeout(const Duration(seconds: 10));
    final statusCode = request.lastStatusCode;

    if (response is List || (response is Map && response['results'] is List)) {
      var list = reviewFromJson(response);
      if (revieweeId != null && revieweeId.isNotEmpty) {
        list = list.where((r) => r.revieweeId == revieweeId).toList();
      }
      if (reviewerId != null && reviewerId.isNotEmpty) {
        list = list.where((r) => r.reviewerId == reviewerId).toList();
      }
      return list;
    }

    if (statusCode == 401) {
      if (usedToken != null && usedToken == request.token) {
        request.markLoggedOut();
      }
      throw const ReviewException(
        'Sesi telah berakhir. Silakan masuk kembali.',
        unauthorized: true,
      );
    }

    // DRF mengembalikan {'detail': '...'} saat token tidak valid.
    if (response is Map && response.containsKey('detail')) {
      final detail = response['detail'].toString();
      if (_isAuthError(statusCode, detail)) {
        if (usedToken != null && usedToken == request.token) {
          request.markLoggedOut();
        }
        throw const ReviewException(
          'Sesi telah berakhir. Silakan masuk kembali.',
          unauthorized: true,
        );
      }
      throw ReviewException(detail);
    }

    if (response is Map && response['status'] == false) {
      throw ReviewException(
        response['message']?.toString() ?? 'Gagal memuat daftar ulasan.',
      );
    }

    throw const ReviewException('Format respons ulasan tidak dikenali.');
  }

  /// Mengirim ulasan baru (`POST /api/v1/reviews/`, wajib login).
  static Future<Map<String, dynamic>> kirimReview(
    BakaraRequest request, {
    required String transaksiId,
    required int rating,
    required String komentar,
  }) async {
    if (!request.loggedIn) {
      return {
        'success': false,
        'unauthorized': true,
        'message': 'Anda belum masuk ke akun Bakara.',
      };
    }

    final validationError = _validateInput(rating: rating, komentar: komentar);
    if (validationError != null) {
      return {'success': false, 'message': validationError};
    }

    final usedToken = request.token;
    try {
      final response = await request
          .postJson(ApiConfig.reviews, {
            'transaksi': transaksiId,
            'rating': rating,
            'komentar': komentar.trim(),
          })
          .timeout(const Duration(seconds: 10));

      return _handleMutationResponse(
        request,
        response,
        usedToken: usedToken,
        successMessage: 'Ulasan berhasil dikirim.',
        fallbackError: 'Gagal mengirim ulasan.',
      );
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

  /// Memperbarui ulasan milik sendiri (`PATCH /api/v1/reviews/<id>/`, wajib login).
  static Future<Map<String, dynamic>> ubahReview(
    BakaraRequest request, {
    required String reviewId,
    required int rating,
    required String komentar,
  }) async {
    if (!request.loggedIn) {
      return {
        'success': false,
        'unauthorized': true,
        'message': 'Anda belum masuk ke akun Bakara.',
      };
    }

    final validationError = _validateInput(rating: rating, komentar: komentar);
    if (validationError != null) {
      return {'success': false, 'message': validationError};
    }

    final usedToken = request.token;
    try {
      final response = await request
          .patchJson('${ApiConfig.reviews}$reviewId/', {
            'rating': rating,
            'komentar': komentar.trim(),
          })
          .timeout(const Duration(seconds: 10));

      return _handleMutationResponse(
        request,
        response,
        usedToken: usedToken,
        successMessage: 'Ulasan berhasil diperbarui.',
        fallbackError: 'Gagal memperbarui ulasan.',
      );
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

  /// Menghapus ulasan milik sendiri (`DELETE /api/v1/reviews/<id>/`, wajib login).
  /// Server DRF mengembalikan `204 No Content` (body kosong → Map kosong `{}`).
  static Future<Map<String, dynamic>> hapusReview(
    BakaraRequest request, {
    required String reviewId,
  }) async {
    if (!request.loggedIn) {
      return {
        'success': false,
        'unauthorized': true,
        'message': 'Anda belum masuk ke akun Bakara.',
      };
    }

    final usedToken = request.token;
    try {
      final response = await request
          .delete('${ApiConfig.reviews}$reviewId/')
          .timeout(const Duration(seconds: 10));
      final statusCode = request.lastStatusCode;

      if (statusCode == 200 || statusCode == 204) {
        return {
          'success': true,
          'message': 'Ulasan berhasil dihapus.',
        };
      }

      if (statusCode == 401) {
        if (usedToken != null && usedToken == request.token) {
          request.markLoggedOut();
        }
        return {
          'success': false,
          'unauthorized': true,
          'message': 'Sesi telah berakhir. Silakan masuk kembali.',
        };
      }

      if (response is Map) {
        if (response['detail'] != null &&
            _isAuthError(statusCode, response['detail'].toString())) {
          if (usedToken != null && usedToken == request.token) {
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
          'message': _pesanError(
            response,
            fallback: 'Gagal menghapus ulasan.',
          ),
        };
      }

      return {'success': false, 'message': 'Gagal menghapus ulasan.'};
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

  static String? _validateInput({
    required int rating,
    required String komentar,
  }) {
    if (rating < 1 || rating > 5) {
      return 'Rating harus berupa angka 1 sampai 5.';
    }
    if (komentar.trim().length > maxKomentarLength) {
      return 'Ulasan maksimal $maxKomentarLength karakter.';
    }
    return null;
  }

  static Map<String, dynamic> _handleMutationResponse(
    BakaraRequest request,
    dynamic response, {
    required String? usedToken,
    required String successMessage,
    required String fallbackError,
  }) {
    final statusCode = request.lastStatusCode;

    // Sukses: server mengembalikan objek ulasan yang memiliki 'id'.
    if (response is Map && response.containsKey('id')) {
      return {
        'success': true,
        'message': successMessage,
        'data': Review.fromJson(Map<String, dynamic>.from(response)),
      };
    }

    if (statusCode == 401) {
      if (usedToken != null && usedToken == request.token) {
        request.markLoggedOut();
      }
      return {
        'success': false,
        'unauthorized': true,
        'message': 'Sesi telah berakhir. Silakan masuk kembali.',
      };
    }

    if (response is Map) {
      if (response['detail'] != null &&
          _isAuthError(statusCode, response['detail'].toString())) {
        if (usedToken != null && usedToken == request.token) {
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
        'message': _pesanError(response, fallback: fallbackError),
      };
    }

    return {'success': false, 'message': fallbackError};
  }

  /// Mengambil pesan error yang enak dibaca dari respons DRF.
  /// Bentuknya bisa `{'detail': '...'}`, `{'message': '...'}`,
  /// `{'errors': {...}}`, atau `{'rating': ['...'], 'transaksi': ['...']}`.
  static String _pesanError(
    Map response, {
    String fallback = 'Gagal memproses ulasan.',
  }) {
    if (response['detail'] != null) return response['detail'].toString();
    if (response['message'] != null) return response['message'].toString();

    final source = response['errors'] is Map
        ? response['errors'] as Map
        : response;
    final pesan = <String>[];
    source.forEach((key, value) {
      if (key == 'status') return;
      if (value is List) {
        pesan.addAll(value.map((e) => e.toString()));
      } else if (value != null) {
        pesan.add(value.toString());
      }
    });
    return pesan.isEmpty ? fallback : pesan.join(' ');
  }
}
