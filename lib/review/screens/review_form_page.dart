import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../../transaksi/models/transaksi.dart';
import '../models/review.dart';
import '../services/review_service.dart';
import '../widgets/rating_stars.dart';

/// Halaman form untuk membuat ulasan baru pada transaksi selesai,
/// atau mengubah ulasan yang sudah ada (`existingReview`).
/// Mengembalikan `true` lewat `Navigator.pop` jika berhasil disimpan.
class ReviewFormPage extends StatefulWidget {
  const ReviewFormPage({
    super.key,
    this.transaksi,
    this.existingReview,
  }) : assert(
         transaksi != null || existingReview != null,
         'Harus menyediakan transaksi atau existingReview.',
       );

  final Transaksi? transaksi;
  final Review? existingReview;

  @override
  State<ReviewFormPage> createState() => _ReviewFormPageState();
}

class _ReviewFormPageState extends State<ReviewFormPage> {
  final _komentarController = TextEditingController();
  late int _rating;
  bool _isSubmitting = false;
  String? _ratingError;

  bool get _isEditMode => widget.existingReview != null;

  @override
  void initState() {
    super.initState();
    _rating = widget.existingReview?.rating ?? 0;
    _komentarController.text = widget.existingReview?.komentar ?? '';
  }

  @override
  void dispose() {
    _komentarController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (_rating < 1 || _rating > 5) {
      setState(() => _ratingError = 'Pilih rating 1 sampai 5 bintang.');
      return;
    }

    final komentar = _komentarController.text.trim();
    if (komentar.length > ReviewService.maxKomentarLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ulasan maksimal ${ReviewService.maxKomentarLength} karakter.',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() {
      _ratingError = null;
      _isSubmitting = true;
    });

    final request = context.read<BakaraRequest>();
    final Map<String, dynamic> result;

    if (_isEditMode) {
      result = await ReviewService.ubahReview(
        request,
        reviewId: widget.existingReview!.id,
        rating: _rating,
        komentar: komentar,
      );
    } else {
      result = await ReviewService.kirimReview(
        request,
        transaksiId: widget.transaksi!.id,
        rating: _rating,
        komentar: komentar,
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final success = result['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message']?.toString() ?? 'Selesai.'),
        backgroundColor:
            success ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
      ),
    );

    if (success) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.primaryNavy),
        title: Text(
          _isEditMode ? 'Edit Ulasan' : 'Beri Ulasan',
          style: const TextStyle(
            color: AppColors.primaryNavy,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
    
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderCard(),
            const SizedBox(height: 16),

            // Panel form putih mengikuti .review-panel di versi Web
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.backgroundWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEditMode ? 'Edit Ulasan' : 'Tulis Ulasan',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Rating',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: RatingInput(
                      rating: _rating,
                      enabled: !_isSubmitting,
                      errorText: _ratingError,
                      onChanged: (nilai) => setState(() {
                        _rating = nilai;
                        _ratingError = null;
                      }),
                    ),
                  ),
                  if (_rating >= 1 && _rating <= 5) ...[
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        const {
                          1: 'Sangat Kurang',
                          2: 'Kurang',
                          3: 'Cukup',
                          4: 'Baik',
                          5: 'Sangat Puas',
                        }[_rating] ?? '',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryNavy,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Text(
                    'Ulasan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _komentarController,
                    maxLines: 4,
                    maxLength: ReviewService.maxKomentarLength,
                    enabled: !_isSubmitting,
                    decoration: InputDecoration(
                      hintText: 'Ceritakan pengalamanmu bertransaksi...',
                      helperText: 'Opsional, maksimal 500 karakter.',
                      filled: true,
                      fillColor: AppColors.backgroundLight,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.primaryNavy,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryNavy,
                            side: const BorderSide(color: AppColors.borderLight),
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _isSubmitting
                              ? null
                              : () => Navigator.pop(context, false),
                          child: const Text(
                            'Batal',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: _isSubmitting ? null : _submit,
                            child: _isSubmitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryNavy,
                                    ),
                                  )
                                : Text(
                                    _isEditMode ? 'Simpan Perubahan' : 'Kirim Ulasan',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildHeaderCard() {
    final t = widget.transaksi;
    final existing = widget.existingReview;

    if (t != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.backgroundWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 55,
                height: 55,
                color: AppColors.softCreamBadge,
                child: t.barangFotoUrl.isNotEmpty
                    ? Image.network(
                        t.barangFotoUrl,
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
                    t.barangNama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ulasan untuk ${t.partnerName}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondarySlate,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final targetUsername = existing?.revieweeUsername ?? '';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.backgroundWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.softCreamBadge,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.rate_review_outlined,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Perbarui Ulasanmu',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  targetUsername.isNotEmpty
                      ? 'Ulasan untuk @$targetUsername'
                      : 'Ubah rating atau komentar ulasan ini',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondarySlate,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}