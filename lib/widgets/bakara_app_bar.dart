import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'bakara_notification_sheet.dart';

// App Bar kustom Bakara Mobile
class BakaraAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BakaraAppBar({super.key, this.onNavigateTo});

  final ValueChanged<int>? onNavigateTo;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.backgroundWhite,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.shadowColor,
      surfaceTintColor: Colors.transparent,

      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu, color: AppColors.primaryNavy),
          tooltip: 'Menu',
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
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
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.primaryNavy,
          ),
          tooltip: 'Notifikasi',
          onPressed: () => BakaraNotificationSheet.show(
            context,
            onNavigateTo: onNavigateTo,
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}