import '../../config/api_config.dart';
import '../../services/bakara_request.dart';
import '../models/transaksi.dart';

//mException khusus ketika pemanggilan API transaksi gagal
class TransaksiException implements Exception {
  const TransaksiException(this.message, {this.unauthorized = false});

  final String message;
  final bool unauthorized;

  @override
  String toString() => message;
}

class TransaksiService {
  TransaksiService._();

  // Mengambil daftar transaksi dari DRF menggunakan sesi/token BakaraRequest.
  static Future<List<Transaksi>> fetchTransaksi(
    BakaraRequest request, {
    String status = 'semua',
    String peran = 'semua',
  }) async {
    if (!request.loggedIn) {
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

    final path = Uri(
      path: ApiConfig.transaksi,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    ).toString();

    final response = await request
        .get(path)
        .timeout(const Duration(seconds: 10));

    if (response is Map && response.containsKey('transaksi')) {
      return transaksiFromJson(response);
    }

    if (response is List) {
      return transaksiFromJson(response);
    }

    // DRF mengembalikan {'detail': '...'} saat token tidak valid / kedaluwarsa (401/403)
    if (response is Map && response.containsKey('detail')) {
      final detail = response['detail'].toString();
      if (detail.toLowerCase().contains('token') ||
          detail.toLowerCase().contains('authentication') ||
          detail.toLowerCase().contains('credentials')) {
        request.markLoggedOut();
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

  /// Mengirim aksi transaksi ('setujui' | 'tolak' | 'selesai' | 'batalkan').
  static Future<Map<String, dynamic>> kirimAksi(
    BakaraRequest request, {
    required String transaksiId,
    required String aksi,
  }) async {
    if (!request.loggedIn) {
      return {'success': false, 'message': 'Anda belum masuk ke akun Bakara.'};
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

      if (response is Map && response.containsKey('detail')) {
        return {
          'success': false,
          'message': response['detail'].toString(),
        };
      }

      return {
        'success': false,
        'message': response is Map && response['message'] != null
            ? response['message'].toString()
            : 'Gagal memproses aksi transaksi.',
      };
    } catch (e) {
      return {'success': false, 'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }
}