import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../services/bakara_request.dart';
import '../models/barang.dart';
import '../services/katalog_service.dart';

/// Halaman formulir untuk menambah atau mengubah listing barang di Katalog.
class BarangFormPage extends StatefulWidget {
  const BarangFormPage({
    super.key,
    this.barang,
    this.onGoToLogin,
  });

  /// Jika null -> mode Tambah; jika terisi -> mode Edit.
  final Barang? barang;
  final VoidCallback? onGoToLogin;

  @override
  State<BarangFormPage> createState() => _BarangFormPageState();
}

class _BarangFormPageState extends State<BarangFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  static const Set<String> _allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };
  static const int _maxFotoBytes = 5 * 1024 * 1024; // 5 MB
  static const int _maxHarga = 2000000000;

  late final TextEditingController _namaController;
  late final TextEditingController _deskripsiController;
  late final TextEditingController _hargaController;
  late final TextEditingController _lokasiController;

  late String _kategori;
  late String _jenis;
  late String _kondisi;

  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  bool _isSubmitting = false;
  bool _isPickingImage = false;

  bool get _isEdit => widget.barang != null;

  String _resolveChoice(
    String? raw,
    List<KatalogOption> choices,
    String fallback,
  ) {
    if (raw != null && choices.any((opt) => opt.value == raw)) {
      return raw;
    }
    return fallback;
  }

  @override
  void initState() {
    super.initState();
    final b = widget.barang;
    _namaController = TextEditingController(text: b?.nama ?? '');
    _deskripsiController = TextEditingController(text: b?.deskripsi ?? '');
    _hargaController = TextEditingController(
      text: b?.harga != null ? b!.harga.toString() : '',
    );
    _lokasiController = TextEditingController(text: b?.lokasi ?? '');

    _kategori = _resolveChoice(
      b?.kategori,
      KatalogService.kategoriChoices,
      'lainnya',
    );
    _jenis = _resolveChoice(
      b?.jenis,
      KatalogService.jenisChoices,
      'jual',
    );
    _kondisi = _resolveChoice(
      b?.kondisi,
      KatalogService.kondisiChoices,
      'baik',
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    _hargaController.dispose();
    _lokasiController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_isPickingImage || _isSubmitting) return;
    _isPickingImage = true;

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;

      final parts = picked.name.split('.');
      final ext = parts.length > 1 ? parts.last.toLowerCase() : '';
      if (!_allowedExtensions.contains(ext)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Format foto harus JPG, JPEG, PNG, atau WEBP.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }

      // Cek ukuran file terlebih dahulu sebelum memuat seluruh byte ke RAM
      final fileLength = await picked.length();
      if (fileLength <= 0) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Berkas foto kosong atau rusak.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }
      if (fileLength > _maxFotoBytes) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran foto tidak boleh melebihi 5 MB.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }

      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxFotoBytes) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran foto tidak boleh melebihi 5 MB.'),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih gambar: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      _isPickingImage = false;
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    if (!_isEdit && _selectedImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto barang wajib diunggah.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final request = context.read<BakaraRequest>();
    final fields = <String, String>{
      'nama': _namaController.text.trim(),
      'deskripsi': _deskripsiController.text.trim(),
      'kategori': _kategori,
      'jenis': _jenis,
      'kondisi': _kondisi,
      'lokasi': _lokasiController.text.trim(),
      if (_jenis == 'jual') 'harga': _hargaController.text.trim(),
    };

    try {
      if (_isEdit) {
        await KatalogService.updateBarang(
          request,
          barangId: widget.barang!.id,
          fields: fields,
          filename: _selectedImageName,
          fileBytes: _selectedImageBytes,
        );
      } else {
        await KatalogService.createBarang(
          request,
          fields: fields,
          filename: _selectedImageName ?? 'barang.jpg',
          fileBytes: _selectedImageBytes!,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Perubahan barang berhasil disimpan.'
                : 'Barang berhasil dipublikasikan ke katalog.',
          ),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
      Navigator.pop(context, true);
    } on KatalogApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      if (e.unauthorized) {
        setState(() => _isSubmitting = false);
        Navigator.pop(context, false);
        widget.onGoToLogin?.call();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan koneksi: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: AppColors.backgroundWhite,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primaryNavy, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          backgroundColor: AppColors.backgroundWhite,
          elevation: 0,
          title: Text(
            _isEdit ? 'Edit Barang' : 'Upload Barang',
            style: const TextStyle(
              color: AppColors.primaryNavy,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          iconTheme: const IconThemeData(color: AppColors.primaryNavy),
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // === Foto Barang ===
                GestureDetector(
                  onTap: _isSubmitting ? null : _pickImage,
                  child: Container(
                    height: 180,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundWhite,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.borderLight,
                        width: 1.5,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildPhotoPreview(),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryNavy,
                    side: const BorderSide(color: AppColors.primaryNavy),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _pickImage,
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text(
                    _selectedImageBytes != null ||
                            (_isEdit && widget.barang!.fotoUrl.isNotEmpty)
                        ? 'Ganti Foto Barang'
                        : 'Pilih Foto Barang (Wajib, maks. 5 MB)',
                  ),
                ),
                const SizedBox(height: 16),

                // === Nama Barang ===
                TextFormField(
                  controller: _namaController,
                  maxLength: 120,
                  decoration: _inputDecoration(
                    'Nama Barang',
                    hint: 'Contoh: Kalkulator Casio FX-991EX',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama barang tidak boleh kosong.';
                    }
                    if (value.trim().length > 120) {
                      return 'Nama barang maksimal 120 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // === Kategori ===
                DropdownButtonFormField<String>(
                  initialValue: _kategori,
                  decoration: _inputDecoration('Kategori'),
                  items: KatalogService.kategoriChoices
                      .map(
                        (opt) => DropdownMenuItem<String>(
                          value: opt.value,
                          child: Text(opt.label),
                        ),
                      )
                      .toList(),
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _kategori = value);
                          }
                        },
                ),
                const SizedBox(height: 14),

                // === Jenis Transaksi ===
                DropdownButtonFormField<String>(
                  initialValue: _jenis,
                  decoration: _inputDecoration('Jenis Transaksi'),
                  items: KatalogService.jenisChoices
                      .map(
                        (opt) => DropdownMenuItem<String>(
                          value: opt.value,
                          child: Text(opt.label),
                        ),
                      )
                      .toList(),
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() {
                              _jenis = value;
                              if (_jenis != 'jual') {
                                _hargaController.clear();
                              }
                            });
                          }
                        },
                ),
                const SizedBox(height: 14),

                // === Harga (hanya tampil jika jenis == jual) ===
                if (_jenis == 'jual') ...[
                  TextFormField(
                    controller: _hargaController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 10,
                    decoration: _inputDecoration(
                      'Harga (Rp)',
                      hint: 'Contoh: 150000',
                    ),
                    validator: (value) {
                      if (_jenis != 'jual') return null;
                      final parsed = int.tryParse((value ?? '').trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Barang yang dijual wajib mencantumkan harga lebih dari Rp 0.';
                      }
                      if (parsed > _maxHarga) {
                        return 'Harga barang maksimal Rp 2.000.000.000.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                ],

                // === Kondisi ===
                DropdownButtonFormField<String>(
                  initialValue: _kondisi,
                  decoration: _inputDecoration('Kondisi Barang'),
                  items: KatalogService.kondisiChoices
                      .map(
                        (opt) => DropdownMenuItem<String>(
                          value: opt.value,
                          child: Text(opt.label),
                        ),
                      )
                      .toList(),
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _kondisi = value);
                          }
                        },
                ),
                const SizedBox(height: 14),

                // === Lokasi ===
                TextFormField(
                  controller: _lokasiController,
                  maxLength: 100,
                  decoration: _inputDecoration(
                    'Lokasi Pengambilan (Opsional)',
                    hint: 'Contoh: Fasilkom UI, Asrama UI',
                  ),
                  validator: (value) {
                    if (value != null && value.trim().length > 100) {
                      return 'Lokasi maksimal 100 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // === Deskripsi ===
                TextFormField(
                  controller: _deskripsiController,
                  maxLines: 4,
                  decoration: _inputDecoration(
                    'Deskripsi',
                    hint: 'Deskripsikan kondisi dan kelengkapan barang...',
                  ),
                ),
                const SizedBox(height: 24),

                // === Tombol Simpan ===
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentYellow,
                    foregroundColor: AppColors.primaryNavy,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryNavy,
                          ),
                        )
                      : Text(
                          _isEdit ? 'Simpan Perubahan' : 'Publikasikan Barang',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoPreview() {
    if (_selectedImageBytes != null) {
      return Image.memory(
        _selectedImageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => _emptyPhotoPlaceholder(),
      );
    }
    if (_isEdit && widget.barang!.fotoUrl.isNotEmpty) {
      return Image.network(
        widget.barang!.fotoUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => _emptyPhotoPlaceholder(),
      );
    }
    return _emptyPhotoPlaceholder();
  }

  Widget _emptyPhotoPlaceholder() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 44,
          color: AppColors.textSecondarySlate,
        ),
        SizedBox(height: 8),
        Text(
          'Ketuk untuk memilih foto barang',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondarySlate,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}