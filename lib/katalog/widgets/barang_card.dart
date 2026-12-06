import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../models/barang.dart';

/// Widget kartu reusable untuk menampilkan ringkasan satu barang di Katalog.
class BarangCard extends StatelessWidget {
  const BarangCard({
    super.key,
    required this.barang,
    required this.onTap,
  });

  final Barang barang;
  final VoidCallback onTap;

  Color _getJenisColor(String jenis) {
    switch (jenis) {
      case 'jual':
        return AppColors.primaryNavy;
      case 'pinjam':
        return const Color(0xFF2563EB);
      case 'donasi':
        return const Color(0xFF16A34A);
      default:
        return AppColors.textSecondarySlate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final jenisColor = _getJenisColor(barang.jenis);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      elevation: 1.5,
      color: AppColors.backgroundWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withAlpha(40)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail foto barang
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 88,
                  height: 88,
                  color: AppColors.softCreamBadge,
                  child: barang.fotoUrl.isNotEmpty
                      ? Image.network(
                          barang.fotoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.inventory_2_outlined,
                            size: 32,
                            color: AppColors.primaryNavy,
                          ),
                        )
                      : const Icon(
                          Icons.inventory_2_outlined,
                          size: 32,
                          color: AppColors.primaryNavy,
                        ),
                ),
              ),
              const SizedBox(width: 14),

              // Detail ringkas barang
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: jenisColor.withAlpha(24),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            barang.jenisDisplay,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: jenisColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            barang.kategoriDisplay,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondarySlate,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      barang.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryNavy,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      barang.hargaDisplay,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: barang.harga == null
                            ? const Color(0xFF16A34A)
                            : AppColors.primaryNavy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          size: 13,
                          color: AppColors.textSecondarySlate,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            barang.penjualUsername,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondarySlate,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (barang.lokasi.isNotEmpty) ...[
                          const Text(
                            ' • ',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondarySlate,
                            ),
                          ),
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: AppColors.textSecondarySlate,
                          ),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              barang.lokasi,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondarySlate,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (barang.status != 'tersedia') ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD97706).withAlpha(25),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          barang.statusDisplay,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFD97706),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}