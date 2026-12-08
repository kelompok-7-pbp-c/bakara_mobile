import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../models/transaksi.dart';
import '../services/transaksi_service.dart';
import '../widgets/transaksi_card.dart';
import '../widgets/transaksi_detail_modal.dart';

// Halaman Utama Transaksi Bakara — terintegrasi dengan sesi global BakaraRequest,
// mendukung search debounce, offline caching, optimistic UI, dan layout responsif tablet.
class TransaksiPage extends StatefulWidget {
  const TransaksiPage({
    super.key,
    this.onGoToLogin,
    this.refreshListenable,
  });

  final VoidCallback? onGoToLogin;
  final Listenable? refreshListenable;

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  late final BakaraRequest _request;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  String _selectedPeran = 'semua';
  String _selectedStatus = 'semua';
  String _searchQuery = '';

  List<Transaksi> _items = const [];
  final Set<String> _pendingActionIds = {};
  bool _dialogOpen = false;
  int _requestSeq = 0;
  bool _isLoading = false;
  bool _isFromCache = false;
  String? _errorMessage;
  bool _lastLoggedIn = false;

  static const List<Map<String, String>> _peranTabs = [
    {'label': 'Semua', 'value': 'semua'},
    {'label': 'Permintaan Saya', 'value': 'pembeli'},
    {'label': 'Barang Saya', 'value': 'penjual'},
  ];

  static const List<Map<String, String>> _statusChips = [
    {'label': 'Semua Status', 'value': 'semua'},
    {'label': 'Menunggu', 'value': 'menunggu'},
    {'label': 'Dalam Proses', 'value': 'disetujui'},
    {'label': 'Selesai', 'value': 'selesai'},
    {'label': 'Batal / Ditolak', 'value': 'dibatalkan,ditolak'},
  ];

  @override
  void initState() {
    super.initState();
    _request = context.read<BakaraRequest>();
    _lastLoggedIn = _request.loggedIn;
    if (_lastLoggedIn) {
      _loadData();
    }
    _request.session.addListener(_onSessionChanged);
    widget.refreshListenable?.addListener(_refreshData);
  }

  @override
  void didUpdateWidget(covariant TransaksiPage oldWidget) {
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
    _request.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    final loggedIn = _request.loggedIn;
    if (loggedIn != _lastLoggedIn && mounted) {
      _lastLoggedIn = loggedIn;
      if (loggedIn) {
        _loadData();
      } else {
        _requestSeq++;
        _debounceTimer?.cancel();
        _searchController.clear();
        _searchQuery = '';
        _pendingActionIds.clear();
        setState(() {
          _items = const [];
          _isLoading = false;
          _isFromCache = false;
          _errorMessage = null;
        });
      }
    }
  }

  Future<void> _loadData({bool showLoader = true}) async {
    if (!mounted || !_request.loggedIn) return;
    final seq = ++_requestSeq;
    final usedToken = _request.token;
    if (showLoader) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await TransaksiService.fetchTransaksiWithCache(
        _request,
        status: _selectedStatus,
        peran: _selectedPeran,
        search: _searchQuery,
      );
      if (!mounted || seq != _requestSeq || _request.token != usedToken) {
        return;
      }
      setState(() {
        _items = result.items;
        _isFromCache = result.isFromCache;
        _errorMessage = null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq || _request.token != usedToken) {
        return;
      }
      setState(() {
        _errorMessage = '$e';
        _isFromCache = false;
        _isLoading = false;
      });
    }
  }

