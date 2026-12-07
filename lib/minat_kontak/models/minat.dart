class Minat {
  const Minat({
    required this.id,
    required this.barangId,
    required this.barangNama,
    required this.penjualId,
    required this.penjualUsername,
    required this.pembeliId,
    required this.pembeliUsername,
    required this.dibuatPada,
    required this.peran,
    required this.namaKontak,
    required this.whatsapp,
    required this.whatsappLink,
    required this.lineId,
    this.barangStatus = '',
    this.transaksiStatus = '',
    this.bisaDiproses = false,
    this.bisaDibatalkan = false,
  });

  final String id;
  final String barangId;
  final String barangNama;
  final String penjualId;
  final String penjualUsername;
  final String pembeliId;
  final String pembeliUsername;
  final DateTime? dibuatPada;
  final String peran;
  final String namaKontak;
  final String whatsapp;
  final String whatsappLink;
  final String lineId;

  /// Status barang: tersedia, dalam_proses, atau selesai.
  final String barangStatus;

  /// Status transaksi terbaru antara pembeli dan barang ini (boleh kosong).
  final String transaksiStatus;

  /// Server mengizinkan penjual memilih peminat ini (aturan sama dengan web).
  final bool bisaDiproses;

  /// Server mengizinkan pembeli membatalkan minat ini.
  final bool bisaDibatalkan;

  bool get isPembeli => peran == 'pembeli';

  factory Minat.fromJson(Map<String, dynamic> json) => Minat(
        id: json['id']?.toString() ?? '',
        barangId: json['barang']?.toString() ?? '',
        barangNama: json['barang_nama']?.toString() ?? 'Barang',
        penjualId: json['penjual_id']?.toString() ?? '',
        penjualUsername: json['penjual_username']?.toString() ?? '',
        pembeliId: json['pembeli']?.toString() ?? '',
        pembeliUsername: json['pembeli_username']?.toString() ?? '',
        dibuatPada: DateTime.tryParse(json['dibuat_pada']?.toString() ?? ''),
        peran: json['peran']?.toString() ?? '',
        namaKontak: json['nama_kontak']?.toString() ?? '',
        whatsapp: json['whatsapp']?.toString() ?? '',
        whatsappLink: json['whatsapp_link']?.toString() ?? '',
        lineId: json['line_id']?.toString() ?? '',
        barangStatus: json['barang_status']?.toString() ?? '',
        transaksiStatus: json['transaksi_status']?.toString() ?? '',
        bisaDiproses: json['bisa_diproses'] == true,
        bisaDibatalkan: json['bisa_dibatalkan'] == true,
      );
}
