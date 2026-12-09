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

  int _countForStar(int star) =>
      reviews.where((r) => r.rating == star).length;

  Widget _buildDistributionBars() {
    final total = reviews.length;
    return Column(
      children: [
        for (var star = 5; star >= 1; star--) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    '$star★',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : _countForStar(star) / total,
                      minHeight: 7,
                      backgroundColor: AppColors.backgroundWhite,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.accentYellow,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 24,
                  child: Text(
                    '${_countForStar(star)}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondarySlate,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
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
                child: Column(
                  children: [
                    Row(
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
                    const SizedBox(height: 10),
                    _buildDistributionBars(),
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