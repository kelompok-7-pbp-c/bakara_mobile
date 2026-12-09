import 'dart:convert';

import 'package:bakara_mobile/minat_kontak/screens/minat_kontak_page.dart';
import 'package:bakara_mobile/minat_kontak/services/minat_service.dart';
import 'package:bakara_mobile/minat_kontak/utils/whatsapp.dart';
import 'package:bakara_mobile/services/bakara_request.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _profile = {
  'id': '1',
  'username': 'qa_buyer',
  'email': 'qa@ui.ac.id',
  'full_name': 'QA Buyer',
  'faculty': 'FASILKOM',
  'angkatan': 2025,
  'whatsapp': '081234567890',
  'line_id': '',
  'photo': null,
  'is_complete': true,
  'whatsapp_link': 'https://wa.me/6281234567890',
};

Future<BakaraRequest> _loggedIn(
  Future<http.Response> Function(http.Request) handler,
) async {
  SharedPreferences.setMockInitialValues({
    'bakara_token': 'abc',
    'bakara_cache_profile': jsonEncode(_profile),
  });
  final request = BakaraRequest(
    baseUrl: 'http://localhost:8000',
    client: MockClient(handler),
  );
  await request.init();
  return request;
}

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  group('MinatService.batalkan', () {
    test('204 tanpa body dianggap berhasil', () async {
      final request = await _loggedIn((_) async => http.Response('', 204));
      await MinatService.batalkan(request, 'm1');
    });

    test('error validasi tidak dianggap berhasil', () async {
      final request = await _loggedIn(
        (_) async => _json({
          'non_field_errors': ['Minat tidak bisa dibatalkan.'],
        }, 400),
      );
      await expectLater(
        MinatService.batalkan(request, 'm1'),
        throwsA(
          isA<MinatException>().having(
            (e) => e.message,
            'message',
            'Minat tidak bisa dibatalkan.',
          ),
        ),
      );
    });

    test('error tanpa body (502) tidak dianggap berhasil', () async {
      final request = await _loggedIn((_) async => http.Response('', 502));
      await expectLater(
        MinatService.batalkan(request, 'm1'),
        throwsA(isA<MinatException>()),
      );
    });

    test('409 menampilkan detail dari server', () async {
      final request = await _loggedIn(
        (_) async => _json({'detail': 'Barang sedang dalam transaksi.'}, 409),
      );
      await expectLater(
        MinatService.batalkan(request, 'm1'),
        throwsA(
          isA<MinatException>().having(
            (e) => e.message,
            'message',
            'Barang sedang dalam transaksi.',
          ),
        ),
      );
    });
  });

  group('MinatService sesi kedaluwarsa', () {
    test('401 mengeluarkan pengguna dan menandai unauthorized', () async {
      final request = await _loggedIn(
        (_) async => _json({'detail': 'Invalid token.'}, 401),
      );
      await expectLater(
        MinatService.proses(request, 'm1'),
        throwsA(
          isA<MinatException>().having(
            (e) => e.unauthorized,
            'unauthorized',
            isTrue,
          ),
        ),
      );
      expect(request.loggedIn, isFalse);
    });

    test('403 "bukan pemilik" tidak mengeluarkan pengguna', () async {
      final request = await _loggedIn(
        (_) async => _json({
          'detail': 'Hanya penjual yang bisa memproses minat ini.',
        }, 403),
      );
      await expectLater(
        MinatService.proses(request, 'm1'),
        throwsA(
          isA<MinatException>().having(
            (e) => e.unauthorized,
            'unauthorized',
            isFalse,
          ),
        ),
      );
      expect(request.loggedIn, isTrue);
    });
  });

  test('pesan error melewati nilai null', () async {
    final request = await _loggedIn(
      (_) async =>
          _json({'detail': null, 'barang': null, 'status': false}, 400),
    );
    await expectLater(
      MinatService.tandai(request, 'b1'),
      throwsA(
        isA<MinatException>().having(
          (e) => e.message,
          'message',
          'Gagal menandai minat.',
        ),
      ),
    );
  });

  test('gangguan jaringan menjadi pesan yang bisa dibaca', () async {
    final request = await _loggedIn(
      (r) async => throw http.ClientException('offline', r.url),
    );
    await expectLater(
      MinatService.fetch(request, 'pembeli'),
      throwsA(
        isA<MinatException>().having(
          (e) => e.message,
          'message',
          contains('Tidak dapat terhubung'),
        ),
      ),
    );
  });

  group('WhatsApp', () {
    test('nomor lokal 08 diubah ke 62', () {
      expect(normalisasiNomorWhatsapp('0812-3456-7890'), '6281234567890');
      expect(normalisasiNomorWhatsapp('+62 812 3456 7890'), '6281234567890');
      expect(normalisasiNomorWhatsapp('812345678'), '62812345678');
    });

    test('nomor tidak valid tidak menghasilkan link kosong', () {
      expect(normalisasiNomorWhatsapp('-'), isNull);
      expect(normalisasiNomorWhatsapp(''), isNull);
      expect(whatsappUris(link: '', nomor: '-'), isEmpty);
    });

    test('link tanpa skema http/https diabaikan', () {
      expect(whatsappUris(link: 'javascript:alert(1)', nomor: '08123456789'), [
        Uri.parse('https://wa.me/628123456789'),
      ]);
      expect(
        whatsappUris(link: 'https://wa.me/628123456789', nomor: '08123456789'),
        [Uri.parse('https://wa.me/628123456789')],
      );
    });
  });

  testWidgets('hanya tab aktif yang dimuat, error offline tampil', (
    tester,
  ) async {
    final diminta = <String>[];
    final request = await _loggedIn((r) async {
      diminta.add(r.url.queryParameters['peran'] ?? '');
      throw http.ClientException('offline', r.url);
    });
    await tester.pumpWidget(
      Provider<BakaraRequest>.value(
        value: request,
        child: const MaterialApp(home: MinatKontakPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(diminta, ['pembeli']);
    expect(find.textContaining('Tidak dapat terhubung'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Peminat Barang Saya'));
    await tester.pumpAndSettle();
    expect(diminta, ['pembeli', 'penjual']);
  });
}
