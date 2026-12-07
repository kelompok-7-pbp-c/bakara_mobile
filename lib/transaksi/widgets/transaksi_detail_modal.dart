import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../models/transaksi.dart';
import '../../review/screens/review_form_page.dart';
import '../../review/screens/review_list_page.dart';

// Modal bottom sheet untuk menampilkan rincian lengkap transaksi.
class TransaksiDetailModal extends StatelessWidget {
  final Transaksi transaksi;
  final Function(String aksi) onAksi;
   final VoidCallback? onRefresh;

  const TransaksiDetailModal({
    super.key,
    required this.transaksi,
    required this.onAksi,
    this.onRefresh,
  });

  static void show(
    BuildContext context, {
    required Transaksi transaksi,
    required Function(String aksi) onAksi,
    VoidCallback? onRefresh,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TransaksiDetailModal(
        transaksi: transaksi,
        onAksi: onAksi,
        onRefresh: onRefresh,
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'menunggu':
        return const Color(0xFFD97706);
      case 'disetujui':
        return const Color(0xFF2563EB);
      case 'selesai':
        return const Color(0xFF16A34A);
      case 'ditolak':
      case 'dibatalkan':
        return const Color(0xFFDC2626);
      default:
        return AppColors.textSecondarySlate;
    }
  }

  Future<void> _openWhatsapp(BuildContext context, String link) async {
    var opened = false;
    try {
      opened = await launchUrl(
        Uri.parse(link),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa membuka WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(transaksi.status);
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Detail Transaksi',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryNavy,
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
                        color: statusColor.withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        transaksi.statusDisplay,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.backgroundWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 55,
                        height: 55,
                        color: AppColors.softCreamBadge,
                        child: transaksi.barangFotoUrl.isNotEmpty
                            ? Image.network(
                                transaksi.barangFotoUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.inventory_2_outlined,
                                ),
                              )
                            : const Icon(Icons.inventory_2_outlined),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transaksi.barangNama,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${transaksi.barangJenisLabel} • ${transaksi.barangHargaDisplay}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryNavy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Lokasi: ${transaksi.barangLokasi}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondarySlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Informasi Pihak Terkait',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryNavy,
                ),
              ),
              const SizedBox(height: 8),
              _buildInfoRow('Peran:', transaksi.partnerRole),
              _buildInfoRow('Nama:', transaksi.partnerName),
              if (transaksi.partnerLine.isNotEmpty)
                _buildInfoRow('LINE ID:', transaksi.partnerLine),
              _buildInfoRow('Waktu Pengajuan:', transaksi.dibuatPadaDisplay),
              if (transaksi.partnerWa.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF15803D),
                      side: const BorderSide(color: Color(0xFF15803D)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => _openWhatsapp(context, transaksi.partnerWa),
                    icon: const Icon(Icons.chat_outlined, size: 16),
                    label: const Text(
                      'Hubungi via WhatsApp',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Catatan Pembeli',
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
                  color: AppColors.softCreamBadge.withAlpha(80),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.accentYellow.withAlpha(80),
                  ),
                ),
                child: Text(
                  transaksi.catatanPembeli.isNotEmpty
                      ? transaksi.catatanPembeli
                      : 'Tidak ada catatan tambahan.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primaryNavy,
                    height: 1.4,
                  ),
                ),
              ),
              if (transaksi.bisaDisetujui ||
                  transaksi.bisaDitolak ||
                  transaksi.bisaDiselesaikan ||
                  transaksi.bisaDibatalkan) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (transaksi.bisaDitolak)
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFDC2626)),
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            onAksi('tolak');
                          },
                          child: const Text('Tolak'),
                        ),
                      ),
                    if (transaksi.bisaDitolak && transaksi.bisaDisetujui)
                      const SizedBox(width: 8),
                    if (transaksi.bisaDisetujui)
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            onAksi('setujui');
                          },
                          child: const Text('Setujui'),
                        ),
                      ),
                    if (transaksi.bisaDiselesaikan)
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            onAksi('selesai');
                          },
                          child: const Text(
                            'Selesaikan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    if (transaksi.bisaDiselesaikan && transaksi.bisaDibatalkan)
                      const SizedBox(width: 8),
                    if (transaksi.bisaDibatalkan)
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFDC2626)),
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            onAksi('batalkan');
                          },
                          child: const Text(
                            'Batalkan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (transaksi.status == 'selesai') ...[
                const SizedBox(height: 16),
                if (transaksi.sudahDiulas)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryNavy,
                        side: const BorderSide(color: AppColors.primaryNavy),
                      ),
                    onPressed: () async {
                      final navigator = Navigator.of(context);
                      navigator.pop();
                      final changed = await navigator.push<bool>(
                        MaterialPageRoute(
                          builder: (_) => ReviewListPage(transaksi: transaksi),
                        ),
                      );
                      if (changed == true) onRefresh?.call();
                    },
                      child: const Text('Lihat Ulasan'),
                    ),
                  )
                else if (!transaksi.isPenjual)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentYellow,
                        foregroundColor: AppColors.primaryNavy,
                      ),
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        navigator.pop();
                        final submitted = await navigator.push<bool>(
                          MaterialPageRoute(
                            builder: (_) => ReviewFormPage(transaksi: transaksi),
                          ),
                        );
                        if (submitted == true) onRefresh?.call();
                      },
                      child: const Text(
                        'Beri Ulasan',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: const Text(
                      'Menunggu Ulasan Pembeli',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondarySlate,
                        fontWeight: FontWeight.w600,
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
            width: 120,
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