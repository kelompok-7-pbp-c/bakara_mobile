import 'dart:async';
import 'dart:convert';

import 'package:bakara_mobile/auth/screens/register_page.dart';
import 'package:bakara_mobile/auth/validators.dart';
import 'package:bakara_mobile/main.dart';
import 'package:bakara_mobile/models/profile.dart';
import 'package:bakara_mobile/profile/screens/edit_profile_page.dart';
import 'package:bakara_mobile/profile/screens/profile_page.dart';
import 'package:bakara_mobile/services/bakara_request.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _profile = {
  'id': '1', 'username': 'kesya', 'email': 'kesya@ui.ac.id', 'full_name': 'Kesya Clara',
  'faculty': 'FASILKOM', 'angkatan': 2025, 'whatsapp': '081234567890', 'line_id': '',
  'photo': null, 'is_complete': true, 'whatsapp_link': 'https://wa.me/6281234567890',
};

Future<BakaraRequest> _loggedIn(Future<http.Response> Function(http.Request) handler) async {
  SharedPreferences.setMockInitialValues({
    'bakara_token': 'abc',
    'bakara_cache_profile': jsonEncode(_profile),
    'bakara_cache_trx_semua_semua': '[]',
  });
  final request = BakaraRequest(baseUrl: 'http://localhost:8000', client: MockClient(handler));
  await request.init();
  return request;
}

Widget _app(BakaraRequest request, Widget page) =>
    Provider<BakaraRequest>.value(value: request, child: MaterialApp(home: page));

