import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../models/profile.dart';
import '../../services/api_errors.dart';
import '../../services/bakara_request.dart';
import '../../core/theme/bakara_theme.dart';
import '../../widgets/bakara_widgets.dart';
import '../../auth/auth_navigation.dart';
import '../../auth/screens/login_page.dart';
import '../../auth/validators.dart';
import 'profile_page.dart';

/// Sama dengan templates/profil_edit.html (ProfileForm) di web. Dikirim
/// sebagai multipart seperti form web, jadi validasi & pesan error identik.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.profile});

  final Profile profile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final _fullName = TextEditingController(text: widget.profile.fullName);
  late final _angkatan = TextEditingController(text: widget.profile.angkatan?.toString() ?? '');
  late final _whatsapp = TextEditingController(text: widget.profile.whatsapp);
  late final _lineId = TextEditingController(text: widget.profile.lineId);
  late String? _faculty = 
      Profile.faculties.containsKey(widget.profile.faculty) ? widget.profile.faculty : null;
  ApiErrors _errors = ApiErrors.empty;
  bool _saving = false;

  // Foto baru (belum terkirim sampai tombol Simpan ditekan).
  Uint8List? _photoBytes;
  String? _photoName;
  List<String> _photoErrors = const [];

  /// Sama dengan ProfileForm: JPG/PNG/WEBP, maksimal 2 MB.
  static const _maxPhotoBytes = 2 * 1024 * 1024;
  static const _photoExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  final _debouncer = FieldDebouncer();
  static const _fields = ['full_name', 'faculty', 'angkatan', 'whatsapp', 'line_id'];

  String? _validate(String field) => switch (field) {
    'full_name' => Validators.fullName(_fullName.text),
    'faculty' => Validators.faculty(_faculty),
    'angkatan' => Validators.angkatan(_angkatan.text),
    'whatsapp' => Validators.whatsapp(_whatsapp.text),
    _ => Validators.lineId(_lineId.text),
  };

  /// Cek field setelah pengguna berhenti mengetik.
  void _onChanged(String field) => _debouncer.run(field, () {
    if (mounted) setState(() => _errors = _errors.withField(field, _validate(field)));
  });

  @override
  void dispose() {
    _debouncer.cancel();
    for (final c in [_fullName, _angkatan, _whatsapp, _lineId]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        // Perkecil di perangkat supaya foto kamera tidak melebihi 2 MB.
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 85,
      );
    } catch (_) {
      file = null;
    }
    if (file == null || !mounted) return;
    final ext = file.name.contains('.') ? file.name.split('.').last.toLowerCase() : '';
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      if (mounted) setState(() => _photoErrors = const ['Foto tidak bisa dibaca. Pilih foto lain.']);
      return;
    }
    if (!mounted) return;
    setState(() {
      _photoErrors = !_photoExtensions.contains(ext)
          ? const ['Foto harus berformat JPG, PNG, atau WEBP.']
          : bytes.length > _maxPhotoBytes
          ? const ['Ukuran foto maksimal 2 MB.']
          : const [];
      if (_photoErrors.isEmpty) {
        _photoBytes = bytes;
        _photoName = file!.name;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    _debouncer.cancel();
    final invalid = {for (final f in _fields) f: ?_validate(f)};
    if (invalid.isNotEmpty) {
      setState(
        () => _errors = ApiErrors({
          for (final e in invalid.entries) e.key: [e.value],
        }, const []),
      );
      return;
    }
    final request = context.read<BakaraRequest>();
    setState(() {
      _saving = true;
      _errors = ApiErrors.empty;
    });
    try {
      final response = await request.sendMultipart(
        'PATCH',
        ApiConfig.profile,
        fields: {
          'full_name': _fullName.text,
          'faculty': _faculty ?? '',
          'angkatan': _angkatan.text.trim(),
          'whatsapp': _whatsapp.text,
          'line_id': _lineId.text,
        },
        files: {if (_photoBytes != null) 'photo': (_photoName!, _photoBytes!)},
      );
      if (!mounted) return;
      if (!request.loggedIn) {
        goTo(context, const LoginPage());
        return;
      }
      if (response is Map && response['status'] == true) {
        request.saveProfile(Map<String, dynamic>.from(response['profile'] as Map));
        goTo(context, ProfilePage(messages: [FlashMessage.success('${response['message'] ?? 'Profil berhasil diperbarui.'}')]));
        return;
      }
      setState(() => _errors = ApiErrors.fromResponse(response));
    } catch (_) {
      if (mounted) {
        setState(() => _errors = ApiErrors(const {}, ['Tidak dapat terhubung ke server Bakara.']));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _cancel() {
    if (!_saving) goTo(context, const ProfilePage());
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return AuthPage(
      wide: true,
      onBack: _cancel,
      children: [
        const AuthTitle('Edit Profil', 'Lengkapi data diri kamu.'),
        for (final e in _errors.general) BakaraAlert(FlashMessage.error(e)),
        TwoColumns(
          left: [
            FormGroup(
              label: 'Foto profil',
              help: const ['Format JPG, PNG, atau WEBP. Maksimal 2 MB.'],
              errors: [..._photoErrors, ..._errors.of('photo')],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.photo != null || _photoBytes != null) ...[
                    _photoBytes != null
                        ? ClipOval(
                            child: Image.memory(
                              _photoBytes!,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox.square(dimension: 64),
                            ),
                          )
                        : ProfileAvatar(username: p.username, photoUrl: p.photo, size: 64),
                    const SizedBox(height: 4),
                    const Text(
                      'Pilih file baru hanya jika ingin mengganti foto.',
                      style: TextStyle(fontSize: 12, color: BakaraColors.secondary),
                    ),
                    const SizedBox(height: 4),
                  ],
                  _FileInput(fileName: _photoName, onPressed: _saving ? null : _pickPhoto),
                ],
              ),
            ),
            FormGroup(
              label: 'Nama lengkap',
              errors: _errors.of('full_name'),
              child: TextField(
                controller: _fullName,
                onChanged: (_) => _onChanged('full_name'),
                maxLength: 100,
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
            FormGroup(
              label: 'Fakultas',
              errors: _errors.of('faculty'),
              child: DropdownButtonFormField<String>(
                initialValue: _faculty,
                isExpanded: true,
                hint: const Text('Pilih fakultas'),
                style: const TextStyle(
                  fontFamily: BakaraFonts.body,
                  fontSize: 15,
                  color: BakaraColors.primary,
                ),
                items: [
                  const DropdownMenuItem<String>(value: null, child: Text('Pilih fakultas')),
                  for (final e in Profile.faculties.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Text(e.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _faculty = v;
                  _errors = _errors.withField('faculty', _validate('faculty'));
                }),
              ),
            ),
          ],
          right: [
            FormGroup(
              label: 'Angkatan',
              errors: _errors.of('angkatan'),
              child: TextField(
                controller: _angkatan,
                onChanged: (_) => _onChanged('angkatan'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 4,
                decoration: const InputDecoration(hintText: 'Contoh: 2023', counterText: ''),
              ),
            ),
            FormGroup(
              label: 'Nomor WhatsApp',
              errors: _errors.of('whatsapp'),
              child: TextField(
                controller: _whatsapp,
                onChanged: (_) => _onChanged('whatsapp'),
                keyboardType: TextInputType.phone,
                maxLength: 20,
                decoration: const InputDecoration(
                  hintText: 'Contoh: 081234567890',
                  counterText: '',
                ),
              ),
            ),
            FormGroup(
              label: 'ID LINE',
              errors: _errors.of('line_id'),
              child: TextField(
                controller: _lineId,
                onChanged: (_) => _onChanged('line_id'),
                autocorrect: false,
                maxLength: 20,
                decoration: const InputDecoration(hintText: 'Contoh: kesya.clara', counterText: ''),
              ),
            ),
          ],
        ),
        BakaraButton(label: 'Simpan', loading: _saving, onPressed: _save),
        AuthSwitch(link: 'Batal', onTap: _cancel),
      ],
    );
  }
}

/// Tampilan seperti `<input type="file">` di web.
class _FileInput extends StatelessWidget {
  const _FileInput({required this.fileName, required this.onPressed});

  final String? fileName;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: BakaraColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BakaraColors.border, width: 1.5),
      ),
      child: Row(
        children: [
          OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: BakaraColors.primary,
              backgroundColor: BakaraColors.surface,
              side: const BorderSide(color: BakaraColors.border),
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('Pilih file'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              fileName ?? 'Tidak ada file yang dipilih',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, color: BakaraColors.secondary),
            ),
          ),
        ],
      ),
    );
  }
}
