import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../models/minat.dart';
import '../services/minat_service.dart';
import '../widgets/minat_card.dart';

/// Halaman Minat & Kontak — tata letaknya mengikuti halaman Transaksi dan
/// Katalog (AppBar putih, tab tersegmentasi, chip status, kartu, empty state).
class MinatKontakPage extends StatefulWidget {
  const MinatKontakPage({
    super.key,
    this.onGoToLogin,
    this.onGoToTransaksi,
    this.refreshListenable,
  });

  final VoidCallback? onGoToLogin;

  /// Pindah ke tab Transaksi (untuk minat yang transaksinya sedang berjalan).
  final VoidCallback? onGoToTransaksi;

  /// Dipicu BakaraShell setiap kali tab ini kembali dibuka. Karena shell memakai
  /// IndexedStack, data dimuat ulang agar perubahan dari tab Transaksi langsung
  /// terlihat.
  final Listenable? refreshListenable;

  @override
  State<MinatKontakPage> createState() => _MinatKontakPageState();
}

class _MinatKontakPageState extends State<MinatKontakPage> {
  static const _batasMinat = 3;

  late BakaraRequest _request;
  late Future<List<Minat>> _minatSaya;
  late Future<List<Minat>> _peminatSaya;
  String _selectedPeran = 'pembeli';
  String _selectedStatus = 'semua';
  bool _busy = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  static const List<Map<String, String>> _peranTabs = [
    {'label': 'Barang Diminati', 'value': 'pembeli'},
    {'label': 'Peminat Barang Saya', 'value': 'penjual'},
  ];

  static const List<Map<String, String>> _statusChips = [
    {'label': 'Semua Status', 'value': 'semua'},
    {'label': 'Menunggu Dipilih', 'value': 'tersedia'},
    {'label': 'Menunggu Konfirmasi', 'value': 'menunggu'},
    {'label': 'Dalam Proses', 'value': 'proses'},
  ];

  @override
  void initState() {
    super.initState();
    _request = context.read<BakaraRequest>();
    _request.session.addListener(_reload);
    widget.refreshListenable?.addListener(_reload);
    _load();
  }

  @override
  void dispose() {
    widget.refreshListenable?.removeListener(_reload);
    _request.session.removeListener(_reload);
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    if (mounted) setState(_load);
  }

  void _load() {
    if (!_request.loggedIn) {
      _minatSaya = Future.value(const []);
      _peminatSaya = Future.value(const []);
      return;
    }
    _minatSaya = MinatService.fetch(_request, 'pembeli');
    _peminatSaya = MinatService.fetch(_request, 'penjual');
  }

  Future<List<Minat>> get _activeFuture =>
      _selectedPeran == 'pembeli' ? _minatSaya : _peminatSaya;

