import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'screens/login_page.dart';
import 'screens/profile_page.dart';
import 'services/bakara_request.dart';
import 'theme/bakara_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final request = BakaraRequest();
  // Cek sesi tersimpan ke server, supaya tetap login setelah app/browser dibuka ulang.
  await request.restoreSession();
  runApp(BakaraApp(request: request));
}

class BakaraApp extends StatelessWidget {
  const BakaraApp({super.key, required this.request});

  final BakaraRequest request;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Satu instance yang sama, bisa diambil sebagai CookieRequest (gaya
        // tutorial) maupun BakaraRequest (untuk patchJson/sendMultipart/SSO).
        Provider<BakaraRequest>.value(value: request),
        Provider<CookieRequest>.value(value: request),
      ],
      child: MaterialApp(
        title: 'Bakara',
        debugShowCheckedModeBanner: false,
        theme: buildBakaraTheme(),
        home: request.loggedIn ? const ProfilePage() : const LoginPage(),
      ),
    );
  }
}
