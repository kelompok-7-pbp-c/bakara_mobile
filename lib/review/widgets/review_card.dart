import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../models/review.dart';
import 'rating_stars.dart';

/// Kartu reusable untuk menampilkan satu ulasan beserta aksi Edit & Hapus.
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.review,
    this.onEdit,
    this.onDelete,
    this.isBusy = false,
  });

  final Review review;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final initial = review.reviewerUsername.isNotEmpty
        ? review.reviewerUsername[0].toUpperCase()
        : '?';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.softCreamBadge,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryNavy,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.reviewerUsername.isNotEmpty
                          ? '@${review.reviewerUsername}'
                          : 'Pengguna Bakara',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (review.revieweeUsername.isNotEmpty)
                          Text(
                            'Untuk @${review.revieweeUsername}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondarySlate,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        if (review.dibuatPadaDisplay.isNotEmpty)
                          Text(
                            '• ${review.dibuatPadaDisplay}${review.isEdited ? ' (diedit)' : ''}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondarySlate,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.softCreamBadge,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: AppColors.accentYellow,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${review.rating}/5',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RatingStars(rating: review.rating, size: 18),
          const SizedBox(height: 8),
          Text(
            review.komentar.isNotEmpty
                ? review.komentar
                : 'Tidak ada komentar tertulis.',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              fontStyle:
                  review.komentar.isNotEmpty ? FontStyle.normal : FontStyle.italic,
              color: review.komentar.isNotEmpty
                  ? AppColors.primaryNavy
                  : AppColors.textSecondarySlate,
            ),
          ),
          if ((review.canEdit && onEdit != null) ||
              (review.canDelete && onDelete != null)) ...[
            const Divider(height: 20, color: AppColors.borderLight),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (review.canEdit && onEdit != null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryNavy,
                      side: const BorderSide(color: AppColors.borderLight),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: isBusy ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: const Text('Edit', style: TextStyle(fontSize: 12)),
                  ),
                if (review.canEdit &&
                    onEdit != null &&
                    review.canDelete &&
                    onDelete != null)
                  const SizedBox(width: 8),
                if (review.canDelete && onDelete != null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFDC2626)),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: isBusy ? null : onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 15),
                    label: const Text('Hapus', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
