import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../models/minat.dart';
import '../services/minat_service.dart';

class MinatKontakPage extends StatefulWidget {
  const MinatKontakPage({super.key, this.onGoToLogin, this.refreshListenable});

  final VoidCallback? onGoToLogin;

  /// Dipicu BakaraShell setiap kali tab ini kembali dibuka. Karena shell memakai
  /// IndexedStack, data dimuat ulang agar perubahan dari tab Transaksi langsung
  /// terlihat.
  final Listenable? refreshListenable;

  @override
  State<MinatKontakPage> createState() => _MinatKontakPageState();
}

class _MinatKontakPageState extends State<MinatKontakPage> {
  late BakaraRequest _request;
  late Future<List<Minat>> _minatSaya;
  late Future<List<Minat>> _peminatSaya;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _request = context.read<BakaraRequest>();
    _request.session.addListener(_onSessionChanged);
    widget.refreshListenable?.addListener(_onSessionChanged);
    _load();
  }

  @override
  void dispose() {
    widget.refreshListenable?.removeListener(_onSessionChanged);
    _request.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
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

  Future<void> _refresh() async {
    setState(_load);
    try {
      await Future.wait([_minatSaya, _peminatSaya]);
    } catch (_) {
      // Error ditampilkan oleh masing-masing panel.
    }
  }

  Future<void> _aksi(Minat minat, {required bool proses}) async {
    final title = proses ? 'Pilih peminat ini?' : 'Batalkan minat?';
    final message = proses
        ? 'Transaksi resmi akan dibuat untuk ${minat.pembeliUsername}, dan barang menjadi dalam proses.'
        : 'Minat pada ${minat.barangNama} akan dihapus.';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Kembali')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(proses ? 'Pilih & Proses' : 'Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      if (proses) {
        await MinatService.proses(_request, minat.id);
      } else {
        await MinatService.batalkan(_request, minat.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(proses ? 'Transaksi berhasil dibuat.' : 'Minat berhasil dibatalkan.'),
        backgroundColor: const Color(0xFF16834A),
      ));
      setState(_load);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_aksiError(error, proses: proses)),
        backgroundColor: const Color(0xFFB42318),
        duration: const Duration(seconds: 6),
      ));
      // Status di server kemungkinan sudah berubah: muat ulang agar tombol sesuai.
      setState(_load);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openContact(Minat minat) async {
    final link = minat.whatsappLink;
    if (link.isNotEmpty) {
      final uri = Uri.tryParse(link);
      if (uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    }
    if (minat.whatsapp.isNotEmpty) {
      final digits = minat.whatsapp.replaceAll(RegExp(r'[^0-9+]'), '').replaceFirst('+', '');
      final uri = Uri.parse('https://wa.me/$digits');
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kontak WhatsApp belum tersedia.')));
  }

  String _message(Object error) => error.toString().replaceFirst('Exception: ', '');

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
    final loggedIn = context.watch<BakaraRequest>().loggedIn;
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Minat & Kontak'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: !loggedIn
          ? _loginPrompt()
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  const Text('Lihat barang yang kamu minati dan siapa saja yang tertarik pada listing-mu.',
                      style: TextStyle(color: AppColors.textSecondarySlate, height: 1.45)),
                  const SizedBox(height: 20),
                  _section('Barang yang Saya Minati', Icons.favorite_outline, _minatSaya,
                      isBuyer: true),
                  const SizedBox(height: 22),
                  _section('Peminat Barang Saya', Icons.people_outline, _peminatSaya,
                      isBuyer: false),
                ],
              ),
            ),
      floatingActionButton: _busy
          ? const FloatingActionButton.small(onPressed: null, child: CircularProgressIndicator())
          : null,
    );
  }

  Widget _loginPrompt() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.softCreamBadge,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_outline_rounded,
                  size: 44, color: AppColors.primaryNavy),
            ),
            const SizedBox(height: 20),
            const Text('Masuk untuk Melihat Minat & Kontak',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryNavy)),
            const SizedBox(height: 8),
            const Text('Silakan masuk terlebih dahulu melalui menu Profil untuk melihat barang yang kamu minati dan siapa saja yang tertarik pada listing-mu.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondarySlate, height: 1.4)),
            if (widget.onGoToLogin != null) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentYellow,
                  foregroundColor: AppColors.primaryNavy,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: widget.onGoToLogin,
                icon: const Icon(Icons.login_rounded, size: 16),
                label: const Text('Ke Halaman Masuk', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ]),
        ),
      );

  Widget _section(String title, IconData icon, Future<List<Minat>> future,
      {required bool isBuyer}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, color: AppColors.primaryNavy),
        const SizedBox(width: 8),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primaryNavy))),
      ]),
      const SizedBox(height: 12),
      FutureBuilder<List<Minat>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasError) {
            return _emptyState('Daftar belum dapat dimuat', _message(snapshot.error!));
          }
          // Barang yang sudah selesai terjual tidak relevan lagi di halaman ini.
          final items = (snapshot.data ?? const <Minat>[])
              .where((item) => !item.barangSelesai)
              .toList();
          if (items.isEmpty) {
            return _emptyState(
              isBuyer ? 'Belum ada barang yang diminati' : 'Belum ada peminat',
              isBuyer ? 'Barang yang kamu tandai tertarik akan muncul di sini.' : 'Peminat listing-mu akan muncul di sini.',
            );
          }
          return Column(children: items.map((item) => _card(item, isBuyer: isBuyer)).toList());
        },
      ),
    ]);
  }

  Widget _emptyState(String title, String description) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderLight)),
        child: Column(children: [
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryNavy)),
          const SizedBox(height: 5),
          Text(description, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondarySlate)),
        ]),
      );

  Widget _card(Minat item, {required bool isBuyer}) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.borderLight)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 46, height: 46, decoration: BoxDecoration(color: AppColors.softCreamBadge, borderRadius: BorderRadius.circular(13)),
                  child: const Icon(Icons.inventory_2_outlined, color: AppColors.primaryNavy)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.barangNama, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.primaryNavy)),
                const SizedBox(height: 3),
                Text(isBuyer ? 'Pemilik: ${item.penjualUsername}' : 'Peminat: ${item.pembeliUsername}', style: const TextStyle(color: AppColors.textSecondarySlate)),
              ])),
            ]),
            const Divider(height: 24),
            Row(children: [
              const Icon(Icons.account_circle_outlined, size: 20, color: AppColors.textSecondarySlate),
              const SizedBox(width: 8),
              Expanded(child: Text(item.namaKontak.isEmpty ? 'Kontak Bakara' : item.namaKontak, style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
            if (item.whatsapp.isNotEmpty || item.lineId.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (item.whatsapp.isNotEmpty)
                  ActionChip(avatar: const Icon(Icons.chat_outlined, size: 17), label: Text('WhatsApp ${item.whatsapp}'), onPressed: () => _openContact(item)),
                if (item.lineId.isNotEmpty) Chip(avatar: const Icon(Icons.alternate_email, size: 17), label: Text('LINE ${item.lineId}')),
              ]),
            ] else ...[
              const SizedBox(height: 8),
              const Text('Kontak belum dicantumkan.', style: TextStyle(color: AppColors.textSecondarySlate, fontSize: 13)),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Text(_date(item.dibuatPada), style: const TextStyle(color: AppColors.textSecondarySlate, fontSize: 12))),
              if (isBuyer && item.bisaDibatalkan)
                TextButton.icon(onPressed: _busy ? null : () => _aksi(item, proses: false), icon: const Icon(Icons.delete_outline), label: const Text('Batalkan'))
              else if (!isBuyer && item.bisaDiproses)
                FilledButton.tonalIcon(onPressed: _busy ? null : () => _aksi(item, proses: true), icon: const Icon(Icons.handshake_outlined), label: const Text('Pilih & Proses')),
            ]),
            if (_statusLabel(item, isBuyer: isBuyer) case final label?) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: AppColors.softCreamBadge, borderRadius: BorderRadius.circular(10)),
                child: Text(label, style: const TextStyle(color: AppColors.primaryNavy, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ],
          ]),
        ),
      );

  /// Keterangan pengganti tombol aksi, mengikuti teks di halaman web.
  String? _statusLabel(Minat item, {required bool isBuyer}) {
    switch (item.transaksiStatus) {
      case 'menunggu':
        return isBuyer
            ? 'Menunggu konfirmasi penjual. Kelola lewat tab Transaksi.'
            : 'Pengajuan peminat ini menunggu konfirmasimu di tab Transaksi.';
      case 'disetujui':
        return isBuyer
            ? 'Transaksi dalam proses. Untuk membatalkan, gunakan tab Transaksi.'
            : 'Peminat terpilih. Lanjutkan transaksinya di tab Transaksi.';
    }
    if (item.barangStatus == 'dalam_proses') return 'Peminat lain sedang diproses.';
    if (!isBuyer && !item.bisaDiproses && item.barangStatus == 'tersedia') {
      return 'Ada pengajuan lain yang menunggu di tab Transaksi. Setujui atau tolak dulu sebelum memilih peminat.';
    }
    return null;
  }

  String _date(DateTime? date) {
    if (date == null) return 'Minat tercatat';
    final local = date.toLocal();
    return 'Ditandai ${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }
}
