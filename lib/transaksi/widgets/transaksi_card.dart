import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../models/transaksi.dart';
import '../../review/screens/review_form_page.dart';
import '../../review/screens/review_list_page.dart';

// Widget kartu transaksi reusable untuk menampilkan ringkasan transaksi.
class TransaksiCard extends StatelessWidget {
  final Transaksi transaksi;
  final VoidCallback onTap;
  final Function(String aksi) onAksi;
  final VoidCallback? onRefresh;
  final EdgeInsetsGeometry? margin;
  final bool isBusy;

  const TransaksiCard({
    super.key,
    required this.transaksi,
    required this.onTap,
    required this.onAksi,
    this.onRefresh,
    this.margin,
    this.isBusy = false,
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
    final statusBgColor = statusColor.withAlpha(30);
    final cardMargin =
        margin ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8);

    final cardWidget = Card(
      margin: cardMargin,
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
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
              if (transaksi.partnerWa.isNotEmpty ||
                  transaksi.status == 'selesai' ||
                  transaksi.bisaDisetujui ||
                  transaksi.bisaDitolak ||
                  transaksi.bisaDiselesaikan ||
                  transaksi.bisaDibatalkan) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (transaksi.partnerWa.isNotEmpty)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF15803D),
                            side: const BorderSide(color: Color(0xFF15803D)),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () =>
                              _openWhatsapp(context, transaksi.partnerWa),
                          icon: const Icon(Icons.chat_outlined, size: 14),
                          label: const Text(
                            'WhatsApp',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      if (transaksi.bisaDitolak)
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFDC2626)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: isBusy ? null : () => onAksi('tolak'),
                          child: const Text(
                            'Tolak',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      if (transaksi.bisaDisetujui)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: isBusy ? null : () => onAksi('setujui'),
                          child: const Text(
                            'Setujui',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      if (transaksi.bisaDiselesaikan)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: isBusy ? null : () => onAksi('selesai'),
                          child: const Text(
                            'Selesaikan',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      if (transaksi.bisaDibatalkan)
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFDC2626)),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: isBusy ? null : () => onAksi('batalkan'),
                          child: const Text(
                            'Batalkan',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      if (transaksi.status == 'selesai') ...[
                        if (transaksi.sudahDiulas)
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryNavy,
                              side: const BorderSide(
                                color: AppColors.primaryNavy,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () async {
                              final changed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ReviewListPage(transaksi: transaksi),
                              ),
                            );
                              if (changed == true) onRefresh?.call();
                            },
                            child: const Text(
                              'Lihat Ulasan',
                              style: TextStyle(fontSize: 12),
                            ),
                          )
                        else if (!transaksi.isPenjual)
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accentYellow,
                              foregroundColor: AppColors.primaryNavy,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () async {
                              final submitted = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ReviewFormPage(transaksi: transaksi),
                                ),
                              );
                              if (submitted == true) onRefresh?.call();
                            },
                            child: const Text(
                              'Beri Ulasan',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundLight,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.borderLight),
                            ),
                            child: const Text(
                              'Menunggu Ulasan',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondarySlate,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (!transaksi.bisaDibatalkan || isBusy) {
      return cardWidget;
    }

    return Dismissible(
      key: ValueKey('trx_dismiss_${transaksi.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: cardMargin,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFDC2626),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cancel_outlined, color: Colors.white, size: 20),
            SizedBox(width: 6),
            Text(
              'Batalkan',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        onAksi('batalkan');
        return false;
      },
      child: cardWidget,
    );
  }
}
