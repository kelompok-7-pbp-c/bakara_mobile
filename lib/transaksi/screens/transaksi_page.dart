import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../models/transaksi.dart';
import '../services/transaksi_service.dart';
import '../widgets/transaksi_card.dart';
import '../widgets/transaksi_detail_modal.dart';

/// Halaman Utama Transaksi Bakara — terintegrasi dengan sesi global BakaraRequest.
class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key, this.onGoToLogin, this.isActive = true});

  final VoidCallback? onGoToLogin;

  /// True saat tab ini sedang ditampilkan di BakaraShell (IndexedStack).
  /// Data dimuat ulang setiap kali tab kembali aktif agar transaksi yang baru
  /// dibuat dari tab Minat & Kontak langsung muncul.
  final bool isActive;

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  late final BakaraRequest _request;
  String _selectedPeran = 'semua';
  String _selectedStatus = 'semua';
  Future<List<Transaksi>>? _futureTransaksi;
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
      _futureTransaksi = _loadData();
    }
    _request.session.addListener(_onSessionChanged);
  }

  @override
  void didUpdateWidget(covariant TransaksiPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _refreshData();
  }

  @override
  void dispose() {
    _request.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    final loggedIn = context.read<BakaraRequest>().loggedIn;
    if (loggedIn != _lastLoggedIn && mounted) {
      setState(() {
        _lastLoggedIn = loggedIn;
        _futureTransaksi = loggedIn ? _loadData() : null;
      });
    }
  }

  Future<List<Transaksi>> _loadData() {
    final request = context.read<BakaraRequest>();
    return TransaksiService.fetchTransaksi(
      request,
      status: _selectedStatus,
      peran: _selectedPeran,
    );
  }

  void _refreshData() {
    if (!context.read<BakaraRequest>().loggedIn) return;
    setState(() {
      _futureTransaksi = _loadData();
    });
  }

  Future<void> _handleAksiKonfirmasi(Transaksi item, String aksi) async {
    const aksiText = {
      'setujui': 'menyetujui',
      'tolak': 'menolak',
      'selesai': 'menyelesaikan',
      'batalkan': 'membatalkan',
    };

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Konfirmasi Aksi',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
        ),
        content: Text(
          'Apakah kamu yakin ingin ${aksiText[aksi] ?? aksi} transaksi untuk "${item.barangNama}"?',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondarySlate)),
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

    if (confirmed == true && mounted) {
      await _prosesAksi(item.id, aksi);
    }
  }

  Future<void> _prosesAksi(String transaksiId, String aksi) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Memproses permintaan ke server...'),
        duration: Duration(seconds: 1),
      ),
    );

    final request = context.read<BakaraRequest>();
    final result = await TransaksiService.kirimAksi(
      request,
      transaksiId: transaksiId,
      aksi: aksi,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message']?.toString() ?? 'Selesai.'),
        backgroundColor: result['success'] == true
            ? const Color(0xFF16A34A)
            : const Color(0xFFDC2626),
      ),
    );

    if (result['success'] == true) {
      _refreshData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = context.read<BakaraRequest>();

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
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primaryNavy),
            tooltip: 'Segarkan',
            onPressed: _refreshData,
          ),
        ],
      ),
      body: ValueListenableBuilder<bool>(
        valueListenable: request.session,
        builder: (context, loggedIn, _) {
          if (!loggedIn) {
            return _buildUnauthenticatedState();
          }

          return Column(
            children: [
              _buildFilterHeader(),
              const Divider(height: 1, thickness: 1, color: AppColors.borderLight),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _refreshData(),
                  color: AppColors.primaryNavy,
                  child: FutureBuilder<List<Transaksi>>(
                    future: _futureTransaksi,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: AppColors.primaryNavy),
                        );
                      }
                      if (snapshot.hasError) {
                        return _buildErrorState('${snapshot.error}');
                      }
                      final list = snapshot.data ?? [];
                      if (list.isEmpty) {
                        return _buildEmptyState();
                      }
                      return ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 8, bottom: 24),
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final item = list[index];
                          return TransaksiCard(
                            transaksi: item,
                            onTap: () {
                              TransaksiDetailModal.show(
                                context,
                                transaksi: item,
                                onAksi: (aksi) => _handleAksiKonfirmasi(item, aksi),
                              );
                            },
                            onAksi: (aksi) => _handleAksiKonfirmasi(item, aksi),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterHeader() {
    return Container(
      color: AppColors.backgroundWhite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                          _refreshData();
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primaryNavy : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tab['label']!,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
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
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
                        _refreshData();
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
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: Color(0xFFDC2626)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondarySlate),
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
            const Text(
              'Transaksi pada kategori ini belum ditemukan.',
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