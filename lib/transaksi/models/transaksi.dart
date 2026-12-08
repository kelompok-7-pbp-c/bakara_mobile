import 'dart:convert';

// Mengubah respons JSON (Map/List/String) dari /api/v1/transaksi/ jadi List<Transaksi>
List<Transaksi> transaksiFromJson(dynamic jsonData) {
  List<dynamic> list;
  if (jsonData is String) {
    final parsed = json.decode(jsonData);
    list = parsed is Map && parsed['transaksi'] is List
        ? parsed['transaksi'] as List<dynamic>
        : (parsed is List ? parsed : const []);
  } else if (jsonData is Map && jsonData['transaksi'] is List) {
    list = jsonData['transaksi'] as List<dynamic>;
  } else if (jsonData is List) {
    list = jsonData;
  } else {
    list = const [];
  }
  return list
      .whereType<Map>()
      .map((x) => Transaksi.fromJson(Map<String, dynamic>.from(x)))
      .toList();
}

/// Model representasi satu transaksi dari endpoint DRF Bakara.
class Transaksi {
  final String id;
  final String barangId;
  final String barangNama;
  final String barangJenis;
  final String barangJenisLabel;
  final String barangHargaDisplay;
  final String barangLokasi;
  final String barangFotoUrl;
  final String pembeliId;
  final String pembeliUsername;
  final String penjualId;
  final String penjualUsername;
  final String status;
  final String statusDisplay;
  final String catatanPembeli;
  final String dibuatPadaDisplay;
  final DateTime? waktuUpdate;
  final bool isPenjual;
  final String partnerRole;
  final String partnerName;
  final String partnerWa;
  final String partnerLine;
  final bool sudahDiulas;
  final bool bisaDisetujui;
  final bool bisaDitolak;
  final bool bisaDiselesaikan;
  final bool bisaDibatalkan;

  Transaksi({
    required this.id,
    required this.barangId,
    required this.barangNama,
    required this.barangJenis,
    required this.barangJenisLabel,
    required this.barangHargaDisplay,
    required this.barangLokasi,
    required this.barangFotoUrl,
    required this.pembeliId,
    required this.pembeliUsername,
    required this.penjualId,
    required this.penjualUsername,
    required this.status,
    required this.statusDisplay,
    required this.catatanPembeli,
    required this.dibuatPadaDisplay,
    this.waktuUpdate,
    required this.isPenjual,
    required this.partnerRole,
    required this.partnerName,
    required this.partnerWa,
    required this.partnerLine,
    required this.sudahDiulas,
    required this.bisaDisetujui,
    required this.bisaDitolak,
    required this.bisaDiselesaikan,
    required this.bisaDibatalkan,
  });

  factory Transaksi.fromJson(Map<String, dynamic> json) => Transaksi(
        id: json['id']?.toString() ?? '',
        barangId: json['barang']?.toString() ?? '',
        barangNama: json['barang_nama']?.toString() ?? 'Barang Tanpa Nama',
        barangJenis: json['barang_jenis']?.toString() ?? 'donasi',
        barangJenisLabel: json['barang_jenis_label']?.toString() ?? 'Donasi',
        barangHargaDisplay: json['barang_harga_display']?.toString() ?? 'Gratis',
        barangLokasi: json['barang_lokasi']?.toString() ?? '-',
        barangFotoUrl: json['barang_foto_url']?.toString() ?? '',
        pembeliId: json['pembeli']?.toString() ?? '',
        pembeliUsername: json['pembeli_username']?.toString() ?? '',
        penjualId: json['penjual_id']?.toString() ?? '',
        penjualUsername: json['penjual_username']?.toString() ?? '',
        status: json['status']?.toString() ?? 'menunggu',
        statusDisplay: json['status_display']?.toString() ?? 'Menunggu Persetujuan',
        catatanPembeli: json['catatan_pembeli']?.toString() ?? '',
        dibuatPadaDisplay: json['dibuat_pada_display']?.toString() ?? '',
        waktuUpdate: DateTime.tryParse(
          (json['diperbarui_pada'] ?? json['dibuat_pada'])?.toString() ?? '',
        ),
        isPenjual: json['is_penjual'] == true,
        partnerRole: json['partner_role']?.toString() ?? 'Partner',
        partnerName: json['partner_name']?.toString() ?? 'Pengguna Bakara',
        partnerWa: json['partner_wa']?.toString() ?? '',
        partnerLine: json['partner_line']?.toString() ?? '',
        sudahDiulas: json['sudah_diulas'] == true,
        bisaDisetujui: json['bisa_disetujui'] == true,
        bisaDitolak: json['bisa_ditolak'] == true,
        bisaDiselesaikan: json['bisa_diselesaikan'] == true,
        bisaDibatalkan: json['bisa_dibatalkan'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'barang': barangId,
        'barang_nama': barangNama,
        'barang_jenis': barangJenis,
        'barang_jenis_label': barangJenisLabel,
        'barang_harga_display': barangHargaDisplay,
        'barang_lokasi': barangLokasi,
        'barang_foto_url': barangFotoUrl,
        'pembeli': pembeliId,
        'pembeli_username': pembeliUsername,
        'penjual_id': penjualId,
        'penjual_username': penjualUsername,
        'status': status,
        'status_display': statusDisplay,
        'catatan_pembeli': catatanPembeli,
        'dibuat_pada_display': dibuatPadaDisplay,
        'diperbarui_pada': waktuUpdate?.toIso8601String(),
        'is_penjual': isPenjual,
        'partner_role': partnerRole,
        'partner_name': partnerName,
        'partner_wa': partnerWa,
        'partner_line': partnerLine,
        'sudah_diulas': sudahDiulas,
        'bisa_disetujui': bisaDisetujui,
        'bisa_ditolak': bisaDitolak,
        'bisa_diselesaikan': bisaDiselesaikan,
        'bisa_dibatalkan': bisaDibatalkan,
      };

  Transaksi copyWith({
    String? status,
    String? statusDisplay,
    bool? bisaDisetujui,
    bool? bisaDitolak,
    bool? bisaDiselesaikan,
    bool? bisaDibatalkan,
  }) =>
      Transaksi(
        id: id,
        barangId: barangId,
        barangNama: barangNama,
        barangJenis: barangJenis,
        barangJenisLabel: barangJenisLabel,
        barangHargaDisplay: barangHargaDisplay,
        barangLokasi: barangLokasi,
        barangFotoUrl: barangFotoUrl,
        pembeliId: pembeliId,
        pembeliUsername: pembeliUsername,
        penjualId: penjualId,
        penjualUsername: penjualUsername,
        status: status ?? this.status,
        statusDisplay: statusDisplay ?? this.statusDisplay,
        catatanPembeli: catatanPembeli,
        dibuatPadaDisplay: dibuatPadaDisplay,
        waktuUpdate: waktuUpdate,
        isPenjual: isPenjual,
        partnerRole: partnerRole,
        partnerName: partnerName,
        partnerWa: partnerWa,
        partnerLine: partnerLine,
        sudahDiulas: sudahDiulas,
        bisaDisetujui: bisaDisetujui ?? this.bisaDisetujui,
        bisaDitolak: bisaDitolak ?? this.bisaDitolak,
        bisaDiselesaikan: bisaDiselesaikan ?? this.bisaDiselesaikan,
        bisaDibatalkan: bisaDibatalkan ?? this.bisaDibatalkan,
      );
}