  Future<void> _refresh() async {
    setState(_load);
    try {
      await Future.wait([_minatSaya, _peminatSaya]);
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  bool _cocokStatus(Minat item) {
    final kategori = kategoriMinat(item);
    return switch (_selectedStatus) {
      'tersedia' => kategori == MinatKategori.tersedia,
      'menunggu' => kategori == MinatKategori.menunggu,
      'proses' => kategori == MinatKategori.proses,
      _ => true,
    };
  }

  /// Cocokkan kata kunci dengan nama barang atau nama/username kontak.
  bool _cocokCari(Minat item) {
    final q = _searchQuery.toLowerCase();
    if (q.isEmpty) return true;
    return [
      item.barangNama,
      item.namaKontak,
      item.isPembeli ? item.penjualUsername : item.pembeliUsername,
    ].any((teks) => teks.toLowerCase().contains(q));
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  Future<void> _handleAksi(Minat minat, {required bool proses}) async {
    final confirmed = await showDialog<bool>(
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
          proses
              ? 'Pilih ${minat.pembeliUsername} untuk "${minat.barangNama}"? Transaksi resmi akan dibuat dan barang menjadi dalam proses.'
              : 'Apakah kamu yakin ingin membatalkan minat pada "${minat.barangNama}"?',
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
              backgroundColor: proses
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Memproses permintaan ke server...'),
        duration: Duration(seconds: 1),
      ),
    );
    try {
      if (proses) {
        await MinatService.proses(_request, minat.id);
      } else {
        await MinatService.batalkan(_request, minat.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            proses
                ? 'Transaksi berhasil dibuat. Lanjutkan di halaman Transaksi.'
                : 'Minat berhasil dibatalkan.',
          ),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_aksiError(error, proses: proses)),
          backgroundColor: const Color(0xFFDC2626),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      // Status di server bisa berubah apa pun hasilnya: muat ulang agar tombol sesuai.
      if (mounted) {
        setState(() {
          _busy = false;
          _load();
        });
      }
    }
  }

  Future<void> _openWhatsapp(Minat minat) async {
    final link = minat.whatsappLink;
    if (link.isNotEmpty) {
      final uri = Uri.tryParse(link);
      if (uri != null &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    }
    if (minat.whatsapp.isNotEmpty) {
      final digits = minat.whatsapp
          .replaceAll(RegExp(r'[^0-9+]'), '')
          .replaceFirst('+', '');
      final uri = Uri.parse('https://wa.me/$digits');
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tidak bisa membuka WhatsApp.')),
    );
  }

  String _message(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  /// Pesan gagal aksi, ditambah petunjuk ke tab Transaksi bila penyebabnya
  /// transaksi aktif (misalnya ada pengajuan MENUNGGU dari pembeli lain).
  String _aksiError(Object error, {required bool proses}) {
    final message = _message(error);
    if (!message.toLowerCase().contains('transaksi aktif')) return message;
    return proses
        ? '$message Tolak atau selesaikan dulu pengajuan yang ada di tab Transaksi, lalu pilih peminat lagi.'
        : '$message Batalkan transaksinya lewat tab Transaksi.';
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
          'Minat & Kontak',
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
            onPressed: _reload,
          ),
        ],
      ),
      body: ValueListenableBuilder<bool>(
        valueListenable: request.session,
        builder: (context, loggedIn, _) {
          if (!loggedIn) return _buildUnauthenticatedState();
          return Column(
            children: [
              _buildFilterHeader(),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.borderLight,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  color: AppColors.primaryNavy,
                  child: FutureBuilder<List<Minat>>(
                    future: _activeFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryNavy,
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return _buildErrorState(_message(snapshot.error!));
                      }
                      // Barang yang sudah selesai terjual tidak relevan lagi di halaman ini.
                      final aktif = (snapshot.data ?? const <Minat>[])
                          .where((item) => !item.barangSelesai)
                          .toList();
                      final list = aktif
                          .where(
                            (item) => _cocokStatus(item) && _cocokCari(item),
                          )
                          .toList();
                      final isBuyer = _selectedPeran == 'pembeli';
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 8, bottom: 24),
                        children: [
                          if (isBuyer) _buildKuotaBanner(aktif.length),
                          if (list.isEmpty)
                            _buildEmptyState(
                              isBuyer: isBuyer,
                              difilter: aktif.isNotEmpty,
                            )
                          else
                            ...list.map(
                              (item) => MinatCard(
                                minat: item,
                                busy: _busy,
                                onWhatsapp: () => _openWhatsapp(item),
                                onProses: () => _handleAksi(item, proses: true),
                                onBatalkan: () =>
                                    _handleAksi(item, proses: false),
                                onGoToTransaksi: widget.onGoToTransaksi,
                              ),
                            ),
                        ],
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
          // Kolom cari, sama dengan halaman Transaksi.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primaryNavy,
              ),
              decoration: InputDecoration(
                hintText: 'Cari nama barang atau kontak...',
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
                        tooltip: 'Hapus pencarian',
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

  /// Pengingat kuota minat aktif (maksimal 3, sama dengan aturan server).
  Widget _buildKuotaBanner(int jumlah) {
    final penuh = jumlah >= _batasMinat;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.softCreamBadge,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentYellow.withAlpha(90)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.favorite_rounded,
            size: 18,
            color: AppColors.accentYellow,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              penuh
                  ? 'Kamu sudah meminati $jumlah dari maksimal $_batasMinat barang. Batalkan salah satu untuk meminati barang lain.'
                  : 'Kamu meminati $jumlah dari maksimal $_batasMinat barang.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryNavy,
                height: 1.35,
              ),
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
              decoration: const BoxDecoration(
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
              'Masuk untuk Melihat Minat & Kontak',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Silakan masuk terlebih dahulu melalui menu Profil untuk melihat barang yang kamu minati dan siapa saja yang tertarik pada listing-mu.',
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
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 60),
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
        Center(
          child: ElevatedButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Coba Lagi'),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState({required bool isBuyer, required bool difilter}) {
    final String title;
    final String subtitle;
    if (difilter && _searchQuery.isNotEmpty) {
      title = 'Tidak Ada yang Cocok';
      subtitle = 'Tidak ditemukan minat untuk "$_searchQuery".';
    } else if (difilter) {
      title = 'Tidak Ada yang Cocok';
      subtitle = 'Tidak ada minat dengan status ini. Coba pilih status lain.';
    } else if (isBuyer) {
      title = 'Belum Ada Barang Diminati';
      subtitle = 'Tandai barang di Katalog sebagai diminati, lalu kontak pemiliknya muncul di sini.';
    } else {
      title = 'Belum Ada Peminat';
      subtitle = 'Mahasiswa yang tertarik pada barangmu akan muncul di sini bersama kontaknya.';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 72, 32, 32),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.softCreamBadge,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isBuyer
                  ? Icons.favorite_border_rounded
                  : Icons.people_outline_rounded,
              size: 40,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondarySlate,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
