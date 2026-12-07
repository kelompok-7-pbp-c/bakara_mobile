import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Widget tampilan 5 bintang rating (read-only).
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.size = 18,
    this.color = AppColors.accentYellow,
  });

  final int rating;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (i) => Icon(
          i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: color,
        ),
      ),
    );
  }
}

/// Widget pemilih rating bintang interaktif (1–5) beserta label dan pesan error.
class RatingInput extends StatelessWidget {
  const RatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
  });

  final int rating;
  final ValueChanged<int> onChanged;
  final bool enabled;
  final String? errorText;

  static const List<String> labelRating = [
    '',
    'Buruk',
    'Kurang',
    'Cukup',
    'Bagus',
    'Sangat Bagus',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(5, (index) {
            final nilai = index + 1;
            return IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              tooltip: '$nilai bintang (${labelRating[nilai]})',
              onPressed: enabled ? () => onChanged(nilai) : null,
              icon: Icon(
                nilai <= rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 36,
                color: AppColors.accentYellow,
              ),
            );
          }),
        ),
        if (rating >= 1 && rating <= 5)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '${labelRating[rating]} ($rating/5)',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondarySlate,
              ),
            ),
          ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              errorText!,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFDC2626),
              ),
            ),
          ),
      ],
    );
  }
}
