import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../minat_kontak/models/minat.dart';
import '../minat_kontak/services/minat_service.dart';
import '../services/bakara_request.dart';
import '../transaksi/models/transaksi.dart';
import '../transaksi/services/transaksi_service.dart';
import 'bakara_notification_sheet.dart';

// App Bar kustom Bakara Mobile dengan badge jumlah notifikasi aktif.
class BakaraAppBar extends StatefulWidget implements PreferredSizeWidget {
  const BakaraAppBar({
    super.key,
    this.onNavigateTo,
    this.refreshListenable,
    this.onReviewSubmitted,
    this.showBackButton = false,
    this.onBack,
  });

  final ValueChanged<int>? onNavigateTo;
  final Listenable? refreshListenable;

  /// Dipanggil setelah ulasan terkirim lewat notifikasi, mis. untuk memuat ulang tab Transaksi.
  final VoidCallback? onReviewSubmitted;
  final bool showBackButton;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  State<BakaraAppBar> createState() => _BakaraAppBarState();
}

class _BakaraAppBarState extends State<BakaraAppBar>
    with WidgetsBindingObserver {
  late final BakaraRequest _request;
  Timer? _pollTimer;
  int _notifCount = 0;
  bool _isNotifSheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _request = context.read<BakaraRequest>();
    _request.session.addListener(_onSessionChanged);
    widget.refreshListenable?.addListener(_refreshCount);
    _refreshCount();
    _startPolling();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _refreshCount(),
    );
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void didUpdateWidget(covariant BakaraAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshListenable != widget.refreshListenable) {
      oldWidget.refreshListenable?.removeListener(_refreshCount);
      widget.refreshListenable?.addListener(_refreshCount);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      _refreshCount();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _stopPolling();
    }
  }

  @override
  void dispose() {
    _stopPolling();
    WidgetsBinding.instance.removeObserver(this);
    widget.refreshListenable?.removeListener(_refreshCount);
    _request.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (!_request.loggedIn) {
      if (mounted && _notifCount != 0) {
        setState(() => _notifCount = 0);
      }
      return;
    }
    _refreshCount();
  }

  Future<void> _refreshCount() async {
    final usedToken = _request.token;
    if (!_request.loggedIn || usedToken == null) {
      if (mounted && _notifCount != 0) {
        setState(() => _notifCount = 0);
      }
      return;
    }

    var failedCount = 0;
    try {
      final results = await Future.wait([
        TransaksiService.fetchTransaksi(_request).catchError((_) {
          failedCount++;
          return <Transaksi>[];
        }),
        MinatService.fetch(_request, 'penjual').catchError((_) {
          failedCount++;
          return <Minat>[];
        }),
      ]);

      // Jangan timpa badge jika sesi berubah/logout atau kedua request gagal (offline).
      if (!mounted || !_request.loggedIn || _request.token != usedToken) return;
      if (failedCount == 2) return;

      final transaksiList = results[0] as List<Transaksi>;
      final peminatList = results[1] as List<Minat>;

      final activeTrx = transaksiList
          .where(
            (t) =>
                t.status == 'menunggu' ||
                t.status == 'disetujui' ||
                (t.status == 'selesai' && !t.isPenjual && !t.sudahDiulas),
          )
          .length;
      final activeMinat = peminatList
          .where(
            (m) => m.barangStatus == 'tersedia' && m.transaksiStatus.isEmpty,
          )
          .length;
      final total = activeTrx + activeMinat;

      if (total != _notifCount) {
        setState(() => _notifCount = total);
      }
    } catch (_) {}
  }

  Future<void> _openNotifSheet() async {
    if (_isNotifSheetOpen) return;
    _isNotifSheetOpen = true;
    try {
      await BakaraNotificationSheet.show(
        context,
        onNavigateTo: widget.onNavigateTo,
        onReviewSubmitted: () {
          widget.onReviewSubmitted?.call();
          _refreshCount();
        },
      );
    } finally {
      _isNotifSheetOpen = false;
    }
    if (mounted) {
      _refreshCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.backgroundWhite,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.shadowColor,
      surfaceTintColor: Colors.transparent,

      leading: widget.showBackButton
          ? IconButton(
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.primaryNavy,
              ),
              tooltip: 'Kembali',
              onPressed: widget.onBack ?? () => Navigator.maybePop(context),
            )
          : Builder(
              builder: (ctx) {
                if (Scaffold.maybeOf(ctx)?.hasDrawer != true) {
                  return const SizedBox.shrink();
                }
                return IconButton(
                  icon: const Icon(Icons.menu, color: AppColors.primaryNavy),
                  tooltip: 'Menu',
                  onPressed: () => Scaffold.of(ctx).openDrawer(),
                );
              },
            ),

      centerTitle: true,
      title: Image.asset(
        'assets/images/logo-bakara.webp',
        height: 38,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const Text(
          'Bakara',
          style: TextStyle(
            color: AppColors.primaryNavy,
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
      ),

      actions: [
        IconButton(
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.primaryNavy,
              ),
              if (_notifCount > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _notifCount > 9 ? '9+' : '$_notifCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          tooltip: 'Notifikasi',
          onPressed: _openNotifSheet,
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}