import '../../config/api_config.dart';
import '../../services/bakara_request.dart';
import '../models/minat.dart';

class MinatService {
  MinatService._();

  static Future<List<Minat>> fetch(BakaraRequest request, String peran) async {
    final response = await request
        .get('${ApiConfig.minat}?peran=$peran')
        .timeout(const Duration(seconds: 12));
    if (response is Map && response['minat'] is List) {
      return (response['minat'] as List)
          .whereType<Map>()
          .map((item) => Minat.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }
    throw _error(response, 'Gagal memuat daftar minat.');
  }

  static Future<void> tandai(BakaraRequest request, String barangId) async {
    final response = await request.postJson(
      ApiConfig.minat,
      {'barang': barangId},
    ).timeout(const Duration(seconds: 12));
    if (response is Map && response.containsKey('id')) return;
    throw _error(response, 'Gagal menandai minat.');
  }

  static Future<void> batalkan(BakaraRequest request, String minatId) async {
    final response = await request
        .delete('${ApiConfig.minat}$minatId/')
        .timeout(const Duration(seconds: 12));
    if (response is Map && response.isEmpty) return;
    if (response is Map && response['detail'] == null && response['status'] == null) return;
    throw _error(response, 'Gagal membatalkan minat.');
  }

  static Future<void> proses(BakaraRequest request, String minatId) async {
    final response = await request
        .postJson('${ApiConfig.minat}$minatId/proses-transaksi/', {})
        .timeout(const Duration(seconds: 12));
    if (response is Map && response['transaksi'] != null) return;
    throw _error(response, 'Gagal memproses peminat.');
  }

  static Exception _error(dynamic response, String fallback) {
    if (response is Map) {
      final detail = response['detail']?.toString();
      if (detail != null && detail.isNotEmpty) return Exception(detail);
      final errors = response.entries
          .where((entry) => entry.key != 'status' && entry.key != 'message')
          .map((entry) => entry.value is List
              ? (entry.value as List).join(' ')
              : entry.value.toString())
          .where((value) => value.isNotEmpty)
          .join('\n');
      if (errors.isNotEmpty) return Exception(errors);
      if (response['message'] != null) return Exception(response['message'].toString());
    }
    return Exception(fallback);
  }
}
