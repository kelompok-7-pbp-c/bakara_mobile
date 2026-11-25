import 'package:bakara_mobile/main.dart';
import 'package:bakara_mobile/services/api_errors.dart';
import 'package:bakara_mobile/services/bakara_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Belum login: aplikasi membuka halaman Masuk', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final request = BakaraRequest(baseUrl: 'http://localhost:8000');
    await request.init();
    await tester.pumpWidget(BakaraApp(request: request));
    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Belum punya akun? Daftar'), findsOneWidget);
  });

  test('describeApiError menggabungkan pesan error per field dari DRF', () {
    expect(
      describeApiError({
        'status': false,
        'message': 'Data registrasi tidak valid.',
        'errors': {'email': ['Gunakan email UI.'], 'username': ['Sudah dipakai.']},
      }),
      'Gunakan email UI.\nSudah dipakai.',
    );
    expect(describeApiError({'detail': 'Authentication credentials were not provided.'}),
        'Authentication credentials were not provided.');
  });
}
