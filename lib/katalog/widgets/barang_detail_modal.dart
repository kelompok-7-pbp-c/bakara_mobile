import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../models/barang.dart';

/// Modal bottom sheet untuk menampilkan detail lengkap barang dan tombol aksi.
class BarangDetailModal extends StatelessWidget {
  const BarangDetailModal({
    super.key,
    required this.barang,
    required this.isLoggedIn,
    required this.onTandaiMinat,
    required this.onEdit,
    required this.onDelete,
    this.onGoToLogin,
    this.currentUsername,
  });

  final Barang barang;
  final bool isLoggedIn;
  final VoidCallback onTandaiMinat;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onGoToLogin;
  final String? currentUsername;

  static void show(
    BuildContext context, {
    required Barang barang,
    required bool isLoggedIn,
    required VoidCallback onTandaiMinat,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
    VoidCallback? onGoToLogin,
    String? currentUsername,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BarangDetailModal(
        barang: barang,
        isLoggedIn: isLoggedIn,
        onTandaiMinat: onTandaiMinat,
        onEdit: onEdit,
        onDelete: onDelete,
        onGoToLogin: onGoToLogin,
        currentUsername: currentUsername,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = currentUsername != null &&
        currentUsername!.isNotEmpty &&
        currentUsername == barang.penjualUsername;
    final hasManageActions = barang.bisaDiedit || barang.bisaDihapus;
    final canShowBuyerActions = !isOwner &&
        (currentUsername != null && currentUsername!.isNotEmpty
            ? true
            : !hasManageActions);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: AppColors.backgroundWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar di bagian atas bottom sheet
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.withAlpha(80),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Foto barang (tampil jika fotoUrl tidak kosong)
              if (barang.fotoUrl.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 210,
                    width: double.infinity,
                    color: AppColors.softCreamBadge,
                    child: Image.network(
                      barang.fotoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.inventory_2_outlined,
                        size: 56,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Badge jenis transaksi dan status barang
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryNavy.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      barang.jenisDisplay,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softCreamBadge,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      barang.statusDisplay,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Nama dan harga barang
              Text(
                barang.nama,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                barang.hargaDisplay,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: barang.harga == null
                      ? const Color(0xFF16A34A)
                      : AppColors.primaryNavy,
                ),
              ),
              const Divider(height: 24),

              // Informasi spesifikasi barang
              _buildInfoRow('Penjual', '@${barang.penjualUsername}'),
              _buildInfoRow('Kategori', barang.kategoriDisplay),
              _buildInfoRow('Kondisi', barang.kondisiDisplay),
              _buildInfoRow(
                'Lokasi',
                barang.lokasi.isNotEmpty ? barang.lokasi : 'Disepakati langsung',
              ),
              const SizedBox(height: 14),

              const Text(
                'Deskripsi Barang',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryNavy,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Text(
                  barang.deskripsi.isNotEmpty
                      ? barang.deskripsi
                      : 'Tidak ada deskripsi tambahan.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primaryNavy,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Tombol aksi pemilik / moderator
              if (hasManageActions) ...[
                Row(
                  children: [
                    if (barang.bisaDihapus)
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFDC2626)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            onDelete();
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          label: const Text('Hapus'),
                        ),
                      ),
                    if (barang.bisaDihapus && barang.bisaDiedit)
                      const SizedBox(width: 10),
                    if (barang.bisaDiedit)
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            onEdit();
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit Barang'),
                        ),
                      ),
                  ],
                ),
              ],

              // Tombol aksi pembeli / pengunjung
              if (canShowBuyerActions) ...[
                if (hasManageActions) const SizedBox(height: 10),
                if (!isLoggedIn)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentYellow,
                        foregroundColor: AppColors.primaryNavy,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        onGoToLogin?.call();
                      },
                      icon: const Icon(Icons.login_rounded, size: 18),
                      label: const Text(
                        'Masuk untuk Menandai Minat',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  )
                else if (barang.sudahBerminat)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF16A34A).withAlpha(80),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: Color(0xFF16A34A),
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Sudah Ditandai Minat (Cek tab Minat & Kontak)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (barang.status == 'tersedia')
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentYellow,
                        foregroundColor: AppColors.primaryNavy,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        onTandaiMinat();
                      },
                      icon: const Icon(Icons.favorite_border_rounded, size: 18),
                      label: const Text(
                        'Tandai Minat',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondarySlate,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}