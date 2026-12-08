import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../main.dart';
import '../screens/bantuan_page.dart';
import '../screens/kebijakan_privasi_page.dart';
import '../screens/tentang_page.dart';

/// Linked footer cepat ke halaman informasi 
class InfoFooterLinks extends StatelessWidget {
  const InfoFooterLinks({super.key});

  void _open(BuildContext context, Widget Function(ValueChanged<int>?) builder) {
    final onNavigateToTab = BakaraShell.tabNavigatorOf(context);
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => builder(onNavigateToTab)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          const Divider(color: AppColors.borderLight, height: 1),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              _FooterLink(
                label: 'Tentang Kami',
                onTap: () => _open(
                  context,
                  (onNav) => TentangPage(onNavigateToTab: onNav),
                ),
              ),
              const _FooterDot(),
              _FooterLink(
                label: 'Kebijakan Privasi',
                onTap: () => _open(
                  context,
                  (onNav) => KebijakanPrivasiPage(onNavigateToTab: onNav),
                ),
              ),
              const _FooterDot(),
              _FooterLink(
                label: 'Bantuan',
                onTap: () => _open(
                  context,
                  (onNav) => BantuanPage(onNavigateToTab: onNav),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondarySlate,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _FooterDot extends StatelessWidget {
  const _FooterDot();

  @override
  Widget build(BuildContext context) {
    return const Text(
      '•',
      style: TextStyle(
        color: AppColors.textSecondarySlate,
        fontSize: 12,
      ),
    );
  }
}