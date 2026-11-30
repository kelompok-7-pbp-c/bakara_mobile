import 'package:flutter/material.dart';

import '../theme/bakara_theme.dart';

/// Pesan seperti Django messages di web (`.alert-success`, `.alert-error`, ...).
class FlashMessage {
  const FlashMessage(this.level, this.text);

  const FlashMessage.success(this.text) : level = 'success';
  const FlashMessage.error(this.text) : level = 'error';
  const FlashMessage.info(this.text) : level = 'info';
  const FlashMessage.warning(this.text) : level = 'warning';

  final String level;
  final String text;
}

/// `.alert` — kotak pesan dengan garis tebal di kiri.
class BakaraAlert extends StatelessWidget {
  const BakaraAlert(this.message, {super.key});

  final FlashMessage message;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color line) = switch (message.level) {
      'success' => (const Color(0xFFE8F5E9), BakaraColors.success, BakaraColors.success),
      'error' || 'danger' => (const Color(0xFFFFEBEE), BakaraColors.error, BakaraColors.error),
      'warning' => (const Color(0xFFFFF3E0), const Color(0xFFE65100), const Color(0xFFFF9800)),
      _ => (BakaraColors.accentLight, BakaraColors.primary, BakaraColors.accentGold),
    };
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: line, width: 3)),
      ),
      child: Text(message.text,
          style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w500)),
    );
  }
}

/// Lingkaran foto profil (`.profile-photo`): foto, atau huruf pertama username.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.username,
    this.photoUrl,
    this.size = 96,
    this.goldBorder = true,
  });

  final String username;
  final String? photoUrl;
  final double size;
  final bool goldBorder;

  @override
  Widget build(BuildContext context) {
    final initial = username.isEmpty ? '?' : username[0].toUpperCase();
    final fallback = Center(
      child: Text(initial,
          style: TextStyle(
            fontFamily: BakaraFonts.heading,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.375,
            color: BakaraColors.surface,
          )),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: BakaraColors.primary,
        border: goldBorder ? Border.all(color: BakaraColors.accentGold, width: 3) : null,
      ),
      child: photoUrl == null
          ? fallback
          : Image.network(photoUrl!,
              fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
    );
  }
}

/// Header seperti `.site-header` di web: logo, lalu tombol Keluar + avatar
/// (sudah login) atau tombol Masuk (belum login).
class BakaraHeader extends StatelessWidget implements PreferredSizeWidget {
  const BakaraHeader({
    super.key,
    this.username,
    this.photoUrl,
    this.onLogin,
    this.onLogout,
    this.onAvatar,
  });

  /// `null` berarti belum login.
  final String? username;
  final String? photoUrl;
  final VoidCallback? onLogin;
  final VoidCallback? onLogout;
  final VoidCallback? onAvatar;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final loggedIn = username != null;
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Image.asset('assets/images/logo-bakara.png',
          height: 26, semanticLabel: 'Bakara'),
      actions: [
        _NavButton(
          label: loggedIn ? 'Keluar' : 'Masuk',
          onPressed: loggedIn ? onLogout : onLogin,
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: loggedIn ? 'Profil saya' : 'Masuk atau Daftar',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: loggedIn ? onAvatar : onLogin,
            child: loggedIn
                ? ProfileAvatar(
                    username: username!, photoUrl: photoUrl, size: 36, goldBorder: false)
                : Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                        color: BakaraColors.primary, shape: BoxShape.circle),
                    child: const Icon(Icons.person_outline,
                        size: 18, color: BakaraColors.surface),
                  ),
          ),
        ),
        const SizedBox(width: 16),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: BakaraColors.accentGold,
        foregroundColor: BakaraColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        minimumSize: const Size(0, 40),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
            fontFamily: BakaraFonts.body, fontWeight: FontWeight.w600, fontSize: 14),
      ),
      child: Text(label),
    );
  }
}

/// `.auth-page` + `.auth-card`, dengan pesan (messages) di atas kartu.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.header,
    required this.children,
    this.messages = const [],
  });

  final PreferredSizeWidget header;
  final List<Widget> children;
  final List<FlashMessage> messages;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 480;
    return Scaffold(
      appBar: header,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: narrow ? 24 : 64),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final m in messages) BakaraAlert(m),
                  if (messages.isNotEmpty) const SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.all(narrow ? 24 : 40),
                    decoration: BoxDecoration(
                      color: BakaraColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: BakaraColors.border),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x1F1E3A5F), blurRadius: 16, offset: Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `.auth-card h1` + `.auth-subtitle`.
