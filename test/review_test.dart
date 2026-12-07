import 'package:bakara_mobile/review/models/review.dart';
import 'package:bakara_mobile/review/screens/review_form_page.dart';
import 'package:bakara_mobile/review/services/review_service.dart';
import 'package:bakara_mobile/review/widgets/rating_summary_card.dart';
import 'package:bakara_mobile/review/widgets/review_card.dart';
import 'package:bakara_mobile/services/bakara_request.dart';
import 'package:bakara_mobile/transaksi/models/transaksi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Review _sampleReview({
  String id = 'rev-1',
  int rating = 5,
  String komentar = 'Barang bagus dan penjual ramah.',
  bool canEdit = true,
  bool canDelete = true,
  String dibuatPada = '2026-12-01T10:00:00Z',
  String diperbaruiPada = '2026-12-01T10:00:00Z',
}) {
  return Review(
    id: id,
    transaksiId: 'trx-1',
    reviewerId: 'user-1',
    reviewerUsername: 'pembeli_ui',
    revieweeId: 'user-2',
    revieweeUsername: 'penjual_ui',
    rating: rating,
    komentar: komentar,
    dibuatPada: dibuatPada,
    diperbaruiPada: diperbaruiPada,
    canEdit: canEdit,
    canDelete: canDelete,
  );
}

Transaksi _sampleTransaksi() {
  return Transaksi.fromJson({
    'id': 'trx-1',
    'barang': 'brg-1',
    'barang_nama': 'Kalkulator Casio',
    'barang_jenis': 'jual',
    'barang_jenis_label': 'Dijual',
    'barang_harga_display': 'Rp 120.000',
    'barang_lokasi': 'Fasilkom UI',
    'barang_foto_url': '',
    'pembeli': 'user-1',
    'pembeli_username': 'pembeli_ui',
    'penjual_id': 'user-2',
    'penjual_username': 'penjual_ui',
    'status': 'selesai',
    'status_display': 'Selesai',
    'catatan_pembeli': '',
    'dibuat_pada_display': '01 Des 2026',
    'is_penjual': false,
    'partner_role': 'Penjual',
    'partner_name': 'penjual_ui',
    'partner_wa': '',
    'partner_line': '',
    'sudah_diulas': false,
    'bisa_disetujui': false,
    'bisa_ditolak': false,
    'bisa_diselesaikan': false,
    'bisa_dibatalkan': false,
  });
}

Future<BakaraRequest> _createRequest({bool loggedIn = false}) async {
  SharedPreferences.setMockInitialValues(
    loggedIn ? {'bakara_token': 'dummy-token'} : {},
  );
  final request = BakaraRequest(baseUrl: 'http://localhost:8000');
  await request.init();
  return request;
}

