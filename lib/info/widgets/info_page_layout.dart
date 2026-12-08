import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';

/// Alamat email kontak resmi tim Bakara.
const String bakaraContactEmail = 'james.adi@ui.ac.id';

/// Item untuk daftar isi (TOC) quick-jump di bagian atas halaman informasi.
class InfoTocItem {
  const InfoTocItem({
    required this.label,
    required this.sectionKey,
  });

  final String label;
  final GlobalKey sectionKey;
}

/// Membuka aplikasi email menuju kontak tim Bakara dengan fallback SnackBar.
Future<void> launchBakaraEmail(BuildContext context) async {
  final uri = Uri(scheme: 'mailto', path: bakaraContactEmail);
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Tidak dapat membuka aplikasi email. Hubungi $bakaraContactEmail.',
        ),
      ),
    );
  }
}

/// Menutup halaman informasi hingga kembali ke shell utama lalu pindah ke tab tujuan.
void navigateToBakaraTab(
  BuildContext context,
  ValueChanged<int>? onNavigateToTab,
  int tabIndex,
) {
  Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
  onNavigateToTab?.call(tabIndex);
}

/// Kerangka halaman informasi (Tentang Kami, Kebijakan Privasi, Bantuan).
class InfoPageScaffold extends StatelessWidget {
  const InfoPageScaffold({
    super.key,
    required this.appBarTitle,
    required this.eyebrow,
    required this.title,
    required this.introParagraphs,
    required this.sections,
    this.updatedLabel,
    this.ctaLabel,
    this.onCtaPressed,
    this.tocTitle = 'Di halaman ini',
    this.tocItems = const [],
  });

  final String appBarTitle;
  final String eyebrow;
  final String title;
  final List<String> introParagraphs;
  final List<Widget> sections;
  final String? updatedLabel;
  final String? ctaLabel;
  final VoidCallback? onCtaPressed;
  final String tocTitle;
  final List<InfoTocItem> tocItems;

  void _scrollToSection(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.04,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.primaryNavy),
        title: Text(
          appBarTitle,
          style: const TextStyle(
            color: AppColors.primaryNavy,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.borderLight,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Card
              _InfoHeaderCard(
                eyebrow: eyebrow,
                title: title,
                introParagraphs: introParagraphs,
                updatedLabel: updatedLabel,
                ctaLabel: ctaLabel,
                onCtaPressed: onCtaPressed,
              ),

              // Daftar Isi (Quick-Jump Chips)
              if (tocItems.isNotEmpty) ...[
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 8),
                  child: Text(
                    tocTitle,
                    style: const TextStyle(
                      color: AppColors.textSecondarySlate,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < tocItems.length; i++) ...[
                        _TocChip(
                          label: '${i + 1}. ${tocItems[i].label}',
                          onTap: () => _scrollToSection(tocItems[i].sectionKey),
                        ),
                        if (i != tocItems.length - 1) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Daftar Section Utama
              for (var i = 0; i < sections.length; i++) ...[
                sections[i],
                if (i != sections.length - 1) const SizedBox(height: 14),
              ],

              // Footer Mini
              const SizedBox(height: 24),
              const Divider(color: AppColors.borderLight, height: 1),
              const SizedBox(height: 16),
              const Text(
                '© 2026 Bakara. Kelompok 7 PBP C',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondarySlate,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoHeaderCard extends StatelessWidget {
  const _InfoHeaderCard({
    required this.eyebrow,
    required this.title,
    required this.introParagraphs,
    this.updatedLabel,
    this.ctaLabel,
    this.onCtaPressed,
  });

  final String eyebrow;
  final String title;
  final List<String> introParagraphs;
  final String? updatedLabel;
  final String? ctaLabel;
  final VoidCallback? onCtaPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.backgroundWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.softCreamBadge,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.accentYellow.withAlpha(90)),
            ),
            child: Text(
              eyebrow,
              style: const TextStyle(
                color: AppColors.primaryNavy,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < introParagraphs.length; i++) ...[
            Text(
              introParagraphs[i],
              style: const TextStyle(
                color: AppColors.textSecondarySlate,
                fontSize: 14,
                height: 1.55,
              ),
            ),
            if (i != introParagraphs.length - 1) const SizedBox(height: 10),
          ],
          if (updatedLabel != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.backgroundLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondarySlate,
                  ),
                  children: [
                    const TextSpan(
                      text: 'Terakhir diperbarui: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryNavy,
                      ),
                    ),
                    TextSpan(text: updatedLabel),
                  ],
                ),
              ),
            ),
          ],
          if (ctaLabel != null && onCtaPressed != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onCtaPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentYellow,
                  foregroundColor: AppColors.primaryNavy,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: Text(
                  ctaLabel!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TocChip extends StatelessWidget {
  const _TocChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.backgroundWhite,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu untuk satu bagian/section konten informasi.
class InfoSectionCard extends StatelessWidget {
  const InfoSectionCard({
    super.key,
    required this.title,
    required this.children,
    this.highlighted = false,
  });

  final String title;
  final List<Widget> children;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.softCreamBadge : AppColors.backgroundWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlighted
              ? AppColors.accentYellow.withAlpha(110)
              : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

/// Paragraf standar untuk konten halaman informasi.
class InfoParagraph extends StatelessWidget {
  const InfoParagraph(
    this.text, {
    super.key,
    this.bottomSpacing = 10,
  });

  final String text;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondarySlate,
          fontSize: 14,
          height: 1.55,
        ),
      ),
    );
  }
}

/// Item daftar bullet
class InfoBulletItem extends StatelessWidget {
  const InfoBulletItem({
    super.key,
    this.boldPrefix,
    required this.text,
    this.bottomSpacing = 8,
  });

  final String? boldPrefix;
  final String text;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(top: 8, right: 10),
            decoration: const BoxDecoration(
              color: AppColors.primaryNavy,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  color: AppColors.textSecondarySlate,
                  fontSize: 14,
                  height: 1.55,
                ),
                children: [
                  if (boldPrefix != null)
                    TextSpan(
                      text: boldPrefix,
                      style: const TextStyle(
                        color: AppColors.primaryNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  TextSpan(text: text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Accordion FAQ 
class InfoFaqTile extends StatelessWidget {
  const InfoFaqTile({
    super.key,
    required this.question,
    required this.children,
    this.initiallyExpanded = false,
  });

  final String question;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.backgroundLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderLight),
        ),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            iconColor: AppColors.primaryNavy,
            collapsedIconColor: AppColors.textSecondarySlate,
            title: Text(
              question,
              style: const TextStyle(
                color: AppColors.primaryNavy,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Tombol tautan ringkas untuk navigasi antar fitur atau membuka email kontak.
class InfoActionLink extends StatelessWidget {
  const InfoActionLink({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: AppColors.primaryNavy),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.primaryNavy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.primaryNavy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}