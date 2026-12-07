import 'dart:convert';

/// Mengubah respons JSON dari `/api/v1/reviews/` jadi `List<Review>`.
/// Endpoint `review_list` DRF mengembalikan array JSON langsung.
List<Review> reviewFromJson(dynamic jsonData) {
  List<dynamic> list;
  if (jsonData is String) {
    final parsed = json.decode(jsonData);
    list = parsed is List
        ? parsed
        : (parsed is Map && parsed['results'] is List
            ? parsed['results'] as List<dynamic>
            : []);
  } else if (jsonData is List) {
    list = jsonData;
  } else if (jsonData is Map && jsonData['results'] is List) {
    list = jsonData['results'] as List<dynamic>;
  } else {
    list = [];
  }
  return list
      .whereType<Map>()
      .map((x) => Review.fromJson(Map<String, dynamic>.from(x)))
      .toList();
}

/// Model representasi satu ulasan dari endpoint DRF Bakara (`ReviewSerializer`).
class Review {
  final String id;
  final String transaksiId;
  final String reviewerId;
  final String reviewerUsername;
  final String revieweeId;
  final String revieweeUsername;
  final int rating;
  final String komentar;
  final String dibuatPada;
  final String diperbaruiPada;
  final bool canEdit;
  final bool canDelete;

  Review({
    required this.id,
    required this.transaksiId,
    required this.reviewerId,
    required this.reviewerUsername,
    required this.revieweeId,
    required this.revieweeUsername,
    required this.rating,
    required this.komentar,
    required this.dibuatPada,
    required this.diperbaruiPada,
    required this.canEdit,
    required this.canDelete,
  });

  factory Review.fromJson(Map<String, dynamic> json) => Review(
        id: json['id']?.toString() ?? '',
        transaksiId: json['transaksi']?.toString() ?? '',
        reviewerId: json['reviewer']?.toString() ?? '',
        reviewerUsername: json['reviewer_username']?.toString() ?? '',
        revieweeId: json['reviewee']?.toString() ?? '',
        revieweeUsername: json['reviewee_username']?.toString() ?? '',
        rating: int.tryParse(json['rating']?.toString() ?? '') ?? 0,
        komentar: json['komentar']?.toString() ?? '',
        dibuatPada: json['dibuat_pada']?.toString() ?? '',
        diperbaruiPada: json['diperbarui_pada']?.toString() ?? '',
        canEdit: json['can_edit'] == true,
        canDelete: json['can_delete'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'transaksi': transaksiId,
        'reviewer': reviewerId,
        'reviewer_username': reviewerUsername,
        'reviewee': revieweeId,
        'reviewee_username': revieweeUsername,
        'rating': rating,
        'komentar': komentar,
        'dibuat_pada': dibuatPada,
        'diperbarui_pada': diperbaruiPada,
        'can_edit': canEdit,
        'can_delete': canDelete,
      };

  static const List<String> _bulanPendek = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Mengembalikan tanggal `dibuatPada` dalam format ringkas lokal.
  String get dibuatPadaDisplay {
    final dt = DateTime.tryParse(dibuatPada)?.toLocal();
    if (dt == null) return dibuatPada;
    final day = dt.day.toString().padLeft(2, '0');
    final month = _bulanPendek[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month ${dt.year}, $hour:$minute';
  }

  /// Menandakan ulasan pernah diperbarui setelah dibuat.
  bool get isEdited {
    final dibuat = DateTime.tryParse(dibuatPada);
    final diperbarui = DateTime.tryParse(diperbaruiPada);
    if (dibuat == null || diperbarui == null) return false;
    return diperbarui.difference(dibuat).inSeconds.abs() > 5;
  }
}