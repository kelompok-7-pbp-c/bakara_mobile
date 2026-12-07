import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../models/review.dart';
import 'rating_stars.dart';

/// Kartu ringkasan rata-rata rating dan filter bintang untuk daftar ulasan.
class RatingSummaryCard extends StatelessWidget {
  const RatingSummaryCard({
    super.key,
    required this.reviews,
    required this.selectedRating,
    required this.onSelectRating,
  });

  final List<Review> reviews;
  final int? selectedRating;
  final ValueChanged<int?> onSelectRating;

  double get _averageRating {
    if (reviews.isEmpty) return 0;
    final total = reviews.fold<int>(0, (sum, r) => sum + r.rating);
    return total / reviews.length;
  }

  @override
  Widget build(BuildContext context) {
    final avg = _averageRating;

    return Container(
      color: AppColors.backgroundWhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reviews.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.softCreamBadge,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.accentYellow.withAlpha(90),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      avg.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryNavy,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RatingStars(rating: avg.round(), size: 20),
                          const SizedBox(height: 4),
                          Text(
                            'Dari ${reviews.length} ulasan',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondarySlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                _buildFilterChip(label: 'Semua', value: null),
                for (var star = 5; star >= 1; star--) ...[
                  const SizedBox(width: 8),
                  _buildFilterChip(label: '$star Bintang', value: star),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({required String label, required int? value}) {
    final isSelected = selectedRating == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.accentYellow.withAlpha(200),
      backgroundColor: AppColors.backgroundLight,
      visualDensity: VisualDensity.compact,
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected
            ? AppColors.primaryNavy
            : AppColors.textSecondarySlate,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? AppColors.accentYellow : AppColors.borderLight,
        ),
      ),
      onSelected: (_) => onSelectRating(value),
    );
  }
}
