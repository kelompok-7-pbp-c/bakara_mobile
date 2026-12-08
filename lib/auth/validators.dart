import 'dart:async';

import 'auth_navigation.dart' show requiredFieldMessage;

/// Validasi di perangkat, aturannya sama dengan RegisterForm & ProfileForm
/// (Django). Server tetap memvalidasi ulang; ini hanya supaya pengguna
/// langsung tahu. Mengembalikan null jika valid.
class Validators {
  Validators._();

  static String? username(String value) {
    final v = value.trim();
    if (v.isEmpty) return requiredFieldMessage;
    if (!RegExp(r'^[\p{L}\p{N}_.@+-]+$', unicode: true).hasMatch(v)) {
      return 'Enter a valid username. This value may contain only letters, '
          'numbers, and @/./+/-/_ characters.';
    }
    return null;
  }

  static String? email(String value) {
    final v = value.trim().toLowerCase();
    if (v.isEmpty) return requiredFieldMessage;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)) {
      return 'Enter a valid email address.';
    }
    return v.endsWith('@ui.ac.id') ? null : 'Email harus menggunakan domain @ui.ac.id.';
  }

  static String? password(String value) {
    if (value.isEmpty) return requiredFieldMessage;
    if (value.length < 8) {
      return 'This password is too short. It must contain at least 8 characters.';
    }
    return RegExp(r'^\d+$').hasMatch(value) ? 'This password is entirely numeric.' : null;
  }

  static String? confirmation(String value, String password) {
    if (value.isEmpty) return requiredFieldMessage;
    return value == password ? null : 'The two password fields didn’t match.';
  }

  static String? fullName(String value) {
    final v = value.trim();
    if (v.isEmpty) return requiredFieldMessage;
    return v.length < 2 ? 'Nama lengkap terlalu pendek.' : null;
  }

  static String? faculty(String? value) =>
      value == null || value.isEmpty ? requiredFieldMessage : null;

  static String? angkatan(String value) {
    if (value.trim().isEmpty) return requiredFieldMessage;
    final year = int.tryParse(value.trim());
    final now = DateTime.now().year;
    return year == null || year < 1950 || year > now
        ? 'Angkatan harus antara 1950 dan $now.'
        : null;
  }

  static String? whatsapp(String value) {
    if (value.trim().isEmpty) return requiredFieldMessage;
    final number = value.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^(?:\+?62|0)8[0-9]{7,12}$').hasMatch(number)
        ? null
        : 'Nomor WhatsApp tidak valid. Contoh: 081234567890.';
  }

  static String? lineId(String value) {
    final v = value.trim().toLowerCase();
    return v.isEmpty || RegExp(r'^[a-z0-9._-]{4,20}$').hasMatch(v)
        ? null
        : 'ID LINE harus 4–20 karakter dan hanya berisi huruf, angka, '
              'titik, tanda hubung, atau garis bawah.';
  }
}

/// Menunda aksi sampai pengguna berhenti mengetik. Satu timer per field, jadi
/// pindah field dengan cepat tidak membatalkan validasi field sebelumnya.
class FieldDebouncer {
  FieldDebouncer([this.delay = const Duration(milliseconds: 500)]);

  final Duration delay;
  final Map<String, Timer> _timers = {};

  void run(String field, void Function() action) {
    _timers[field]?.cancel();
    _timers[field] = Timer(delay, action);
  }

  void cancel() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }
}
