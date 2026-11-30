import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';
import '../models/profile.dart';
import '../services/bakara_request.dart';
import '../theme/bakara_theme.dart';
import '../widgets/bakara_widgets.dart';
import 'edit_profile_page.dart';
import 'login_page.dart';
import 'navigation.dart';

/// Sama dengan templates/profil.html di web.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.messages = const []});

  final List<FlashMessage> messages;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Profile? _profile;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Tampilkan dulu data dari respons login, lalu segarkan dari server.
    final cached = context.read<BakaraRequest>().jsonData['profile'];
    if (cached is Map) _profile = Profile.fromJson(Map<String, dynamic>.from(cached));
    _load();
  }

  Future<void> _load() async {
    final request = context.read<BakaraRequest>();
    try {
      final response = await request.get(ApiConfig.profile);
      if (!mounted) return;
      if (response is Map && response['status'] == true) {
        setState(() {
          _profile = Profile.fromJson(Map<String, dynamic>.from(response['profile']));
          _error = null;
        });
      } else {
        // Sesi habis: sama seperti @login_required di web.
        request.loggedIn = false;
        goTo(context, const LoginPage());
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Tidak dapat terhubung ke server Bakara.');
    }
  }

  Future<void> _openWhatsapp(String link) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa membuka WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final header = BakaraHeader(
      username: p?.username ?? '',
      photoUrl: p?.photo,
      onLogout: () => logoutAndGoToLogin(context),
      onAvatar: _load,
    );

    if (p == null) {
      return AuthPage(header: header, messages: widget.messages, children: [
        if (_error == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          BakaraAlert(FlashMessage.error(_error!)),
          BakaraButton(label: 'Coba lagi', onPressed: _load),
        ],
      ]);
    }

    return AuthPage(
      header: header,
      messages: [...widget.messages, if (_error != null) FlashMessage.error(_error!)],
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ProfileAvatar(username: p.username, photoUrl: p.photo),
          ),
        ),
        AuthTitle('Profil Saya', '@${p.username} · ${p.email}'),
        if (!p.isComplete)
          const BakaraAlert(FlashMessage.info('Profil kamu belum lengkap. Yuk lengkapi dulu!')),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(children: [
            _row('Nama lengkap', p.fullName),
            _row('Fakultas', p.facultyName),
            _row('Angkatan', p.angkatan?.toString() ?? ''),
            _row('WhatsApp', p.whatsapp,
                onTap: p.whatsapp.isEmpty || p.whatsappLink.isEmpty
                    ? null
                    : () => _openWhatsapp(p.whatsappLink)),
            _row('ID LINE', p.lineId),
          ]),
        ),
        BakaraButton(
          label: p.isComplete ? 'Edit Profil' : 'Lengkapi Profil',
          onPressed: () => goTo(context, EditProfilePage(profile: p)),
        ),
      ],
    );
  }

  /// `.profile-row`: label di kiri, nilai tebal di kanan, "—" bila kosong.
  Widget _row(String label, String value, {VoidCallback? onTap}) {
    final text = Text(
      value.isEmpty ? '—' : value,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: BakaraColors.primary,
        decoration: onTap != null ? TextDecoration.underline : null,
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: BakaraColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: BakaraColors.secondary)),
          const SizedBox(width: 16),
          Expanded(
            child: onTap == null
                ? text
                : Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(onTap: onTap, child: text),
                  ),
          ),
        ],
      ),
    );
  }
}
