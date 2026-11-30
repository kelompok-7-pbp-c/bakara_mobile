/// Data profil dari `GET /api/v1/auth/profile/` (ProfileSerializer di web).
class Profile {
  Profile({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.faculty,
    required this.angkatan,
    required this.whatsapp,
    required this.lineId,
    required this.photo,
    required this.isComplete,
    required this.whatsappLink,
  });

  final String id;
  final String username;
  final String email;
  final String fullName;
  final String faculty;
  final int? angkatan;
  final String whatsapp;
  final String lineId;
  final String? photo;
  final bool isComplete;
  final String whatsappLink;

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        id: json['id'] as String,
        username: json['username'] as String,
        email: json['email'] as String? ?? '',
        fullName: json['full_name'] as String? ?? '',
        faculty: json['faculty'] as String? ?? '',
        angkatan: json['angkatan'] as int?,
        whatsapp: json['whatsapp'] as String? ?? '',
        lineId: json['line_id'] as String? ?? '',
        photo: json['photo'] as String?,
        isComplete: json['is_complete'] as bool? ?? false,
        whatsappLink: json['whatsapp_link'] as String? ?? '',
      );

  String get facultyName => faculties[faculty] ?? faculty;

  /// Sama dengan Profile.FACULTY_CHOICES di authentication/models.py.
  static const Map<String, String> faculties = {
    'FK': 'Fakultas Kedokteran',
    'FKG': 'Fakultas Kedokteran Gigi',
    'FMIPA': 'Fakultas Matematika dan Ilmu Pengetahuan Alam',
    'FT': 'Fakultas Teknik',
    'FH': 'Fakultas Hukum',
    'FEB': 'Fakultas Ekonomi dan Bisnis',
    'FIB': 'Fakultas Ilmu Pengetahuan Budaya',
    'FPSI': 'Fakultas Psikologi',
    'FISIP': 'Fakultas Ilmu Sosial dan Ilmu Politik',
    'FKM': 'Fakultas Kesehatan Masyarakat',
    'FASILKOM': 'Fakultas Ilmu Komputer',
    'FIK': 'Fakultas Ilmu Keperawatan',
    'FF': 'Fakultas Farmasi',
    'FIA': 'Fakultas Ilmu Administrasi',
    'VOKASI': 'Program Pendidikan Vokasi',
    'SIL': 'Sekolah Ilmu Lingkungan',
    'SKSG': 'Sekolah Kajian Stratejik dan Global',
  };
}
