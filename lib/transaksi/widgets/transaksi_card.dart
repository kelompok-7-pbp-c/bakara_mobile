import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../models/transaksi.dart';

// Widget kartu transaksi reusable untuk menampilkan ringkasan transaksi.
class TransaksiCard extends StatelessWidget {
  final Transaksi transaksi;
  final VoidCallback onTap;
  final Function(String aksi) onAksi;

  const TransaksiCard({
    super.key,
    required this.transaksi,
    required this.onTap,
    required this.onAksi,
  });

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

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(transaksi.status);
    final statusBgColor = statusColor.withAlpha(30);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withAlpha(40)),
      ),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    transaksi.dibuatPadaDisplay,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondarySlate,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        transaksi.statusDisplay,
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
                      child: transaksi.barangFotoUrl.isNotEmpty
                          ? Image.network(
                              transaksi.barangFotoUrl,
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
                          transaksi.barangNama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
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
                                transaksi.barangJenisLabel,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryNavy,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                transaksi.barangHargaDisplay,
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
                        const SizedBox(height: 6),
                        Text(
                          '${transaksi.partnerRole}: ${transaksi.partnerName}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondarySlate,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (transaksi.bisaDisetujui ||
                  transaksi.bisaDitolak ||
                  transaksi.bisaDiselesaikan ||
                  transaksi.bisaDibatalkan) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (transaksi.bisaDitolak)
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFDC2626)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => onAksi('tolak'),
                          child: const Text('Tolak', style: TextStyle(fontSize: 12)),
                        ),
                      if (transaksi.bisaDisetujui)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => onAksi('setujui'),
                          child: const Text('Setujui', style: TextStyle(fontSize: 12)),
                        ),
                      if (transaksi.bisaDiselesaikan)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => onAksi('selesai'),
                          child: const Text('Selesaikan', style: TextStyle(fontSize: 12)),
                        ),
                      if (transaksi.bisaDibatalkan)
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFDC2626)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => onAksi('batalkan'),
                          child: const Text('Batalkan', style: TextStyle(fontSize: 12)),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}