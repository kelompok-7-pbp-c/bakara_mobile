import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../../transaksi/models/transaksi.dart';
import '../../widgets/bakara_app_bar.dart';
import '../models/review.dart';
import '../services/review_service.dart';
import '../widgets/rating_summary_card.dart';
import '../widgets/review_card.dart';
import 'review_form_page.dart';

/// Halaman daftar ulasan (`GET /api/v1/reviews/`).
/// Dapat menampilkan ulasan untuk satu transaksi (`transaksi`), ulasan yang
/// diterima pengguna tertentu (`revieweeId`), atau seluruh ulasan.
/// Mengembalikan `bool` (`true` jika ada perubahan create/edit/delete).
class ReviewListPage extends StatefulWidget {
  const ReviewListPage({
    super.key,
    this.transaksi,
    this.revieweeId,
    this.revieweeUsername,
    this.reviewerId,
    this.title,
  });

  final Transaksi? transaksi;
  final String? revieweeId;
  final String? revieweeUsername;
  final String? reviewerId;
  final String? title;

  @override
  State<ReviewListPage> createState() => _ReviewListPageState();
}

class _ReviewListPageState extends State<ReviewListPage> {
  late final BakaraRequest _request;
  late Future<List<Review>> _reviewsFuture;
  List<Review> _summaryReviews = const [];
  int? _selectedRating;
  int _requestSeq = 0;
  bool _isMutating = false;
  bool _isDialogOrRouteOpen = false;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();
    _request = context.read<BakaraRequest>();
    _request.session.addListener(_onSessionChanged);
    _reviewsFuture = _loadReviews();
  }

  void _onSessionChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _request.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  Future<List<Review>> _loadReviews({bool refreshSummary = false}) async {
    final requestedRating = _selectedRating;
    final seq = ++_requestSeq;

    final reviews = await ReviewService.fetchReviews(
      _request,
      transaksiId: widget.transaksi?.id,
      rating: requestedRating,
      revieweeId: widget.revieweeId,
      reviewerId: widget.reviewerId,
    );

    if (seq != _requestSeq) return reviews;

    if (requestedRating == null) {
      if (mounted) {
        setState(() => _summaryReviews = reviews);
      } else {
        _summaryReviews = reviews;
      }
    } else if (refreshSummary) {
      final all = await ReviewService.fetchReviews(
        _request,
        transaksiId: widget.transaksi?.id,
        revieweeId: widget.revieweeId,
        reviewerId: widget.reviewerId,
      );
      if (seq == _requestSeq) {
        if (mounted) {
          setState(() => _summaryReviews = all);
        } else {
          _summaryReviews = all;
        }
      }
    }

    return reviews;
  }

  Future<void> _refresh({bool refreshSummary = false}) async {
    final future = _loadReviews(refreshSummary: refreshSummary);
    setState(() => _reviewsFuture = future);
    try {
      await future;
    } catch (_) {
      // Error tetap ditampilkan oleh FutureBuilder lewat _reviewsFuture.
    }
  }

  void _onSelectRating(int? rating) {
    if (_selectedRating == rating) return;
    setState(() {
      _selectedRating = rating;
      _reviewsFuture = _loadReviews();
    });
  }

  Future<void> _openCreateForm() async {
    if (_isDialogOrRouteOpen || _isMutating) return;
    final transaksi = widget.transaksi;
    if (transaksi == null) return;

    _isDialogOrRouteOpen = true;
    try {
      final created = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => ReviewFormPage(transaksi: transaksi)),
      );
      if (created == true && mounted) {
        _hasChanged = true;
        await _refresh(refreshSummary: true);
      }
    } finally {
      _isDialogOrRouteOpen = false;
    }
  }

  Future<void> _openEditForm(Review review) async {
    if (_isDialogOrRouteOpen || _isMutating) return;

    _isDialogOrRouteOpen = true;
    try {
      final updated = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => ReviewFormPage(
            transaksi: widget.transaksi,
            existingReview: review,
          ),
        ),
      );
      if (updated == true && mounted) {
        _hasChanged = true;
        await _refresh(refreshSummary: true);
      }
    } finally {
      _isDialogOrRouteOpen = false;
    }
  }

  Future<void> _confirmDelete(Review review) async {
    if (_isDialogOrRouteOpen || _isMutating) return;

    _isDialogOrRouteOpen = true;
    final bool? confirmed;
    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(
            'Hapus Ulasan?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          content: const Text('Ulasan yang dihapus tidak dapat dikembalikan.'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textSecondarySlate),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );
    } finally {
      _isDialogOrRouteOpen = false;
    }

    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    final result = await ReviewService.hapusReview(
      _request,
      reviewId: review.id,
    );

    if (!mounted) return;
    setState(() => _isMutating = false);

    final success = result['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message']?.toString() ?? 'Selesai.'),
        backgroundColor: success
            ? const Color(0xFF16A34A)
            : const Color(0xFFDC2626),
      ),
    );

    if (success) {
      _hasChanged = true;
      await _refresh(refreshSummary: true);
    }
  }

  String get _pageTitle {
    if (widget.title != null && widget.title!.isNotEmpty) {
      return widget.title!;
    }
    if (widget.revieweeUsername != null &&
        widget.revieweeUsername!.isNotEmpty) {
      return 'Ulasan @${widget.revieweeUsername}';
    }
    return 'Ulasan';
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);

    return PopScope(
      canPop: !canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (Navigator.canPop(context)) {
          Navigator.pop(context, _hasChanged);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: BakaraAppBar(
          showBackButton: canPop,
          onBack: () => Navigator.pop(context, _hasChanged),
          onReviewSubmitted: () => _refresh(refreshSummary: true),
        ),
        body: Column(
          children: [
            Container(
              color: AppColors.backgroundWhite,
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
              child: Row(
                children: [
                  const SizedBox(width: 48),
                  Expanded(
                    child: Text(
                      _pageTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.primaryNavy,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.primaryNavy,
                    ),
                    tooltip: 'Segarkan',
                    onPressed: _isMutating
                        ? null
                        : () => _refresh(refreshSummary: true),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.borderLight),
            if (widget.transaksi != null) ...[
              _buildTransaksiHeader(widget.transaksi!),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Ulasan Transaksi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondarySlate,
                    ),
                  ),
                ),
              ),
            ] else ...[
              RatingSummaryCard(
                reviews: _summaryReviews,
                selectedRating: _selectedRating,
                onSelectRating: _onSelectRating,
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.borderLight,
              ),
            ],
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryNavy,
                onRefresh: () => _refresh(refreshSummary: true),
                child: FutureBuilder<List<Review>>(
                  future: _reviewsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryNavy,
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return _buildErrorState('${snapshot.error}');
                    }
                    final reviews = snapshot.data ?? const [];
                    if (reviews.isEmpty) {
                      return _buildEmptyState();
                    }
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: reviews.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final review = reviews[index];
                        return ReviewCard(
                          review: review,
                          isBusy: _isMutating,
                          onEdit: review.canEdit
                              ? () => _openEditForm(review)
                              : null,
                          onDelete: review.canDelete
                              ? () => _confirmDelete(review)
                              : null,
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransaksiHeader(Transaksi t) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 48,
              height: 48,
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
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${t.partnerRole}: ${t.partnerName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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

  Widget _buildErrorState(String message) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 46,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondarySlate,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _refresh(refreshSummary: true),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final t = widget.transaksi;
    final canWriteReview =
        t != null && t.status == 'selesai' && !t.isPenjual && _request.loggedIn;

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.softCreamBadge,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.rate_review_outlined,
                size: 36,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _selectedRating != null
                  ? 'Belum Ada Ulasan $_selectedRating Bintang'
                  : 'Belum Ada Ulasan',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _selectedRating != null
                  ? 'Coba pilih filter bintang lain untuk melihat ulasan.'
                  : 'Ulasan akan muncul di sini setelah transaksi selesai dinilai.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondarySlate,
                height: 1.4,
              ),
            ),
            if (canWriteReview) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _openCreateForm,
                icon: const Icon(Icons.star_outline_rounded, size: 18),
                label: const Text(
                  'Beri Ulasan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
