import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../models/barang.dart';
import '../services/katalog_service.dart';
import '../widgets/barang_card.dart';
import '../widgets/barang_detail_modal.dart';
import 'barang_form_page.dart';

/// Halaman Utama Katalog
class KatalogPage extends StatefulWidget {
  const KatalogPage({
    super.key,
    this.onGoToLogin,
    this.refreshListenable,
  });

  final VoidCallback? onGoToLogin;
  final Listenable? refreshListenable;

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  late final BakaraRequest _request;
  late Future<List<Barang>> _futureBarang;

  final _searchController = TextEditingController();
  Timer? _debounceTimer;

  String _searchQuery = '';
  String _selectedJenis = 'semua';
  String _selectedKategori = 'semua';
  String _selectedSort = '-dibuat_pada';
  bool _isMutating = false;

  static const List<KatalogOption> _jenisTabs = [
    KatalogOption(value: 'semua', label: 'Semua'),
    KatalogOption(value: 'jual', label: 'Dijual'),
    KatalogOption(value: 'pinjam', label: 'Pinjam'),
    KatalogOption(value: 'donasi', label: 'Donasi'),
  ];

  static const List<KatalogOption> _sortOptions = [
    KatalogOption(value: '-dibuat_pada', label: 'Terbaru'),
    KatalogOption(value: 'dibuat_pada', label: 'Terlama'),
    KatalogOption(value: 'harga', label: 'Harga Terendah'),
    KatalogOption(value: '-harga', label: 'Harga Tertinggi'),
    KatalogOption(value: 'nama', label: 'Nama (A-Z)'),
  ];

  @override
  void initState() {
    super.initState();
    _request = context.read<BakaraRequest>();
    _futureBarang = _loadData();
    _request.session.addListener(_refreshData);
    widget.refreshListenable?.addListener(_refreshData);
  }

  @override
  void didUpdateWidget(covariant KatalogPage oldWidget) {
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
      kategori: _selectedKategori,
      jenis: _selectedJenis,
      sort: _selectedSort,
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

  void _requireLoginNotice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: widget.onGoToLogin != null
            ? SnackBarAction(
                label: 'Masuk',
                textColor: AppColors.accentYellow,
                onPressed: widget.onGoToLogin!,
              )
            : null,
      ),
    );
  }

  Future<void> _openForm({Barang? barang}) async {
    if (_isMutating) return;
    if (!_request.loggedIn) {
      _requireLoginNotice(
        'Silakan masuk terlebih dahulu untuk mengunggah barang.',
      );
      widget.onGoToLogin?.call();
      return;
    }

    _isMutating = true;
    try {
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BarangFormPage(
            barang: barang,
            onGoToLogin: widget.onGoToLogin,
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

  Future<void> _handleTandaiMinat(Barang item) async {
    if (_isMutating) return;
    if (!_request.loggedIn) {
      _requireLoginNotice('Silakan masuk untuk menandai minat pada barang.');
      widget.onGoToLogin?.call();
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
      if (e.unauthorized) {
        widget.onGoToLogin?.call();
      }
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
      if (e.unauthorized) {
        widget.onGoToLogin?.call();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus barang: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      _isMutating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Katalog Barang',
          style: TextStyle(
            color: AppColors.primaryNavy,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded, color: AppColors.primaryNavy),
            tooltip: 'Urutkan',
            initialValue: _selectedSort,
            onSelected: (value) {
              _syncPendingSearch();
              setState(() {
                _selectedSort = value;
                _futureBarang = _loadData();
              });
            },
            itemBuilder: (context) => _sortOptions
                .map(
                  (opt) => PopupMenuItem<String>(
                    value: opt.value,
                    child: Text(opt.label),
                  ),
                )
                .toList(),
          ),
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppColors.primaryNavy,
            ),
            tooltip: 'Segarkan',
            onPressed: _refreshData,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accentYellow,
        foregroundColor: AppColors.primaryNavy,
        elevation: 2,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Upload Barang',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          _buildFilterHeader(),
          const Divider(height: 1, thickness: 1, color: AppColors.borderLight),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshData,
              color: AppColors.primaryNavy,
              child: FutureBuilder<List<Barang>>(
                future: _futureBarang,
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

                  final items = snapshot.data ?? const <Barang>[];
                  if (items.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 8, bottom: 88),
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
                            onEdit: () => _openForm(barang: item),
                            onDelete: () => _handleDelete(item),
                            onGoToLogin: widget.onGoToLogin,
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterHeader() {
    final kategoriChips = [
      const KatalogOption(value: 'semua', label: 'Semua Kategori'),
      ...KatalogService.kategoriChoices,
    ];

    return Container(
      color: AppColors.backgroundWhite,
      child: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Cari jaket lab, kalkulator, buku...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondarySlate,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondarySlate,
                  size: 20,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textSecondarySlate,
                        ),
                        onPressed: _clearSearch,
                      )
                    : null,
                filled: true,
                fillColor: AppColors.backgroundLight,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.primaryNavy),
                ),
              ),
            ),
          ),

          // Tab Jenis Transaksi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: _jenisTabs.map((tab) {
                  final isSelected = _selectedJenis == tab.value;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (!isSelected) {
                          _syncPendingSearch();
                          setState(() {
                            _selectedJenis = tab.value;
                            _futureBarang = _loadData();
                          });
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryNavy
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tab.label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondarySlate,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Chips Kategori
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: kategoriChips.map((chip) {
                final isSelected = _selectedKategori == chip.value;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(chip.label),
                    selected: isSelected,
                    selectedColor: AppColors.accentYellow.withAlpha(200),
                    backgroundColor: AppColors.backgroundLight,
                    visualDensity: VisualDensity.compact,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primaryNavy
                          : AppColors.textSecondarySlate,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.accentYellow
                            : AppColors.borderLight,
                      ),
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        _syncPendingSearch();
                        setState(() {
                          _selectedKategori = chip.value;
                          _futureBarang = _loadData();
                        });
                      }
                    },
                  ),
                );
              }).toList(),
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
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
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
              onPressed: _refreshData,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.softCreamBadge,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 40,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Barang Tidak Ditemukan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Coba ubah kata kunci pencarian atau filter kategori, atau unggah barang pertamamu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondarySlate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}