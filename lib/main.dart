import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'auth/app_entry.dart';
import 'auth/auth_navigation.dart';
import 'auth/screens/login_page.dart';
import 'core/theme/app_colors.dart';
import 'services/bakara_request.dart';
import 'widgets/bakara_app_bar.dart';
import 'widgets/bakara_bottom_nav.dart';
import 'widgets/bakara_drawer.dart';

import 'main_page/screens/home_page.dart';
import 'katalog/screens/katalog_page.dart';
import 'transaksi/screens/transaksi_page.dart';
import 'profile/screens/profile_page.dart';
import 'minat_kontak/screens/minat_kontak_page.dart';

import 'info/screens/bantuan_page.dart';
import 'info/screens/kebijakan_privasi_page.dart';
import 'info/screens/tentang_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  final request = BakaraRequest();
  // Cek sesi tersimpan ke server dengan batas waktu agar startup tidak macet saat offline.
  await request.restoreSession().timeout(
        const Duration(seconds: 4),
        onTimeout: () => request.loggedIn,
      );
  runApp(BakaraApp(request: request));
}

/// Root widget aplikasi Bakara Mobile.
class BakaraApp extends StatelessWidget {
  const BakaraApp({super.key, required this.request, this.showSplash = true});

  final BakaraRequest request;

  /// Tampilkan splash animasi dan halaman Masuk sebelum aplikasi utama.
  /// Test widget mematikannya agar langsung ke BakaraShell.
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Satu instance yang sama, bisa diambil sebagai CookieRequest (gaya
        // tutorial) maupun BakaraRequest (patchJson/sendMultipart/SSO/session).
        Provider<BakaraRequest>.value(value: request),
        Provider<CookieRequest>.value(value: request),
      ],
      child: MaterialApp(
        title: 'Bakara Mobile',
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(),
        routes: {
          '/': (context) => showSplash
              ? const AppEntry(app: BakaraShell())
              : const BakaraShell(),
          '/minat-kontak': (context) => const MinatKontakPage(),
          '/tentang': (context) => const TentangPage(),
          '/kebijakan-privasi': (context) => const KebijakanPrivasiPage(),
          '/bantuan': (context) => const BantuanPage(),
        },
        initialRoute: '/',
      ),
    );
  }

  ThemeData _buildTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryNavy,
        brightness: Brightness.light,
        primary: AppColors.primaryNavy,
        secondary: AppColors.accentYellow,
        surface: AppColors.backgroundWhite,
      ),
      scaffoldBackgroundColor: AppColors.backgroundWhite,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: AppColors.primaryNavy,
          fontWeight: FontWeight.w800,
          fontSize: 20,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentYellow,
          foregroundColor: AppColors.primaryNavy,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

/// Shell utama aplikasi — mengelola bottom navigation & drawer state.
class BakaraShell extends StatefulWidget {
  const BakaraShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  /// Mengambil callback pindah tab milik BakaraShell dari widget turunan
  /// (termasuk yang berada di dalam nested Navigator tab Profile).
  static ValueChanged<int>? tabNavigatorOf(BuildContext context) {
    return context.findAncestorStateOfType<_BakaraShellState>()?._onTabTapped;
  }

  @override
  State<BakaraShell> createState() => _BakaraShellState();
}

class _BakaraShellState extends State<BakaraShell> {
  static const _homeTab = 0;
  static const _katalogTab = 1;
  static const _transaksiTab = 2;
  static const _minatTab = 3;
  static const _profileTab = 4;

  late int _currentIndex = widget.initialIndex.clamp(0, 4);
  bool _loggingOut = false;

  final _profileNavigator = GlobalKey<NavigatorState>();
  final ValueNotifier<int> _homeRefresh = ValueNotifier<int>(0);
  final ValueNotifier<int> _katalogRefresh = ValueNotifier<int>(0);
  final ValueNotifier<int> _transaksiRefresh = ValueNotifier<int>(0);
  final ValueNotifier<int> _minatRefresh = ValueNotifier<int>(0);
  final ValueNotifier<int> _notifRefresh = ValueNotifier<int>(0);

  late final BakaraRequest _request = context.read<BakaraRequest>();

  @override
  void initState() {
    super.initState();
    _request.session.addListener(_onSessionChanged);
  }

