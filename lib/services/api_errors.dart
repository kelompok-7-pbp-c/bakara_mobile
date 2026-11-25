/// Ubah respons gagal dari DRF Bakara menjadi satu pesan yang bisa ditampilkan.
///
/// Format respons: `{status, message, errors: {field: [pesan, ...]}}`
/// atau `{detail: ...}` untuk 401/403 bawaan DRF.
String describeApiError(dynamic response, {String fallback = 'Terjadi kesalahan.'}) {
  if (response is! Map) return fallback;
  final errors = response['errors'];
  if (errors is Map && errors.isNotEmpty) {
    return errors.values
        .expand((value) => value is List ? value : [value])
        .map((value) => value.toString())
        .join('\n');
  }
  return (response['message'] ?? response['detail'] ?? fallback).toString();
}
