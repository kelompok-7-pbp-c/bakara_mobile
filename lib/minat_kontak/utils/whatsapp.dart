/// Alamat WhatsApp yang dicoba berurutan untuk menghubungi kontak: link dari
/// server lebih dulu (hanya http/https), lalu link wa.me dari nomornya.
/// Daftar kosong berarti tidak ada nomor yang bisa dipakai.
List<Uri> whatsappUris({required String link, required String nomor}) {
  final uris = <Uri>[];
  final dariLink = Uri.tryParse(link.trim());
  if (dariLink != null &&
      (dariLink.scheme == 'https' || dariLink.scheme == 'http') &&
      dariLink.host.isNotEmpty) {
    uris.add(dariLink);
  }
  final digits = normalisasiNomorWhatsapp(nomor);
  if (digits != null) {
    final dariNomor = Uri.https('wa.me', '/$digits');
    if (!uris.contains(dariNomor)) uris.add(dariNomor);
  }
  return uris;
}

/// Ubah nomor seperti `0812-3456-7890`, `+62 812 3456 7890`, atau
/// `812345678` menjadi format internasional `62812...` yang diterima wa.me.
/// Mengembalikan null jika isinya bukan nomor (mis. `-` atau kosong).
String? normalisasiNomorWhatsapp(String nomor) {
  var digits = nomor.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('00')) digits = digits.substring(2);
  if (digits.startsWith('0')) {
    digits = '62${digits.substring(1)}';
  } else if (digits.startsWith('8')) {
    digits = '62$digits';
  }
  return digits.length >= 8 ? digits : null;
}
