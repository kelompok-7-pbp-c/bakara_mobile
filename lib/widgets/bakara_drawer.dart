import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../info/screens/bantuan_page.dart';
import '../info/screens/kebijakan_privasi_page.dart';
import '../info/screens/tentang_page.dart';
import '../review/screens/my_reviews_page.dart';

// Drawer navigasi utama Bakara Mobile.

// Menampilkan navigasi ke semua modul utama beserta
// penanda halaman aktif dan tombol Login / Logout yang jelas.
class BakaraDrawer extends StatelessWidget {
  /// Indeks tab aktif saat ini (mengikuti BakaraBottomNav).
  final int currentIndex;

  // Callback untuk navigasi tab (index sesuai BakaraBottomNav).
  final ValueChanged<int> onNavigateTo;

  // Status login (dari BakaraRequest.session).
  final bool isLoggedIn;

  // Dipanggil saat tombol Masuk/Keluar ditekan. Shell membuka halaman Masuk
  // di tab Profile, atau logout ke server jika sedang login.
  final VoidCallback onAuthChanged;

  const BakaraDrawer({
    super.key,
    required this.currentIndex,
    required this.onNavigateTo,
    required this.isLoggedIn,
    required this.onAuthChanged,
  });

  void _openInfoPage(BuildContext context, Widget page) {
    final navigator = Navigator.of(context, rootNavigator: true);
    Navigator.pop(context);
    navigator.push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.backgroundWhite,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Header Drawer
                  _DrawerHeader(isLoggedIn: isLoggedIn),

                  const Divider(color: AppColors.borderLight, height: 1),
                  const SizedBox(height: 8),

                  // Navigasi utama
                  _DrawerItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Beranda',
                    isSelected: currentIndex == 0,
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateTo(0);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.shopping_bag_outlined,
                    activeIcon: Icons.shopping_bag_rounded,
                    label: 'Katalog',
                    isSelected: currentIndex == 1,
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateTo(1);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    label: 'Transaksi',
                    isSelected: currentIndex == 2,
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateTo(2);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.handshake_outlined,
                    activeIcon: Icons.handshake_rounded,
                    label: 'Minat & Kontak',
                    isSelected: currentIndex == 3,
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateTo(3);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.star_outline_rounded,
                    activeIcon: Icons.star_rounded,
                    label: 'Rating & Ulasan',
                    isSelected: false,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MyReviewsPage(),
                        ),
                      );
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    label: 'Profile',
                    isSelected: currentIndex == 4,
                    onTap: () {
                      Navigator.pop(context);
                      onNavigateTo(4);
                    },
                  ),

                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: Divider(color: AppColors.borderLight, height: 1),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 8, 20, 4),
                    child: Text(
                      'INFORMASI',
                      style: TextStyle(
                        color: AppColors.textSecondarySlate,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  _DrawerItem(
                    icon: Icons.help_outline_rounded,
                    activeIcon: Icons.help_rounded,
                    label: 'Bantuan',
                    isSelected: false,
                    onTap: () => _openInfoPage(
                      context,
                      BantuanPage(onNavigateToTab: onNavigateTo),
                    ),
                  ),
                  _DrawerItem(
                    icon: Icons.info_outline_rounded,
                    activeIcon: Icons.info_rounded,
                    label: 'Tentang Kami',
                    isSelected: false,
                    onTap: () => _openInfoPage(
                      context,
                      TentangPage(onNavigateToTab: onNavigateTo),
                    ),
                  ),
                  _DrawerItem(
                    icon: Icons.privacy_tip_outlined,
                    activeIcon: Icons.privacy_tip_rounded,
                    label: 'Kebijakan Privasi',
                    isSelected: false,
                    onTap: () => _openInfoPage(
                      context,
                      KebijakanPrivasiPage(onNavigateToTab: onNavigateTo),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),

            const Divider(color: AppColors.borderLight, height: 1),
            const SizedBox(height: 8),

            // Tombol Login / Logout
            if (!isLoggedIn)
              _AuthButton(
                label: 'Masuk (Login)',
                icon: Icons.login_rounded,
                color: AppColors.accentYellow,
                textColor: AppColors.primaryNavy,
                onTap: () {
                  Navigator.pop(context);
                  onAuthChanged();
                },
              )
            else
              _AuthButton(
                label: 'Keluar (Logout)',
                icon: Icons.logout_rounded,
                color: AppColors.primaryNavy,
                textColor: Colors.white,
                onTap: () {
                  Navigator.pop(context);
                  onAuthChanged();
                },
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// Sub-widget internal

class _DrawerHeader extends StatelessWidget {
  final bool isLoggedIn;

  const _DrawerHeader({required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            'assets/images/logo-bakara.webp',
            height: 42,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            errorBuilder: (context, error, stackTrace) => const Text(
              'Bakara',
              style: TextStyle(
                color: AppColors.primaryNavy,
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isLoggedIn
                ? 'Selamat datang kembali!'
                : 'Berbagi Barang, Menguatkan Sesama\nuntuk Mahasiswa UI',
            style: const TextStyle(
              color: AppColors.textSecondarySlate,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        isSelected ? AppColors.primaryNavy : AppColors.textSecondarySlate;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        leading: Icon(
          isSelected ? activeIcon : icon,
          color: color,
          size: 22,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 15,
          ),
        ),
        selected: isSelected,
        selectedTileColor: AppColors.softCreamBadge,
        tileColor: Colors.transparent,
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _AuthButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  const _AuthButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: textColor,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 0,
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}