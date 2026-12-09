import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../katalog/models/barang.dart';
import '../../katalog/screens/barang_form_page.dart';
import '../../katalog/services/katalog_service.dart';
import '../../katalog/widgets/barang_card.dart';
import '../../katalog/widgets/barang_detail_modal.dart';
import '../../services/bakara_request.dart';

// Halaman Beranda utama Bakara Mobile.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.onNavigateTo,
    this.refreshListenable,
  });

  final ValueChanged<int> onNavigateTo;
  final Listenable? refreshListenable;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final BakaraRequest _request;
  late Future<List<Barang>> _futureBarang;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;
  String _searchQuery = '';
  bool _isMutating = false;

  @override
  void initState() {
    super.initState();
    _request = context.read<BakaraRequest>();
    _futureBarang = _loadData();
    _request.session.addListener(_refreshData);
    widget.refreshListenable?.addListener(_refreshData);
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshListenable != widget.refreshListenable) {
      oldWidget.refreshListenable?.removeListener(_refreshData);
      widget.refreshListenable?.addListener(_refreshData);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    widget.refreshListenable?.removeListener(_refreshData);
    _request.session.removeListener(_refreshData);
    super.dispose();
  }

  String? get _currentUsername => _request.currentUsername;

  void _syncPendingSearch() {
    _debounceTimer?.cancel();
    _searchQuery = _searchController.text.trim();
  }

  Future<List<Barang>> _loadData() {
    return KatalogService.fetchBarang(
      _request,
      search: _searchQuery,
      sort: '-dibuat_pada',
    );
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    _syncPendingSearch();
    final future = _loadData();
    setState(() {
      _futureBarang = future;
    });
    try {
      await future;
    } catch (_) {
      // Error UI sudah ditangani oleh FutureBuilder
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _searchQuery = value.trim();
        _futureBarang = _loadData();
      });
    });
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _futureBarang = _loadData();
    });
  }

  Future<void> _handleTandaiMinat(Barang item) async {
    if (_isMutating) return;
    if (!_request.loggedIn) {
      widget.onNavigateTo(4);
      return;
    }
    _isMutating = true;
    try {
      await KatalogService.tandaiMinat(_request, item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Minat berhasil dicatat! Cek tab Minat & Kontak untuk menghubungi penjual.',
          ),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      await _refreshData();
    } on KatalogApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      if (e.unauthorized) widget.onNavigateTo(4);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan koneksi: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      _isMutating = false;
    }
  }

  Future<void> _openEdit(Barang item) async {
    if (_isMutating) return;
    _isMutating = true;
    try {
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BarangFormPage(
            barang: item,
            onGoToLogin: () => widget.onNavigateTo(4),
          ),
        ),
      );
      if (saved == true && mounted) {
        await _refreshData();
      }
    } finally {
      _isMutating = false;
    }
  }

  Future<void> _handleDelete(Barang item) async {
    if (_isMutating) return;
    _isMutating = true;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(
            'Hapus Barang',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          content: Text(
            'Apakah kamu yakin ingin menghapus "${item.nama}" dari katalog?',
          ),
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

      if (confirmed != true || !mounted) return;

      await KatalogService.deleteBarang(_request, item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Barang berhasil dihapus.'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      await _refreshData();
    } on KatalogApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      if (e.unauthorized) widget.onNavigateTo(4);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      _isMutating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = _searchQuery.isNotEmpty;

    return RefreshIndicator(
      onRefresh: _refreshData,
      color: AppColors.primaryNavy,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar aktif dengan debounce
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.search_rounded,
                      color: AppColors.textSecondarySlate,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        textInputAction: TextInputAction.search,
                        decoration: const InputDecoration(
                          hintText: 'Cari Jaket Lab, Kalkulator...',
                          hintStyle: TextStyle(
                            color: AppColors.textSecondarySlate,
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textSecondarySlate,
                        ),
                        onPressed: _clearSearch,
                      )
                    else
                      const SizedBox(width: 12),
                  ],
                ),
              ),
            ),

            // Hero Section rapi (disembunyikan saat sedang mengetik pencarian)
            if (!isSearching) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: _HeroCard(onExplore: () => widget.onNavigateTo(1)),
              ),
            ],

            // Header section daftar barang
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      isSearching
                          ? 'Hasil Pencarian "$_searchQuery"'
                          : 'Baru di Bakara',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryNavy,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!isSearching) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => widget.onNavigateTo(1),
                      child: const Text(
                        'Lihat Semua →',
                        style: TextStyle(
                          color: AppColors.primaryNavy,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Daftar barang (hasil search atau preview 6 barang terbaru)
            FutureBuilder<List<Barang>>(
              future: _futureBarang,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryNavy,
                      ),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        children: [
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondarySlate,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _refreshData,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final allItems = snapshot.data ?? const <Barang>[];
                final items = isSearching
                    ? allItems
                    : allItems.take(6).toList();

                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 36,
                    ),
                    child: Center(
                      child: Text(
                        isSearching
                            ? 'Tidak ada barang yang cocok dengan "$_searchQuery".'
                            : 'Belum ada barang di katalog.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondarySlate,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return BarangCard(
                      barang: item,
                      onTap: () {
                        BarangDetailModal.show(
                          context,
                          barang: item,
                          isLoggedIn: _request.loggedIn,
                          currentUsername: _currentUsername,
                          onTandaiMinat: () => _handleTandaiMinat(item),
                          onEdit: () => _openEdit(item),
                          onDelete: () => _handleDelete(item),
                          onGoToLogin: () => widget.onNavigateTo(4),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.backgroundWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'assets/images/hero-illustration.webp',
              height: 150,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 140,
                width: double.infinity,
                color: AppColors.softCreamBadge,
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 48,
                  color: AppColors.primaryNavy,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.softCreamBadge,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.accentYellow.withAlpha(80)),
            ),
            child: const Text(
              'Platform Berbagi Barang Mahasiswa UI',
              style: TextStyle(
                color: AppColors.primaryNavy,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Butuh Barang? Cari di Bakara!',
            style: TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Beli, pinjam, atau donasikan barang yang sudah tidak kamu gunakan kepada sesama mahasiswa UI.',
            style: TextStyle(
              color: AppColors.textSecondarySlate,
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onExplore,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentYellow,
                foregroundColor: AppColors.primaryNavy,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: const Text(
                'Jelajahi Katalog →',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}