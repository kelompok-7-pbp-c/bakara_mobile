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
    this.barangFotoUrl = '',
    this.barangJenisLabel = '',
    this.barangHargaDisplay = '',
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

  /// Info tampilan barang (sama dengan kartu Transaksi). Boleh kosong jika
  /// backend belum mengirimnya; kartu akan memakai ikon pengganti.
  final String barangFotoUrl;
  final String barangJenisLabel;
  final String barangHargaDisplay;

  bool get isPembeli => peran == 'pembeli';

  /// Transaksi MENUNGGU/DISETUJUI antara pembeli ini dan barangnya masih berjalan.
  bool get transaksiAktif =>
      transaksiStatus == 'menunggu' || transaksiStatus == 'disetujui';

  /// Barang sudah terjual; minat seperti ini tidak perlu ditampilkan lagi.
  bool get barangSelesai => barangStatus == 'selesai';

  factory Minat.fromJson(Map<String, dynamic> json) {
    final barangStatus = json['barang_status']?.toString() ?? '';
    final transaksiStatus = json['transaksi_status']?.toString() ?? '';
    final aktif = transaksiStatus == 'menunggu' || transaksiStatus == 'disetujui';
    // Backend lama belum mengirim bisa_diproses / bisa_dibatalkan. Kalau begitu,
    // turunkan dari status yang ada supaya tombol tidak hilang semua; server
    // tetap menolak aksi yang tidak sah.
    final bisaDiproses = json.containsKey('bisa_diproses')
        ? json['bisa_diproses'] == true
        : !aktif && (barangStatus.isEmpty || barangStatus == 'tersedia');
    final bisaDibatalkan = json.containsKey('bisa_dibatalkan')
        ? json['bisa_dibatalkan'] == true
        : !aktif && barangStatus != 'selesai';
    return Minat(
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
        barangStatus: barangStatus,
        transaksiStatus: transaksiStatus,
        bisaDiproses: bisaDiproses,
        bisaDibatalkan: bisaDibatalkan,
        barangFotoUrl: json['barang_foto_url']?.toString() ?? '',
        barangJenisLabel: json['barang_jenis_label']?.toString() ?? '',
        barangHargaDisplay: json['barang_harga_display']?.toString() ?? '',
      );
  }
}