  void _refreshData() {
    if (!_request.loggedIn) return;
    _loadData();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final trimmed = value.trim();
      if (trimmed == _searchQuery) return;
      _searchQuery = trimmed;
      _loadData();
    });
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchController.clear();
    if (_searchQuery.isEmpty) {
      setState(() {});
      return;
    }
    _searchQuery = '';
    _loadData();
  }

  Transaksi _applyOptimisticStatus(Transaksi item, String aksi) {
    switch (aksi) {
      case 'setujui':
        return item.copyWith(
          status: 'disetujui',
          statusDisplay: 'Disetujui, Dalam Proses Serah Terima',
          bisaDisetujui: false,
          bisaDitolak: false,
          bisaDiselesaikan: item.isPenjual,
          bisaDibatalkan: true,
        );
      case 'tolak':
        return item.copyWith(
          status: 'ditolak',
          statusDisplay: 'Ditolak oleh Penjual',
          bisaDisetujui: false,
          bisaDitolak: false,
          bisaDiselesaikan: false,
          bisaDibatalkan: false,
        );
      case 'selesai':
        return item.copyWith(
          status: 'selesai',
          statusDisplay: 'Selesai',
          bisaDisetujui: false,
          bisaDitolak: false,
          bisaDiselesaikan: false,
          bisaDibatalkan: false,
        );
      case 'batalkan':
        return item.copyWith(
          status: 'dibatalkan',
          statusDisplay: 'Dibatalkan',
          bisaDisetujui: false,
          bisaDitolak: false,
          bisaDiselesaikan: false,
          bisaDibatalkan: false,
        );
      default:
        return item;
    }
  }

  bool _matchesCurrentStatusFilter(String status) {
    if (_selectedStatus == 'semua') return true;
    return _selectedStatus.split(',').contains(status);
  }

  Future<void> _handleAksiKonfirmasi(Transaksi item, String aksi) async {
    if (_dialogOpen || _pendingActionIds.contains(item.id)) return;
    const aksiText = {
      'setujui': 'menyetujui',
      'tolak': 'menolak',
      'selesai': 'menyelesaikan',
      'batalkan': 'membatalkan',
    };

    _dialogOpen = true;
    bool? confirmed;
    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(
            'Konfirmasi Aksi',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          content: Text(
            'Apakah kamu yakin ingin ${aksiText[aksi] ?? aksi} transaksi untuk "${item.barangNama}"?',
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                backgroundColor: aksi == 'tolak' || aksi == 'batalkan'
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ya, Lanjutkan'),
            ),
          ],
        ),
      );
    } finally {
      _dialogOpen = false;
    }

    if (confirmed == true && mounted) {
      await _prosesAksi(item, aksi);
    }
  }

  Future<void> _prosesAksi(Transaksi item, String aksi) async {
    if (_pendingActionIds.contains(item.id)) return;
    final usedToken = _request.token;
    final optimisticItem = _applyOptimisticStatus(item, aksi);

    setState(() {
      _pendingActionIds.add(item.id);
      if (_matchesCurrentStatusFilter(optimisticItem.status)) {
        _items = _items
            .map((t) => t.id == item.id ? optimisticItem : t)
            .toList();
      } else {
        _items = _items.where((t) => t.id != item.id).toList();
      }
    });

    try {
      final result = await TransaksiService.kirimAksi(
        _request,
        transaksiId: item.id,
        aksi: aksi,
      );

      if (!mounted || _request.token != usedToken) return;

      if (result['success'] == true) {
        final serverData = result['data'];
        if (serverData is Transaksi) {
          setState(() {
            if (_matchesCurrentStatusFilter(serverData.status)) {
              _items = _items
                  .map((t) => t.id == item.id ? serverData : t)
                  .toList();
            } else {
              _items = _items.where((t) => t.id != item.id).toList();
            }
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']?.toString() ?? 'Aksi berhasil.'),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
        _loadData(showLoader: false);
      } else {
        // Kembalikan hanya item yang gagal jika masih berada di tab/filter yang cocok.
        setState(() {
          if (_matchesCurrentStatusFilter(item.status)) {
            final exists = _items.any((t) => t.id == item.id);
            if (exists) {
              _items = _items
                  .map((t) => t.id == item.id ? item : t)
                  .toList();
            } else {
              _items = [item, ..._items];
            }
          } else {
            _items = _items.where((t) => t.id != item.id).toList();
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message']?.toString() ?? 'Gagal memproses aksi.',
            ),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _pendingActionIds.remove(item.id));
      } else {
        _pendingActionIds.remove(item.id);
      }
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
          'Transaksi Saya',
          style: TextStyle(
            color: AppColors.primaryNavy,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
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
      body: ValueListenableBuilder<bool>(
        valueListenable: _request.session,
        builder: (context, loggedIn, _) {
          if (!loggedIn) {
            return _buildUnauthenticatedState();
          }

          return Column(
            children: [
              _buildFilterHeader(),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.borderLight,
              ),
              if (_isFromCache) _buildOfflineBanner(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _loadData(showLoader: false),
                  color: AppColors.primaryNavy,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _buildBodyContent(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      width: double.infinity,
      color: AppColors.softCreamBadge,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: const Row(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 16,
            color: AppColors.primaryNavy,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mode Offline — Menampilkan data transaksi terakhir tersimpan.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyContent() {
    if (_isLoading) {
      return _buildSkeletonList();
    }
    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!);
    }
    if (_items.isEmpty) {
      return _buildEmptyState();
    }

    return LayoutBuilder(
      key: ValueKey(
        'trx_list_${_selectedPeran}_${_selectedStatus}_$_searchQuery',
      ),
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= 600) {
          final crossAxisCount = width >= 960 ? 3 : 2;
          return GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 276,
            ),
            itemCount: _items.length,
            itemBuilder: (context, index) => _buildCardItem(
              _items[index],
              margin: EdgeInsets.zero,
            ),
          );
        }

        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          itemCount: _items.length,
          itemBuilder: (context, index) => _buildCardItem(_items[index]),
        );
      },
    );
  }

  Widget _buildCardItem(Transaksi item, {EdgeInsetsGeometry? margin}) {
    return TransaksiCard(
      transaksi: item,
      margin: margin,
      isBusy: _pendingActionIds.contains(item.id),
      onTap: () {
        TransaksiDetailModal.show(
          context,
          transaksi: item,
          onAksi: (aksi) => _handleAksiKonfirmasi(item, aksi),
          onRefresh: _refreshData,
        );
      },
      onAksi: (aksi) => _handleAksiKonfirmasi(item, aksi),
      onRefresh: _refreshData,
    );
  }

  Widget _buildSkeletonList() {
    return LayoutBuilder(
      key: const ValueKey('trx_skeleton'),
      builder: (context, constraints) {
        if (constraints.maxWidth >= 600) {
          final cols = constraints.maxWidth >= 960 ? 3 : 2;
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 210,
            ),
            itemCount: 4,
            itemBuilder: (_, _) => const _TransaksiSkeletonCard(
              margin: EdgeInsets.zero,
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          itemCount: 4,
          itemBuilder: (_, _) => const _TransaksiSkeletonCard(),
        );
      },
    );
  }

  Widget _buildFilterHeader() {
    return Container(
      color: AppColors.backgroundWhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar dengan Debounce 350ms
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 13, color: AppColors.primaryNavy),
              decoration: InputDecoration(
                hintText: 'Cari nama barang atau partner...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondarySlate,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: AppColors.textSecondarySlate,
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
                  horizontal: 12,
                  vertical: 10,
                ),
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
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),

          // Tab Peran
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                children: _peranTabs.map((tab) {
                  final isSelected = _selectedPeran == tab['value'];
                  return Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (!isSelected) {
                          setState(() => _selectedPeran = tab['value']!);
                          _loadData();
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryNavy
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tab['label']!,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w600,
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

          // Filter Status Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
            child: Row(
              children: _statusChips.map((chip) {
                final isSelected = _selectedStatus == chip['value'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(chip['label']!),
                    selected: isSelected,
                    selectedColor: AppColors.accentYellow.withAlpha(200),
                    backgroundColor: AppColors.backgroundLight,
                    visualDensity: VisualDensity.compact,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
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
                        setState(() => _selectedStatus = chip['value']!);
                        _loadData();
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

  Widget _buildUnauthenticatedState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.softCreamBadge,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 44,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Masuk untuk Melihat Transaksi',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Silakan masuk terlebih dahulu melalui menu Profil untuk memantau transaksi beli, pinjam, atau donasi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondarySlate,
                height: 1.4,
              ),
            ),
            if (widget.onGoToLogin != null) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentYellow,
                  foregroundColor: AppColors.primaryNavy,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: widget.onGoToLogin,
                icon: const Icon(Icons.login_rounded, size: 16),
                label: const Text(
                  'Ke Halaman Masuk',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      key: const ValueKey('trx_error'),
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
      key: const ValueKey('trx_empty'),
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
                Icons.receipt_long_outlined,
                size: 40,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum Ada Transaksi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Tidak ditemukan transaksi untuk "$_searchQuery".'
                  : 'Transaksi pada kategori ini belum ditemukan.',
              textAlign: TextAlign.center,
              style: const TextStyle(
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

/// Custom skeleton loading card dengan animasi pulse lembut.
class _TransaksiSkeletonCard extends StatefulWidget {
  const _TransaksiSkeletonCard({this.margin});

  final EdgeInsetsGeometry? margin;

  @override
  State<_TransaksiSkeletonCard> createState() => _TransaksiSkeletonCardState();
}

class _TransaksiSkeletonCardState extends State<_TransaksiSkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.45, end: 0.9).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _bar(double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.borderLight,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Card(
        margin:
            widget.margin ??
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.withAlpha(35)),
        ),
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [_bar(96, 12), _bar(84, 20)],
              ),
              const Divider(height: 20, thickness: 0.8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: AppColors.borderLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _bar(double.infinity, 14),
                        const SizedBox(height: 8),
                        _bar(120, 12),
                        const SizedBox(height: 8),
                        _bar(150, 11),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [_bar(76, 28), const SizedBox(width: 8), _bar(76, 28)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