class AuthTitle extends StatelessWidget {
  const AuthTitle(this.title, this.subtitle, {super.key, this.center = false});

  final String title;
  final String subtitle;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final align = center ? TextAlign.center : TextAlign.start;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Text(title,
              textAlign: align,
              style: const TextStyle(
                fontFamily: BakaraFonts.heading,
                fontWeight: FontWeight.w700,
                fontSize: 28,
                height: 1.2,
                color: BakaraColors.primary,
              )),
          const SizedBox(height: 4),
          Text(subtitle,
              textAlign: align,
              style: const TextStyle(color: BakaraColors.secondary, fontSize: 16, height: 1.6)),
        ],
      ),
    );
  }
}

/// `.form-group`: label, input, teks bantuan, dan pesan error di bawahnya.
class FormGroup extends StatelessWidget {
  const FormGroup({
    super.key,
    required this.label,
    required this.child,
    this.help = const [],
    this.errors = const [],
  });

  final String label;
  final Widget child;
  final List<String> help;
  final List<String> errors;

  @override
  Widget build(BuildContext context) {
    const helpStyle = TextStyle(fontSize: 12, color: BakaraColors.secondary, height: 1.5);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 14, color: BakaraColors.primary)),
          const SizedBox(height: 4),
          child,
          if (help.length == 1) ...[
            const SizedBox(height: 4),
            Text(help.first, style: helpStyle),
          ],
          if (help.length > 1) ...[
            const SizedBox(height: 4),
            for (final h in help) Text('•  $h', style: helpStyle),
          ],
          for (final e in errors) ...[
            const SizedBox(height: 4),
            Text(e, style: const TextStyle(fontSize: 13, color: BakaraColors.error)),
          ],
        ],
      ),
    );
  }
}

/// `.btn .btn-primary .btn-block` (kuning) atau `.btn-ghost` (bergaris).
class BakaraButton extends StatelessWidget {
  const BakaraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.ghost = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool ghost;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    const text = TextStyle(fontFamily: BakaraFonts.body, fontWeight: FontWeight.w600, fontSize: 14);
    const padding = EdgeInsets.symmetric(horizontal: 22, vertical: 12);
    const minSize = Size.fromHeight(44); // tinggi .btn di web (padding 10px + line-height 1.6)
    final child = loading
        ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: BakaraColors.primary))
        : Text(label);
    final button = ghost
        ? OutlinedButton(
            onPressed: loading ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: BakaraColors.primary,
              side: const BorderSide(color: BakaraColors.border, width: 1.5),
              shape: const StadiumBorder(),
              padding: padding,
              minimumSize: minSize,
              textStyle: text,
            ),
            child: child,
          )
        : FilledButton(
            onPressed: loading ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: BakaraColors.accentGold,
              foregroundColor: BakaraColors.primary,
              disabledBackgroundColor: BakaraColors.accentGold.withValues(alpha: 0.6),
              disabledForegroundColor: BakaraColors.primary,
              shadowColor: const Color(0x59FFC445),
              elevation: 2,
              shape: const StadiumBorder(),
              padding: padding,
              minimumSize: minSize,
              textStyle: text,
            ),
            child: child,
          );
    return Padding(padding: const EdgeInsets.only(top: 8), child: button);
  }
}

/// `.auth-divider` — garis dengan tulisan "atau" di tengah.
class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 24, bottom: 8),
      child: Row(children: [
        Expanded(child: Divider(color: BakaraColors.border, height: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text('atau', style: TextStyle(fontSize: 13, color: BakaraColors.secondary)),
        ),
        Expanded(child: Divider(color: BakaraColors.border, height: 1)),
      ]),
    );
  }
}

/// `.auth-switch` — teks kecil di tengah dengan tautan tebal.
class AuthSwitch extends StatelessWidget {
  const AuthSwitch({super.key, this.text = '', required this.link, required this.onTap});

  final String text;
  final String link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (text.isNotEmpty) ...[
            Text(text, style: const TextStyle(fontSize: 14, color: BakaraColors.secondary)),
            const SizedBox(width: 4),
          ],
          InkWell(
            onTap: onTap,
            child: Text(link,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: BakaraColors.primary)),
          ),
        ],
      ),
    );
  }
}
