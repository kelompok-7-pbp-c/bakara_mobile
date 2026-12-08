/// Error dari DRF Bakara, dipisah per field seperti form di web.
///
/// Format respons: `{status, message, errors: {field: [pesan, ...]}}`
/// atau `{detail: ...}` untuk 401/403 bawaan DRF. Pesannya berasal dari form
/// Django yang sama dengan website, jadi teksnya identik.
class ApiErrors {
  ApiErrors(this.fields, this.general);

  /// Error per field (`username`, `email`, `password1`, `photo`, ...).
  final Map<String, List<String>> fields;

  /// Error yang tidak terikat ke field (`.alert-error` di atas form).
  final List<String> general;

  static const _nonFieldKeys = {'__all__', 'non_field_errors'};

  static const empty = _EmptyApiErrors();

  List<String> of(String field) => fields[field] ?? const [];

  /// Salinan dengan error satu field diganti ([message] null = valid).
  ApiErrors withField(String field, String? message) => ApiErrors({
        for (final e in fields.entries)
          if (e.key != field) e.key: e.value,
        if (message != null) field: [message],
      }, general);

  factory ApiErrors.fromResponse(dynamic response, {String fallback = 'Terjadi kesalahan.'}) {
    final fields = <String, List<String>>{};
    final general = <String>[];
    if (response is Map) {
      final errors = response['errors'];
      if (errors is Map) {
        errors.forEach((key, value) {
          final messages = [
            for (final e in value is List ? value : [value])
              if (e != null && e.toString().isNotEmpty) e.toString(),
          ];
          if (messages.isEmpty) return;
          if (_nonFieldKeys.contains(key)) {
            general.addAll(messages);
          } else {
            fields[key.toString()] = messages;
          }
        });
      }
      if (fields.isEmpty && general.isEmpty) {
        general.add((response['message'] ?? response['detail'] ?? fallback).toString());
      }
    } else {
      general.add(fallback);
    }
    return ApiErrors(fields, general);
  }
}

class _EmptyApiErrors implements ApiErrors {
  const _EmptyApiErrors();

  @override
  Map<String, List<String>> get fields => const {};

  @override
  List<String> get general => const [];

  @override
  List<String> of(String field) => const [];

  @override
  ApiErrors withField(String field, String? message) =>
      ApiErrors({if (message != null) field: [message]}, const []);
}

/// Satu kalimat dari respons gagal (untuk SnackBar).
String describeApiError(dynamic response, {String fallback = 'Terjadi kesalahan.'}) {
  final errors = ApiErrors.fromResponse(response, fallback: fallback);
  return [...errors.general, ...errors.fields.values.expand((e) => e)].join('\n');
}
