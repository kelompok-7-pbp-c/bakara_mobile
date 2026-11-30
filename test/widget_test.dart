import 'package:bakara_mobile/main.dart';
import 'package:bakara_mobile/models/profile.dart';
import 'package:bakara_mobile/screens/profile_page.dart';
import 'package:bakara_mobile/services/api_errors.dart';
import 'package:bakara_mobile/services/bakara_request.dart';
import 'package:bakara_mobile/widgets/bakara_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Layar seukuran HP (360 x 800) dan gulir ke widget sebelum diketuk.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<BakaraRequest> _request() async {
  SharedPreferences.setMockInitialValues({});
  final request = BakaraRequest(baseUrl: 'http://localhost:8000');
  await request.init();
  return request;
}

void main() {
  testWidgets('Belum login: halaman Masuk sama dengan web', (tester) async {
    _phone(tester);
    await tester.pumpWidget(BakaraApp(request: await _request()));

    expect(find.text('Selamat datang kembali di Bakara!'), findsOneWidget);
    expect(find.text('Username atau Email'), findsOneWidget);
    expect(find.text('Masuk dengan SSO UI'), findsOneWidget);
    expect(find.text('atau'), findsOneWidget);
    expect(find.text('Daftar sekarang'), findsOneWidget);

    // Form kosong: pesan sama dengan Django.
    await _tap(tester, find.widgetWithText(BakaraButton, 'Masuk'));
    expect(find.text('This field is required.'), findsNWidgets(2));
  });

  testWidgets('Daftar: field & teks bantuan sama dengan RegisterForm', (tester) async {
    _phone(tester);
    await tester.pumpWidget(BakaraApp(request: await _request()));
    await _tap(tester, find.text('Daftar sekarang'));

    expect(find.text('Buat akun Bakara dengan email UI kamu.'), findsOneWidget);
    for (final label in ['Username', 'Email UI', 'Password', 'Password confirmation']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Gunakan email @ui.ac.id kamu.'), findsOneWidget);
    expect(find.text('Sudah punya akun?'), findsOneWidget);
  });

  testWidgets('Profil: data, pesan belum lengkap, dan tombol Lengkapi Profil', (tester) async {
    _phone(tester);
    final request = await _request();
    request.jsonData = {
      'profile': {
        'id': '1', 'username': 'kesya', 'email': 'kesya@ui.ac.id', 'full_name': '',
        'faculty': 'FASILKOM', 'angkatan': 2025, 'whatsapp': '', 'line_id': '',
        'photo': null, 'is_complete': false, 'whatsapp_link': '',
      },
    };
    await tester.pumpWidget(MultiProvider(
      providers: [
        Provider<BakaraRequest>.value(value: request),
        Provider<CookieRequest>.value(value: request),
      ],
      child: const MaterialApp(
        home: ProfilePage(messages: [FlashMessage.success('Selamat datang kembali, kesya!')]),
      ),
    ));
    await tester.pump();

    expect(find.text('Selamat datang kembali, kesya!'), findsOneWidget);
    expect(find.text('Profil Saya'), findsOneWidget);
    expect(find.text('@kesya · kesya@ui.ac.id'), findsOneWidget);
    expect(find.text('Profil kamu belum lengkap. Yuk lengkapi dulu!'), findsOneWidget);
    expect(find.text('Fakultas Ilmu Komputer'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(3)); // nama, WhatsApp, LINE kosong
    expect(find.text('Lengkapi Profil'), findsOneWidget);
  });

  test('ApiErrors memisahkan error per field dan error umum', () {
    final errors = ApiErrors.fromResponse({
      'status': false,
      'errors': {
        'email': ['Email harus menggunakan domain @ui.ac.id.'],
        '__all__': ['Ada yang salah.'],
      },
    });
    expect(errors.of('email'), ['Email harus menggunakan domain @ui.ac.id.']);
    expect(errors.general, ['Ada yang salah.']);
    expect(ApiErrors.fromResponse({'status': false, 'message': 'Gagal.'}).general, ['Gagal.']);
    expect(describeApiError({'detail': 'Authentication credentials were not provided.'}),
        'Authentication credentials were not provided.');
  });

  test('Nama fakultas sama dengan pilihan di web', () {
    expect(Profile.faculties.length, 17);
    expect(Profile.faculties['VOKASI'], 'Program Pendidikan Vokasi');
  });
}