void main() {
  group('Review model', () {
    test('reviewFromJson mem-parsing array JSON DRF dengan benar', () {
      final list = reviewFromJson([
        {
          'id': '1111',
          'transaksi': '2222',
          'reviewer': '3333',
          'reviewer_username': 'budi',
          'reviewee': '4444',
          'reviewee_username': 'siti',
          'rating': 4,
          'komentar': 'Mantap',
          'dibuat_pada': '2026-12-01T10:00:00Z',
          'diperbarui_pada': '2026-12-01T12:00:00Z',
          'can_edit': true,
          'can_delete': false,
        },
      ]);

      expect(list.length, 1);
      final r = list.first;
      expect(r.id, '1111');
      expect(r.reviewerUsername, 'budi');
      expect(r.revieweeUsername, 'siti');
      expect(r.rating, 4);
      expect(r.komentar, 'Mantap');
      expect(r.canEdit, isTrue);
      expect(r.canDelete, isFalse);
      expect(r.isEdited, isTrue);
      expect(r.toJson()['rating'], 4);
    });
  });

  group('ReviewService validation', () {
    test('menolak kirim/ubah/hapus saat belum login', () async {
      final request = await _createRequest(loggedIn: false);

      final createRes = await ReviewService.kirimReview(
        request,
        transaksiId: 'trx-1',
        rating: 5,
        komentar: 'Bagus',
      );
      final editRes = await ReviewService.ubahReview(
        request,
        reviewId: 'rev-1',
        rating: 4,
        komentar: 'Oke',
      );
      final deleteRes = await ReviewService.hapusReview(
        request,
        reviewId: 'rev-1',
      );

      expect(createRes['success'], isFalse);
      expect(createRes['unauthorized'], isTrue);
      expect(editRes['success'], isFalse);
      expect(editRes['unauthorized'], isTrue);
      expect(deleteRes['success'], isFalse);
      expect(deleteRes['unauthorized'], isTrue);
    });

    test('menolak rating di luar 1..5 dan komentar > 500 karakter', () async {
      final request = await _createRequest(loggedIn: true);

      final badRating = await ReviewService.kirimReview(
        request,
        transaksiId: 'trx-1',
        rating: 0,
        komentar: 'Tes',
      );
      final tooLong = await ReviewService.ubahReview(
        request,
        reviewId: 'rev-1',
        rating: 5,
        komentar: 'a' * 501,
      );

      expect(badRating['success'], isFalse);
      expect(badRating['message'], contains('1 sampai 5'));
      expect(tooLong['success'], isFalse);
      expect(tooLong['message'], contains('500'));
    });
  });

  group('Review widgets & form', () {
    testWidgets('ReviewCard menampilkan Edit & Hapus sesuai hak akses', (
      tester,
    ) async {
      var edited = false;
      var deleted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ReviewCard(
                  review: _sampleReview(
                    canEdit: true,
                    canDelete: true,
                    diperbaruiPada: '2026-12-01T11:00:00Z',
                  ),
                  onEdit: () => edited = true,
                  onDelete: () => deleted = true,
                ),
                ReviewCard(
                  review: _sampleReview(
                    id: 'rev-2',
                    canEdit: false,
                    canDelete: false,
                  ),
                  onEdit: () {},
                  onDelete: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('@pembeli_ui'), findsNWidgets(2));
      expect(find.text('Untuk @penjual_ui'), findsNWidgets(2));
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.tap(find.text('Hapus'));
      expect(edited, isTrue);
      expect(deleted, isTrue);
    });

    testWidgets('RatingSummaryCard menghitung rata-rata dan memicu filter', (
      tester,
    ) async {
      int? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RatingSummaryCard(
              reviews: [
                _sampleReview(rating: 5),
                _sampleReview(id: 'rev-2', rating: 3),
              ],
              selectedRating: null,
              onSelectRating: (val) => selected = val,
            ),
          ),
        ),
      );

      expect(find.text('4.0'), findsOneWidget);
      expect(find.text('Dari 2 ulasan'), findsOneWidget);

      await tester.tap(find.text('5 Bintang'));
      expect(selected, 5);
    });

    testWidgets('ReviewFormPage mode edit mengisi nilai awal dengan benar', (
      tester,
    ) async {
      final request = await _createRequest(loggedIn: true);

      await tester.pumpWidget(
        Provider<BakaraRequest>.value(
          value: request,
          child: MaterialApp(
            home: ReviewFormPage(
              existingReview: _sampleReview(
                rating: 4,
                komentar: 'Pengalaman baik',
              ),
            ),
          ),
        ),
      );

      expect(find.text('Edit Ulasan'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text('Bagus (4/5)'), findsOneWidget);
      expect(find.text('Pengalaman baik'), findsOneWidget);
    });

    testWidgets('ReviewFormPage mode create memvalidasi rating kosong', (
      tester,
    ) async {
      final request = await _createRequest(loggedIn: true);

      await tester.pumpWidget(
        Provider<BakaraRequest>.value(
          value: request,
          child: MaterialApp(
            home: ReviewFormPage(transaksi: _sampleTransaksi()),
          ),
        ),
      );

      expect(find.text('Beri Ulasan'), findsOneWidget);
      expect(find.text('Kirim Ulasan'), findsOneWidget);

      await tester.tap(find.text('Kirim Ulasan'));
      await tester.pump();
      expect(find.text('Pilih rating 1 sampai 5 bintang.'), findsOneWidget);
    });
  });
}
