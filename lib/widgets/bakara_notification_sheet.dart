import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../minat_kontak/models/minat.dart';
import '../minat_kontak/services/minat_service.dart';
import '../review/screens/review_form_page.dart';
import '../services/bakara_request.dart';
import '../transaksi/models/transaksi.dart';
import '../transaksi/services/transaksi_service.dart';

// Item notifikasi gabungan dari modul Transaksi dan Minat
class _BakaraNotifItem {
  const _BakaraNotifItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.targetTab,
    required this.timestamp,
    this.reviewTarget,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final int targetTab;
  final DateTime timestamp;

  /// Jika terisi, mengetuk notifikasi langsung membuka form ulasan transaksi ini
  /// (sama seperti Web yang membuka `review/?transaksi=<id>`).
  final Transaksi? reviewTarget;
}

// Modal bottom sheet untuk menampilkan notifikasi di BakaraAppBar
class BakaraNotificationSheet extends StatefulWidget {
  const BakaraNotificationSheet({
    super.key,
    required this.onNavigateTo,
    this.onReviewSubmitted,
  });

  final ValueChanged<int>? onNavigateTo;

  /// Dipanggil setelah ulasan berhasil dikirim dari notifikasi.
  final VoidCallback? onReviewSubmitted;

  static Future<void> show(
    BuildContext context, {
    ValueChanged<int>? onNavigateTo,
    VoidCallback? onReviewSubmitted,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BakaraNotificationSheet(
        onNavigateTo: onNavigateTo,
        onReviewSubmitted: onReviewSubmitted,
      ),
    );
  }

  @override
  State<BakaraNotificationSheet> createState() =>
      _BakaraNotificationSheetState();
}

class _BakaraNotificationSheetState extends State<BakaraNotificationSheet> {
  late final BakaraRequest _request;
  late Future<List<_BakaraNotifItem>> _futureNotifs;

  @override
  void initState() {
    super.initState();
    _request = context.read<BakaraRequest>();
    _futureNotifs = _loadNotifications();
  }

  void _retryLoad() {
    setState(() {
      _futureNotifs = _loadNotifications();
    });
  }

  Future<List<_BakaraNotifItem>> _loadNotifications() async {
    if (!_request.loggedIn) return const [];

    final items = <_BakaraNotifItem>[];
    Object? firstError;

    final results = await Future.wait([
      TransaksiService.fetchTransaksi(_request).catchError((Object e) {
        firstError ??= e;
        return <Transaksi>[];
      }),
      MinatService.fetch(_request, 'penjual').catchError((Object e) {
        firstError ??= e;
        return <Minat>[];
      }),
    ]);

    if (firstError != null) {
      throw firstError!;
    }

    final transaksiList = results[0] as List<Transaksi>;
    final peminatList = results[1] as List<Minat>;

    for (final t in transaksiList) {
      final ts = t.waktuUpdate ?? DateTime.fromMillisecondsSinceEpoch(0);
      if (t.status == 'menunggu') {
        items.add(
          _BakaraNotifItem(
            icon: Icons.hourglass_top_rounded,
            color: const Color(0xFFD97706),
            title: t.isPenjual
                ? 'Pengajuan Transaksi Baru'
                : 'Menunggu Konfirmasi Penjual',
            subtitle: t.isPenjual
                ? '${t.barangNama} • ${t.partnerName} menunggu persetujuanmu'
                : '${t.barangNama} • Pengajuanmu sedang ditinjau ${t.partnerName}',
            targetTab: 2,
            timestamp: ts,
          ),
        );
      } else if (t.status == 'disetujui') {
        items.add(
          _BakaraNotifItem(
            icon: Icons.local_shipping_outlined,
            color: const Color(0xFF2563EB),
            title: t.isPenjual
                ? 'Transaksi Dalam Proses'
                : 'Pengajuan Disetujui Penjual!',
            subtitle: t.isPenjual
                ? '${t.barangNama} • Segera atur serah terima dengan ${t.partnerName}'
                : '${t.barangNama} • Hubungi ${t.partnerName} untuk serah terima barang',
            targetTab: 2,
            timestamp: ts,
          ),
        );
      } else if (t.status == 'selesai' && !t.isPenjual && !t.sudahDiulas) {
        items.add(
          _BakaraNotifItem(
            icon: Icons.star_rounded,
            color: const Color(0xFFD97706),
            title: 'Transaksi Selesai — Yuk Beri Ulasan!',
            subtitle:
                '${t.barangNama} • Bagikan pengalamanmu dengan ${t.partnerName}',
            targetTab: 2,
            timestamp: ts,
            reviewTarget: t,
          ),
        );
      }
    }

    for (final m in peminatList) {
      if (m.barangStatus != 'tersedia' || m.transaksiStatus.isNotEmpty) {
        continue;
      }
      final namaPeminat = m.namaKontak.isNotEmpty
          ? m.namaKontak
          : m.pembeliUsername;
      items.add(
        _BakaraNotifItem(
          icon: Icons.favorite_rounded,
          color: const Color(0xFF16A34A),
          title: 'Peminat Barang: ${m.barangNama}',
          subtitle: '$namaPeminat tertarik pada barangmu',
          targetTab: 3,
          timestamp: m.dibuatPada ?? DateTime.fromMillisecondsSinceEpoch(0),
        ),
      );
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      decoration: const BoxDecoration(
        color: AppColors.backgroundWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.withAlpha(80),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Text(
              'Notifikasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(height: 12),
            if (!_request.loggedIn)
              _buildGuestView()
            else
              Flexible(
                child: FutureBuilder<List<_BakaraNotifItem>>(
                  future: _futureNotifs,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryNavy,
                          ),
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.wifi_off_rounded,
                                size: 40,
                                color: AppColors.textSecondarySlate,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Gagal memuat notifikasi.\nPeriksa koneksi internetmu lalu coba lagi.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textSecondarySlate,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accentYellow,
                                  foregroundColor: AppColors.primaryNavy,
                                ),
                                onPressed: _retryLoad,
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Coba Lagi',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final list = snapshot.data ?? const [];
                    if (list.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.notifications_off_outlined,
                                size: 40,
                                color: AppColors.textSecondarySlate,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Belum ada notifikasi aktif.',
                                style: TextStyle(
                                  color: AppColors.textSecondarySlate,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = list[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: item.color.withAlpha(24),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(item.icon, color: item.color, size: 20),
                          ),
                          title: Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryNavy,
                            ),
                          ),
                          subtitle: Text(
                            item.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondarySlate,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondarySlate,
                          ),
                          onTap: () async {
                            final target = item.reviewTarget;
                            if (target == null) {
                              Navigator.pop(context);
                              widget.onNavigateTo?.call(item.targetTab);
                              return;
                            }
                            // Ambil navigator sebelum sheet ditutup, lalu buka form ulasan.
                            final nav = Navigator.of(context);
                            final onDone = widget.onReviewSubmitted;
                            nav.pop();
                            final submitted = await nav.push<bool>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ReviewFormPage(transaksi: target),
                              ),
                            );
                            if (submitted == true) onDone?.call();
                          },
                        );
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestView() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            size: 44,
            color: AppColors.primaryNavy,
          ),
          const SizedBox(height: 10),
          const Text(
            'Masuk terlebih dahulu untuk melihat notifikasi transaksi dan peminat barangmu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondarySlate,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentYellow,
                foregroundColor: AppColors.primaryNavy,
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onNavigateTo?.call(4);
              },
              child: const Text(
                'Ke Halaman Masuk',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}