import 'dart:convert';

List<Barang> barangFromJson(dynamic jsonData) {
  List<dynamic> list = const [];
  if (jsonData is String) {
    final parsed = json.decode(jsonData);
    if (parsed is Map && parsed['barang'] is List) {
      list = parsed['barang'] as List<dynamic>;
    } else if (parsed is List) {
      list = parsed;
    }
  } else if (jsonData is Map && jsonData['barang'] is List) {
    list = jsonData['barang'] as List<dynamic>;
  } else if (jsonData is List) {
    list = jsonData;
  }
  return list
      .whereType()
      .map((x) => Barang.fromJson(Map<String, dynamic>.from(x)))
      .toList();
}

class Barang {
  final String id;
  final String penjualId;
  final String penjualUsername;
  final String nama;
  final String deskripsi;
  final String kategori;
  final String kategoriDisplay;
  final String jenis;
  final String jenisDisplay;
  final String kondisi;
  final String kondisiDisplay;
  final String status;
  final String statusDisplay;
  final int? harga;
  final String hargaDisplay;
  final String lokasi;
  final String fotoUrl;
  final String dibuatPada;
  final String diperbaruiPada;
  final bool bisaDiedit;
  final bool bisaDihapus;
  final bool sudahBerminat;

  Barang({
    required this.id,
    required this.penjualId,
    required this.penjualUsername,
    required this.nama,
    required this.deskripsi,
    required this.kategori,
    required this.kategoriDisplay,
    required this.jenis,
    required this.jenisDisplay,
    required this.kondisi,
    required this.kondisiDisplay,
    required this.status,
    required this.statusDisplay,
    required this.harga,
    required this.hargaDisplay,
    required this.lokasi,
    required this.fotoUrl,
    required this.dibuatPada,
    required this.diperbaruiPada,
    required this.bisaDiedit,
    required this.bisaDihapus,
    this.sudahBerminat = false,
  });

  factory Barang.fromJson(Map<String, dynamic> json) => Barang(
        id: json['id']?.toString() ?? '',
        penjualId: json['penjual']?.toString() ?? '',
        penjualUsername: json['penjual_username']?.toString() ?? '',
        nama: json['nama']?.toString() ?? 'Barang Tanpa Nama',
        deskripsi: json['deskripsi']?.toString() ?? '',
        kategori: json['kategori']?.toString() ?? 'lainnya',
        kategoriDisplay: json['kategori_display']?.toString() ?? 'Lainnya',
        jenis: json['jenis']?.toString() ?? 'jual',
        jenisDisplay: json['jenis_display']?.toString() ?? 'Dijual',
        kondisi: json['kondisi']?.toString() ?? 'baik',
        kondisiDisplay: json['kondisi_display']?.toString() ?? 'Baik',
        status: json['status']?.toString() ?? 'tersedia',
        statusDisplay: json['status_display']?.toString() ?? 'Tersedia',
        harga: json['harga'] is int
            ? json['harga'] as int
            : int.tryParse(json['harga']?.toString() ?? ''),
        hargaDisplay: json['harga_display']?.toString() ?? 'Gratis',
        lokasi: json['lokasi']?.toString() ?? '',
        fotoUrl: json['foto_url']?.toString() ?? '',
        dibuatPada: json['dibuat_pada']?.toString() ?? '',
        diperbaruiPada: json['diperbarui_pada']?.toString() ?? '',
        bisaDiedit: json['bisa_diedit'] == true,
        bisaDihapus: json['bisa_dihapus'] == true,
        sudahBerminat: json['sudah_berminat'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'penjual': penjualId,
        'penjual_username': penjualUsername,
        'nama': nama,
        'deskripsi': deskripsi,
        'kategori': kategori,
        'kategori_display': kategoriDisplay,
        'jenis': jenis,
        'jenis_display': jenisDisplay,
        'kondisi': kondisi,
        'kondisi_display': kondisiDisplay,
        'status': status,
        'status_display': statusDisplay,
        'harga': harga,
        'harga_display': hargaDisplay,
        'lokasi': lokasi,
        'foto_url': fotoUrl,
        'dibuat_pada': dibuatPada,
        'diperbarui_pada': diperbaruiPada,
        'bisa_diedit': bisaDiedit,
        'bisa_dihapus': bisaDihapus,
        'sudah_berminat': sudahBerminat,
      };
}