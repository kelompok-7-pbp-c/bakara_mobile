import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../models/profile.dart';
import '../services/api_errors.dart';
import '../services/bakara_request.dart';
import 'edit_profile_page.dart';
import 'login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<Profile> _profile;

  @override
  void initState() {
    super.initState();
    _profile = _fetch();
  }

  Future<Profile> _fetch() async {
    final response = await context.read<BakaraRequest>().get(ApiConfig.profile);
    if (response is Map && response['status'] == true) {
      return Profile.fromJson(Map<String, dynamic>.from(response['profile']));
    }
    throw Exception(describeApiError(response, fallback: 'Gagal memuat profil.'));
  }

  void _reload() => setState(() => _profile = _fetch());

  Future<void> _logout() async {
    final request = context.read<BakaraRequest>();
    final response = await request.logout(ApiConfig.logout);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(describeApiError(response, fallback: 'Logout berhasil.'))),
    );
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
  }

  Future<void> _edit(Profile profile) async {
    final changed = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => EditProfilePage(profile: profile)));
    if (changed == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), tooltip: 'Keluar', onPressed: _logout),
        ],
      ),
      body: FutureBuilder<Profile>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(snapshot.error.toString().replaceFirst('Exception: ', ''),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _reload, child: const Text('Coba lagi')),
                ]),
              ),
            );
          }
          final p = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundImage: p.photo != null ? NetworkImage(p.photo!) : null,
                  child: p.photo == null ? const Icon(Icons.person, size: 48) : null,
                ),
                const SizedBox(height: 12),
                Text(p.fullName.isEmpty ? p.username : p.fullName,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge),
                Text('@${p.username} · ${p.email}', textAlign: TextAlign.center),
                if (!p.isComplete)
                  Card(
                    margin: const EdgeInsets.only(top: 16),
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Profil belum lengkap. Lengkapi nama, fakultas, '
                          'angkatan, dan WhatsApp agar bisa bertransaksi.'),
                    ),
                  ),
                const SizedBox(height: 16),
                _row('Fakultas', p.facultyName),
                _row('Angkatan', p.angkatan?.toString() ?? ''),
                _row('WhatsApp', p.whatsapp),
                _row('ID LINE', p.lineId),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _edit(p),
                  icon: const Icon(Icons.edit),
                  label: const Text('Ubah profil'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _row(String label, String value) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: Text(value.isEmpty ? '-' : value),
      );
}