void _size(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('429/500 tidak mengeluarkan pengguna, 403 mengeluarkan & menghapus cache akun', () async {
    var code = 429;
    final request = await _loggedIn((_) async => http.Response('{"detail":"x"}', code));
    expect(await request.restoreSession(), true);
    code = 500;
    expect(await request.restoreSession(), true);
    expect(request.cachedProfile?['username'], 'kesya');

    code = 403;
    expect(await request.restoreSession(), false);
    expect(request.cachedProfile, null);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty); // cache transaksi akun lama ikut hilang
  });

  test('Token tidak dikirim ke server lain', () async {
    final sent = <String, String?>{};
    final request = await _loggedIn((r) async {
      sent[r.url.host] = r.headers['Authorization'];
      return http.Response('{}', 200);
    });
    await request.get('/api/v1/barang/');
    await request.get('https://contoh.com/data');
    expect(sent, {'localhost': 'Token abc', 'contoh.com': null});
  });

  test('Validators sama dengan aturan form Django', () {
    expect(Validators.email('a@gmail.com'), isNotNull);
    expect(Validators.email('A@UI.AC.ID'), null);
    expect(Validators.password('1234567'), isNotNull);
    expect(Validators.password('12345678'), isNotNull);
    expect(Validators.whatsapp('+62 812-3456-7890'), null);
    expect(Validators.whatsapp('12345'), isNotNull);
    expect(Validators.angkatan('1949'), isNotNull);
    expect(Validators.lineId(''), null);
    expect(Validators.lineId('a b'), isNotNull);
    expect(Validators.username('a b'), isNotNull);
  });

  testWidgets('Offline: profil tersimpan tetap tampil', (tester) async {
    _size(tester, 360, 800);
    final request = await _loggedIn((_) async => throw http.ClientException('offline'));
    await tester.pumpWidget(_app(request, const ProfilePage()));
    await tester.pumpAndSettle();
    expect(find.text('Kesya Clara'), findsOneWidget);
    expect(find.text('Tidak dapat terhubung ke server Bakara.'), findsOneWidget);
  });

  testWidgets('Edit di web muncul saat tab dibuka lagi, ditarik, dan di form Edit', (tester) async {
    _size(tester, 360, 800);
    var name = 'Nama Satu';
    final request = await _loggedIn((_) async => http.Response(
        jsonEncode({'status': true, 'profile': {..._profile, 'full_name': name}}), 200));
    final tab = ValueNotifier(1);
    await tester.pumpWidget(_app(
      request,
      ValueListenableBuilder(
        valueListenable: tab,
        builder: (_, index, _) => IndexedStack(index: index, children: [
          const SizedBox(),
          Navigator(onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => const ProfilePage())),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Nama Satu'), findsOneWidget);

    name = 'Nama Dua';
    tab.value = 0;
    await tester.pumpAndSettle();
    tab.value = 1;
    await tester.pumpAndSettle();
    expect(find.text('Nama Dua'), findsOneWidget);

    name = 'Nama Tiga';
    await tester.fling(find.text('Profil Saya'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Nama Tiga'), findsOneWidget);

    name = 'Nama Empat';
    await tester.ensureVisible(find.text('Edit Profil'));
    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Nama Empat'), findsOneWidget);
  });

  testWidgets('Daftar: error muncul setelah berhenti mengetik (debounce)', (tester) async {
    _size(tester, 360, 800);
    final request = await _loggedIn((_) async => http.Response('{}', 200));
    await tester.pumpWidget(_app(request, const RegisterPage()));
    await tester.enterText(find.byType(TextField).at(1), 'a@gmail.com');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Email harus menggunakan domain @ui.ac.id.'), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Email harus menggunakan domain @ui.ac.id.'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('Edit Profil: satu kolom di HP, dua kolom di tablet', (tester) async {
    final request = await _loggedIn((_) async => http.Response('{}', 200));
    final page = EditProfilePage(profile: Profile.fromJson(Map.of(_profile)));
    double gap() =>
        tester.getTopLeft(find.text('Angkatan')).dx - tester.getTopLeft(find.text('Fakultas')).dx;
    _size(tester, 360, 800);
    await tester.pumpWidget(_app(request, page));
    expect(gap(), 0);
    tester.view.physicalSize = const Size(900, 1200);
    await tester.pumpAndSettle();
    expect(gap(), greaterThan(200));
  });

  testWidgets('Nonaktifkan akun butuh username yang tepat', (tester) async {
    _size(tester, 360, 800);
    final deletes = <String>[];
    final request = await _loggedIn((r) async {
      if (r.method == 'DELETE') {
        deletes.add(r.body);
        return http.Response('{"status":true,"message":"Akun kamu sudah dinonaktifkan."}', 200);
      }
      return http.Response(jsonEncode({'status': true, 'profile': _profile}), 200);
    });
    await tester.pumpWidget(_app(request, const ProfilePage()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Nonaktifkan akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nonaktifkan akun'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'salah');
    await tester.pump();
    await tester.tap(find.text('Nonaktifkan'));
    expect(deletes, isEmpty);
    await tester.enterText(find.byType(TextField), 'kesya');
    await tester.pump();
    await tester.tap(find.text('Nonaktifkan'));
    await tester.pumpAndSettle();
    expect(deletes, ['{"confirm":"kesya"}']);
    expect(request.loggedIn, false);
    expect(find.text('Akun kamu sudah dinonaktifkan.'), findsOneWidget);
  });

  test('Token ditolak (403) mengeluarkan pengguna, 403 bukan pemilik tidak', () async {
    var detail = 'Kamu bukan pemilik barang ini.';
    final request = await _loggedIn((_) async => http.Response(jsonEncode({'detail': detail}), 403));
    expect((await request.delete('/api/v1/barang/1/'))['detail'], detail);
    expect(request.loggedIn, true);
    detail = 'Invalid token.';
    await request.sendMultipart('PATCH', '/api/v1/auth/profile/');
    expect(request.loggedIn, false);
  });

  test('Error tanpa isi tidak dianggap sukses, 204 tetap sukses', () async {
    var code = 502;
    final request = await _loggedIn((_) async => http.Response('', code));
    expect((await request.delete('/api/v1/reviews/1/'))['status'], false);
    code = 204;
    expect(await request.delete('/api/v1/reviews/1/'), isEmpty);
  });

  test('Respons akun lama dibuang setelah ganti akun', () async {
    final slow = Completer<http.Response>();
    final request = await _loggedIn((r) async => r.url.path.contains('token')
        ? http.Response(
            jsonEncode({
              'status': true,
              'token': 'baru',
              'user': {'username': 'budi'},
              'profile': {..._profile, 'username': 'budi'},
            }),
            200)
        : slow.future);
    final old = expectLater(request.get('/api/v1/transaksi/'), throwsA(isA<http.ClientException>()));
    await pumpEventQueue();
    request.markLoggedOut();
    String? seen;
    request.session.addListener(() => seen = request.cachedProfile?['username'] as String?);
    await request.login('/api/v1/auth/token/', {'username': 'budi', 'password': 'x'});
    expect(seen, 'budi'); // profil sudah siap saat pendengar sesi dipanggil
    slow.complete(http.Response('{"detail":"Invalid token."}', 403));
    await old;
    expect(request.token, 'baru');
  });

  test('Username tersedia lagi setelah aplikasi dibuka ulang, walau offline', () async {
    final request = await _loggedIn((_) async => throw http.ClientException('offline'));
    await request.restoreSession();
    expect(request.jsonData['user']['username'], 'kesya');
  });

  testWidgets('Back Android: Edit Profil ke Profil; sesi habis di tab lain ke Masuk',
      (tester) async {
    _size(tester, 400, 900);
    final request = await _loggedIn((r) async => r.url.path.contains('auth/profile')
        ? http.Response(jsonEncode({'status': true, 'profile': _profile}), 200)
        : http.Response('{"barang":[],"transaksi":[],"minat":[]}', 200));
    await tester.pumpWidget(BakaraApp(request: request, showSplash: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Simpan'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Simpan'), findsNothing);
    expect(find.text('Profil Saya'), findsOneWidget);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    request.markLoggedOut();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Profil Saya'), findsNothing);
    expect(find.text('Masuk dengan SSO UI'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Halaman awal: tombol Tamu tetap ada setelah Daftar, login masuk ke aplikasi',
      (tester) async {
    _size(tester, 400, 900);
    SharedPreferences.setMockInitialValues({});
    final request = BakaraRequest(
      baseUrl: 'http://localhost:8000',
      client: MockClient((r) async => r.url.path.endsWith('auth/token/')
          ? http.Response(jsonEncode({'status': true, 'token': 'abc', 'profile': _profile}), 200)
          : http.Response('{"barang":[],"transaksi":[],"minat":[]}', 200)),
    );
    await request.init();
    await tester.pumpWidget(BakaraApp(request: request));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Daftar sekarang'));
    await tester.tap(find.text('Daftar sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Email UI'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Jelajahi sebagai Tamu'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'kesya');
    await tester.enterText(find.byType(TextField).at(1), 'rahasia');
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(BakaraShell), findsOneWidget);
    expect(find.text('Jelajahi sebagai Tamu'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
