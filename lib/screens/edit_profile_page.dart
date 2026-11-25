import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../models/profile.dart';
import '../services/api_errors.dart';
import '../services/bakara_request.dart';

/// Ubah profil lewat `PATCH /api/v1/auth/profile/`. Mengembalikan `true`
/// ke halaman sebelumnya jika berhasil disimpan.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.profile});

  final Profile profile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final _fullName = TextEditingController(text: widget.profile.fullName);
  late final _angkatan =
      TextEditingController(text: widget.profile.angkatan?.toString() ?? '');
  late final _whatsapp = TextEditingController(text: widget.profile.whatsapp);
  late final _lineId = TextEditingController(text: widget.profile.lineId);
  late String? _faculty =
      widget.profile.faculty.isEmpty ? null : widget.profile.faculty;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_fullName, _angkatan, _whatsapp, _lineId]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final response = await context.read<BakaraRequest>().patchJson(ApiConfig.profile, {
        'full_name': _fullName.text.trim(),
        'faculty': _faculty ?? '',
        'angkatan': int.tryParse(_angkatan.text.trim()),
        'whatsapp': _whatsapp.text.trim(),
        'line_id': _lineId.text.trim(),
      });
      if (!mounted) return;
      if (response['status'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? 'Profil diperbarui.')),
        );
        Navigator.pop(context, true);
      } else {
        _showError(describeApiError(response, fallback: 'Gagal menyimpan profil.'));
      }
    } catch (e) {
      if (mounted) _showError('Tidak bisa terhubung ke server ($e).');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Profil')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _fullName,
                decoration: const InputDecoration(
                    labelText: 'Nama lengkap', border: OutlineInputBorder()),
              ),
              gap,
              DropdownButtonFormField<String>(
                initialValue: _faculty,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'Fakultas', border: OutlineInputBorder()),
                items: Profile.faculties.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _faculty = v),
              ),
              gap,
              TextFormField(
                controller: _angkatan,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Angkatan (mis. 2025)', border: OutlineInputBorder()),
                validator: (v) => (v != null && v.trim().isNotEmpty &&
                        int.tryParse(v.trim()) == null)
                    ? 'Harus berupa angka'
                    : null,
              ),
              gap,
              TextFormField(
                controller: _whatsapp,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp', border: OutlineInputBorder()),
              ),
              gap,
              TextFormField(
                controller: _lineId,
                decoration: const InputDecoration(
                    labelText: 'ID LINE (opsional)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(height: 20, width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
