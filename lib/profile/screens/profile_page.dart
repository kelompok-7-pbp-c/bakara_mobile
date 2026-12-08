import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/profile.dart';
import '../../services/api_errors.dart';
import '../../services/bakara_request.dart';
import '../../core/theme/bakara_theme.dart';
import '../../widgets/bakara_widgets.dart';
import 'edit_profile_page.dart';
import '../../auth/screens/login_page.dart';
import '../../auth/auth_navigation.dart';
import '../../review/screens/my_reviews_page.dart';

import '../../info/widgets/info_footer_links.dart';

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
  bool _visible = true;
  bool _openingEdit = false;

  @override
  void initState() {
    super.initState();
    // Tampilkan dulu profil tersimpan (juga saat offline), lalu segarkan.
    final cached = context.read<BakaraRequest>().cachedProfile;
    try {
      if (cached != null) _profile = Profile.fromJson(cached);
    } catch (_) {
      // Cache rusak atau dari versi lama: tunggu data server.
    }
    _load();
  }

  /// Tab Profile dibuka lagi: ambil data terbaru, mis. setelah diedit di web.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = Visibility.of(context);
    if (visible && !_visible) _load();
    _visible = visible;
  }

  /// Segarkan dulu supaya form tidak menimpa perubahan terbaru dari web.
  Future<void> _edit() async {
    if (_openingEdit) return;
    setState(() => _openingEdit = true);
    final request = context.read<BakaraRequest>();
    await _load().timeout(const Duration(seconds: 3), onTimeout: () {});
    if (!mounted) return;
    setState(() => _openingEdit = false);
    if (request.loggedIn) goTo(context, EditProfilePage(profile: _profile!));
  }

  Future<void> _load() async {
    final request = context.read<BakaraRequest>();
    try {
      final profile = await request.fetchProfile();
      if (!mounted) return;
      if (profile != null) {
        setState(() {
          _profile = Profile.fromJson(profile);
          _error = null;
        });
      } else if (!request.loggedIn) {
        // Sesi habis: sama seperti @login_required di web.
        goTo(context, const LoginPage());
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Tidak dapat terhubung ke server Bakara.');
    }
  }

  Future<void> _deactivate(String username) async {
    final navigator = Navigator.of(context);
    final message = await showDialog<String>(
      context: context,
      builder: (_) => _DeactivateDialog(
        username: username,
        request: context.read<BakaraRequest>(),
      ),
    );
    if (message != null && navigator.mounted) {
      goTo(navigator.context, LoginPage(messages: [FlashMessage.info(message)]));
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
    if (p == null) {
      return AuthPage(messages: widget.messages, children: [
        if (_error == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          BakaraAlert(FlashMessage.error(_error!)),
          BakaraButton(label: 'Coba lagi', onPressed: _load),
        ],
      ]);
    }

    return AuthPage(
      onRefresh: _load,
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
          onPressed: _openingEdit ? null : _edit,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => goTo(context, const MyReviewsPage()),
            icon: const Icon(Icons.star_outline_rounded, size: 18),
            label: const Text('Rating & Ulasan'),
          ),
        ),
        AuthSwitch(link: 'Nonaktifkan akun', onTap: () => _deactivate(p.username)),
        const InfoFooterLinks(),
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

/// Konfirmasi dengan mengetik username supaya akun tidak nonaktif karena
/// salah ketuk. Ditutup dengan pesan server jika berhasil.
class _DeactivateDialog extends StatefulWidget {
  const _DeactivateDialog({required this.username, required this.request});

  final String username;
  final BakaraRequest request;

  @override
  State<_DeactivateDialog> createState() => _DeactivateDialogState();
}

class _DeactivateDialogState extends State<_DeactivateDialog> {
  final _confirm = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    String? error;
    try {
      final response = await widget.request.deactivateAccount(_confirm.text.trim());
      if (response is Map && response['status'] == true) {
        if (mounted) Navigator.of(context).pop(response['message'].toString());
        return;
      }
      error = describeApiError(response);
    } catch (_) {
      error = 'Tidak dapat terhubung ke server Bakara.';
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = !_loading && _confirm.text.trim() == widget.username;
    return PopScope(
      canPop: !_loading,
      child: AlertDialog(
      scrollable: true,
      title: const Text('Nonaktifkan akun?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kamu tidak bisa masuk lagi dengan akun ini, termasuk lewat SSO UI. '
              'Ketik "${widget.username}" untuk melanjutkan.'),
          const SizedBox(height: 12),
          TextField(
            controller: _confirm,
            autocorrect: false,
            enabled: !_loading,
            decoration: InputDecoration(labelText: 'Username', errorText: _error, errorMaxLines: 3),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: ready ? _submit : null,
          style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
          child: Text(_loading ? 'Memproses…' : 'Nonaktifkan'),
        ),
      ],
      ),
    );
  }
}