  /// Sesi berakhir dari tab mana pun: reset navigator Profile ke halaman Masuk.
  void _onSessionChanged() {
    if (!_request.loggedIn) {
      _profileNavigator.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    }
  }

  @override
  void dispose() {
    _request.session.removeListener(_onSessionChanged);
    _homeRefresh.dispose();
    _katalogRefresh.dispose();
    _transaksiRefresh.dispose();
    _minatRefresh.dispose();
    _notifRefresh.dispose();
    super.dispose();
  }

  // Ulasan terkirim dari notifikasi: muat ulang Transaksi agar tombol "Beri Ulasan"
  // berubah menjadi "Lihat Ulasan", dan segarkan badge notifikasi.
  void _onReviewSubmitted() {
    _transaksiRefresh.value++;
    _notifRefresh.value++;
  }

  void _onTabTapped(int index) {
    if (index == _homeTab && _currentIndex != _homeTab) {
      _homeRefresh.value++;
    } else if (index == _katalogTab && _currentIndex != _katalogTab) {
      _katalogRefresh.value++;
    } else if (index == _transaksiTab && _currentIndex != _transaksiTab) {
      _transaksiRefresh.value++;
    } else if (index == _minatTab && _currentIndex != _minatTab) {
      _minatRefresh.value++;
    }
    _notifRefresh.value++;
    setState(() => _currentIndex = index);
  }

  // Tombol Masuk/Keluar di drawer. Belum login -> buka tab Profile (halaman Masuk).
  // Sudah login -> logout sungguhan ke server lalu tampilkan Masuk.
  Future<void> _onAuthChanged() async {
    if (_loggingOut) return;
    final request = context.read<BakaraRequest>();
    final navContext = _profileNavigator.currentContext;
    if (request.session.value && navContext != null) {
      _loggingOut = true;
      try {
        await logoutAndGoToLogin(navContext);
      } finally {
        _loggingOut = false;
      }
    }
    if (mounted) setState(() => _currentIndex = _profileTab);
  }

  // Daftar halaman utama yang dikelola bottom nav
  // Urutan harus sesuai dengan indeks tab di BakaraBottomNav:
  // 0=Home, 1=Katalog, 2=Transaksi, 3=Minat & Kontak, 4=Profile
  List<Widget> get _pages => [
    HomePage(onNavigateTo: _onTabTapped, refreshListenable: _homeRefresh),
    KatalogPage(
      onGoToLogin: () => _onTabTapped(_profileTab),
      refreshListenable: _katalogRefresh,
    ),
    TransaksiPage(
      onGoToLogin: () => _onTabTapped(_profileTab),
      refreshListenable: _transaksiRefresh,
    ),
    MinatKontakPage(
      onGoToLogin: () => _onTabTapped(_profileTab),
      onGoToTransaksi: () => _onTabTapped(_transaksiTab),
      refreshListenable: _minatRefresh,
    ),
    NavigatorPopHandler(
      enabled: _currentIndex == _profileTab,
      onPopWithResult: (_) => _profileNavigator.currentState?.maybePop(),
      child: Navigator(
        key: _profileNavigator,
        onGenerateRoute: (_) => MaterialPageRoute(
          builder: (_) => context.read<BakaraRequest>().loggedIn
              ? const ProfilePage()
              : const LoginPage(),
        ),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final request = context.read<BakaraRequest>();
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,

      // App Bar global
      appBar: BakaraAppBar(
        onNavigateTo: _onTabTapped,
        refreshListenable: _notifRefresh,
        onReviewSubmitted: _onReviewSubmitted,
      ),

      // Drawer navigasi global — ikut berubah saat login/logout
      drawer: ValueListenableBuilder<bool>(
        valueListenable: request.session,
        builder: (context, loggedIn, _) => BakaraDrawer(
          currentIndex: _currentIndex,
          onNavigateTo: _onTabTapped,
          isLoggedIn: loggedIn,
          onAuthChanged: _onAuthChanged,
        ),
      ),

      // Konten halaman aktif — IndexedStack mempertahankan state antar tab
      body: IndexedStack(index: _currentIndex, children: _pages),

      // Floating bottom nav — ditempatkan sebagai bottomNavigationBar
      // agar tidak overlap konten; padding diatur di dalam widget
      bottomNavigationBar: BakaraBottomNav(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}