import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'screens/login_page.dart';
import 'screens/profile_page.dart';
import 'services/bakara_request.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final request = BakaraRequest();
  // Memuat cookie sesi yang tersimpan, supaya user tetap login setelah restart.
  await request.init();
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
        // tutorial) maupun BakaraRequest (untuk patchJson/putJson/delete).
        Provider<BakaraRequest>.value(value: request),
        Provider<CookieRequest>.value(value: request),
      ],
      child: MaterialApp(
        title: 'Bakara',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A8A)),
        ),
        home: request.loggedIn ? const ProfilePage() : const LoginPage(),
      ),
    );
  }
}
