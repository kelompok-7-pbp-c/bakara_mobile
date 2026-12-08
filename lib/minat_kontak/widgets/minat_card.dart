import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../models/minat.dart';

/// Kategori status minat untuk chip filter. Aturannya sama dengan
/// `minat/tampilan.py` di web agar filter di kedua platform cocok.
enum MinatKategori { tersedia, menunggu, proses }

MinatKategori kategoriMinat(Minat item) {
  if (item.transaksiStatus == 'menunggu') return MinatKategori.menunggu;
  if (item.transaksiStatus == 'disetujui' ||
      item.barangStatus == 'dalam_proses') {
    return MinatKategori.proses;
  }
  // "Ada Pengajuan Lain": pengajuan peminat lain sedang menunggu konfirmasi.
  if (!item.isPembeli && !item.bisaDiproses) return MinatKategori.menunggu;
  return MinatKategori.tersedia;
}

/// Kartu minat dengan gaya yang sama seperti kartu di halaman Transaksi.
class MinatCard extends StatelessWidget {
  const MinatCard({
    super.key,
    required this.minat,
    required this.busy,
    required this.onWhatsapp,
    this.onProses,
    this.onBatalkan,
    this.onGoToTransaksi,
  });

  final Minat minat;
  final bool busy;
  final VoidCallback onWhatsapp;
  final VoidCallback? onProses;
  final VoidCallback? onBatalkan;
  final VoidCallback? onGoToTransaksi;

  static const _amber = Color(0xFFD97706);
  static const _blue = Color(0xFF2563EB);
  static const _green = Color(0xFF16A34A);
  static const _red = Color(0xFFDC2626);
  static const _waGreen = Color(0xFF15803D);

  bool get _isBuyer => minat.isPembeli;

  (String, Color) get _status {
    switch (minat.transaksiStatus) {
      case 'menunggu':
        return ('Menunggu Konfirmasi', _amber);
      case 'disetujui':
        return (_isBuyer ? 'Dalam Proses' : 'Peminat Terpilih', _blue);
    }
    if (minat.barangStatus == 'dalam_proses') {
      return ('Peminat Lain Diproses', AppColors.textSecondarySlate);
    }
    if (!_isBuyer && !minat.bisaDiproses) return ('Ada Pengajuan Lain', _amber);
    return (_isBuyer ? 'Menunggu Penjual' : 'Menunggu Dipilih', _green);
  }

  /// Keterangan singkat di bawah info barang, mengikuti teks halaman web.
  String? get _keterangan {
    switch (minat.transaksiStatus) {
      case 'menunggu':
        return _isBuyer
            ? 'Pengajuanmu menunggu konfirmasi penjual.'
            : 'Pengajuan peminat ini menunggu konfirmasimu.';
      case 'disetujui':
        return _isBuyer
            ? 'Untuk membatalkan, gunakan halaman Transaksi.'
            : 'Lanjutkan serah terima di halaman Transaksi.';
    }
    if (minat.barangStatus == 'dalam_proses') {
      return 'Barang sedang diproses dengan peminat lain.';
    }
    if (!_isBuyer && !minat.bisaDiproses) {
      return 'Setujui atau tolak pengajuan yang menunggu sebelum memilih peminat.';
    }
    return null;
  }

  bool get _perluKeTransaksi =>
      minat.transaksiAktif ||
      (!_isBuyer && !minat.bisaDiproses && minat.barangStatus == 'tersedia');

  /// Daftar aksi yang tersedia; dipakai untuk menyembunyikan baris tombol kosong.
  List<String> get _actions => [
    if (minat.whatsapp.isNotEmpty || minat.whatsappLink.isNotEmpty) 'wa',
    if (_perluKeTransaksi && onGoToTransaksi != null) 'transaksi',
    if (_isBuyer && minat.bisaDibatalkan && onBatalkan != null) 'batal',
    if (!_isBuyer && minat.bisaDiproses && onProses != null) 'proses',
  ];

  String get _tanggal {
    final date = minat.dibuatPada?.toLocal();
    if (date == null) return 'Minat tercatat';
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    String dua(int v) => v.toString().padLeft(2, '0');
    return '${dua(date.day)} ${bulan[date.month - 1]} ${date.year}, ${dua(date.hour)}:${dua(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = _status;
    final keterangan = _keterangan;
    final kontak = minat.namaKontak.isEmpty
        ? (_isBuyer ? minat.penjualUsername : minat.pembeliUsername)
        : minat.namaKontak;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withAlpha(40)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _tanggal,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondarySlate,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20, thickness: 0.8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 70,
                    height: 70,
                    color: AppColors.softCreamBadge,
                    child: minat.barangFotoUrl.isNotEmpty
                        ? Image.network(
                            minat.barangFotoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.inventory_2_outlined,
                              color: AppColors.primaryNavy,
                            ),
                          )
                        : const Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.primaryNavy,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        minat.barangNama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryNavy,
                        ),
                      ),
                      if (minat.barangJenisLabel.isNotEmpty ||
                          minat.barangHargaDisplay.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (minat.barangJenisLabel.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryNavy.withAlpha(20),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  minat.barangJenisLabel,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryNavy,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                minat.barangHargaDisplay,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryNavy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        _isBuyer ? 'Pemilik: $kontak' : 'Peminat: $kontak',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondarySlate,
                        ),
                      ),
                      if (minat.lineId.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'LINE: ${minat.lineId}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondarySlate,
                          ),
                        ),
                      ],
                      if (minat.whatsapp.isEmpty && minat.lineId.isEmpty) ...[
                        const SizedBox(height: 2),
                        const Text(
                          'Kontak belum dicantumkan',
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textSecondarySlate,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (keterangan != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: AppColors.textSecondarySlate,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        keterangan,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondarySlate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_actions.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (minat.whatsapp.isNotEmpty ||
                        minat.whatsappLink.isNotEmpty)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _waGreen,
                          side: const BorderSide(color: _waGreen),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: onWhatsapp,
                        icon: const Icon(Icons.chat_outlined, size: 14),
                        label: const Text(
                          'WhatsApp',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    if (_perluKeTransaksi && onGoToTransaksi != null)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryNavy,
                          side: const BorderSide(color: AppColors.primaryNavy),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: onGoToTransaksi,
                        child: const Text(
                          'Lihat Transaksi',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    if (_isBuyer && minat.bisaDibatalkan && onBatalkan != null)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _red,
                          side: const BorderSide(color: _red),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: busy ? null : onBatalkan,
                        child: const Text(
                          'Batalkan Minat',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    if (!_isBuyer && minat.bisaDiproses && onProses != null)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryNavy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: busy ? null : onProses,
                        child: const Text(
                          'Pilih & Proses',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
