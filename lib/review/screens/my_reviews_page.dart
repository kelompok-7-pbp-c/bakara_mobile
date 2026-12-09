import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../../transaksi/models/transaksi.dart';
import '../../transaksi/services/transaksi_service.dart';
import '../../widgets/bakara_app_bar.dart';
import '../models/review.dart';
import '../services/review_service.dart';
import '../widgets/rating_summary_card.dart';
import '../widgets/review_card.dart';
import 'review_form_page.dart';

/// Halaman pusat Rating & Ulasan (setara `/review/` di Web):
/// 3 tab: Diterima, Diberikan, dan Menunggu.
class MyReviewsPage extends StatefulWidget {
  const MyReviewsPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<MyReviewsPage> createState() => _MyReviewsPageState();
}

class _MyReviewsPageState extends State<MyReviewsPage>
    with SingleTickerProviderStateMixin {
  late final BakaraRequest _request;
  late final TabController _tabController;

  bool _isLoading = true;
  bool _isMutating = false;
  String? _error;

  List<Review> _diterimaAll = const [];
  List<Review> _diberikan = const [];
  List<Transaksi> _menunggu = const [];
  int? _selectedRating;

  @override
  void initState() {
    super.initState();
    _request = context.read<BakaraRequest>();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<String> _resolveUserId() async {
    final cachedId = _request.cachedProfile?['id']?.toString() ?? '';
    if (cachedId.isNotEmpty) return cachedId;
    final profile = await _request.fetchProfile();
    return profile?['id']?.toString() ?? '';
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final userId = await _resolveUserId();
      if (userId.isEmpty) {
        throw const ReviewException(
          'Silakan masuk untuk melihat rating dan ulasan Anda.',
          unauthorized: true,
        );
      }

      final results = await Future.wait([
        ReviewService.fetchReviews(_request, revieweeId: userId),
        ReviewService.fetchReviews(_request, reviewerId: userId),
        TransaksiService.fetchTransaksi(
          _request,
          status: 'selesai',
          peran: 'pembeli',
        ),
      ]);

      if (!mounted) return;
      final diterima = results[0] as List<Review>;
      final diberikan = results[1] as List<Review>;
      final transaksiSelesai = results[2] as List<Transaksi>;
      final menunggu = transaksiSelesai
          .where((t) => !t.isPenjual && !t.sudahDiulas)
          .toList();

      setState(() {
        _diterimaAll = diterima;
        _diberikan = diberikan;
        _menunggu = menunggu;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<Review> get _filteredDiterima {
    if (_selectedRating == null) return _diterimaAll;
    return _diterimaAll.where((r) => r.rating == _selectedRating).toList();
  }

  Future<void> _openCreateForm(Transaksi t) async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ReviewFormPage(transaksi: t)),
    );
    if (submitted == true && mounted) {
      await _loadAll();
    }
  }

  Future<void> _openEditForm(Review review) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ReviewFormPage(existingReview: review)),
    );
    if (updated == true && mounted) {
      await _loadAll();
    }
  }

  Future<void> _confirmDelete(Review review) async {
    if (_isMutating) return;
    final confirmed = await showDialog<bool>(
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    final result = await ReviewService.hapusReview(
      _request,
      reviewId: review.id,
    );
    if (!mounted) return;
    setState(() => _isMutating = false);

    final ok = result['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message']?.toString() ?? 'Selesai.'),
        backgroundColor: ok ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
      ),
    );
    if (ok) await _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: BakaraAppBar(
        showBackButton: true,
        onReviewSubmitted: _loadAll,
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.backgroundWhite,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
                  child: Row(
                    children: [
                      const SizedBox(width: 48),
                      const Expanded(
                        child: Text(
                          'Rating & Ulasan',
                          textAlign: TextAlign.center,
                          style: TextStyle(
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
                        onPressed: _isLoading || _isMutating ? null : _loadAll,
                      ),
                    ],
                  ),
                ),
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primaryNavy,
                  unselectedLabelColor: AppColors.textSecondarySlate,
                  indicatorColor: AppColors.accentYellow,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  tabs: [
                    Tab(text: 'Diterima (${_diterimaAll.length})'),
                    Tab(text: 'Diberikan (${_diberikan.length})'),
                    Tab(text: 'Menunggu (${_menunggu.length})'),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryNavy,
                    ),
                  )
                : _error != null
                    ? _buildError(_error!)
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildDiterimaTab(),
                          _buildDiberikanTab(),
                          _buildMenungguTab(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiterimaTab() {
    final items = _filteredDiterima;
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          RatingSummaryCard(
            reviews: _diterimaAll,
            selectedRating: _selectedRating,
            onSelectRating: (star) => setState(() => _selectedRating = star),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  color: AppColors.backgroundWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.rate_review_outlined,
                      size: 36,
                      color: AppColors.textSecondarySlate,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _selectedRating != null
                          ? 'Belum ada ulasan $_selectedRating bintang.'
                          : 'Belum ada ulasan yang diterima.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondarySlate,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    ReviewCard(review: items[i]),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDiberikanTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: _diberikan.isEmpty
          ? _buildEmpty('Kamu belum memberikan ulasan.')
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _diberikan.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final r = _diberikan[i];
                return ReviewCard(
                  review: r,
                  isBusy: _isMutating,
                  onEdit: r.canEdit ? () => _openEditForm(r) : null,
                  onDelete: r.canDelete ? () => _confirmDelete(r) : null,
                );
              },
            ),
    );
  }

  Widget _buildMenungguTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: _menunggu.isEmpty
          ? _buildEmpty('Tidak ada transaksi yang menunggu ulasan.')
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _menunggu.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final t = _menunggu[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    children: [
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
                              'Penjual: ${t.partnerName}',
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
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentYellow,
                          foregroundColor: AppColors.primaryNavy,
                        ),
                        onPressed: () => _openCreateForm(t),
                        child: const Text(
                          'Beri Ulasan',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildEmpty(String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondarySlate,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadAll,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}