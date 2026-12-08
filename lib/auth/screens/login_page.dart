import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/bakara_theme.dart';
import '../../services/api_errors.dart';
import '../../services/bakara_request.dart';
import '../../widgets/bakara_logo_intro.dart';
import '../../widgets/bakara_widgets.dart';
import '../../info/widgets/info_footer_links.dart';
import '../auth_navigation.dart';
import '../../profile/screens/profile_page.dart';
import 'register_page.dart';

/// Halaman Masuk: ilustrasi kampus di atas, logo Bakara, lalu formulir.
///
/// Dipakai saat aplikasi pertama dibuka (dengan [animateIntro] dan [onGuest])
/// dan di tab Profile ketika belum login.
class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    this.messages = const [],
    this.onGuest,
    this.animateIntro = false,
  });

  final List<FlashMessage> messages;

  /// Jika diisi, tampil tautan "Jelajahi sebagai Tamu".
  final VoidCallback? onGuest;

  /// Mainkan animasi pembuka aplikasi: logo dibangun di tengah layar, pindah
  /// ke tempatnya, lalu halaman Masuk tersusun di sekitarnya.
  final bool animateIntro;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final _username = TextEditingController();
  final _password = TextEditingController();
  late List<FlashMessage> _messages = widget.messages;
  ApiErrors _errors = ApiErrors.empty;
  bool _loading = false;
  bool _obscure = true;

  // SSO: di web tab SSO bisa ditutup tanpa kabar, jadi percobaan lama
  // diabaikan bila pengguna menekan tombol lagi.
  int _ssoAttempt = 0;
  bool _ssoWaiting = false;

  @override
  void dispose() {
    for (final a in _items) {
      a.dispose();
    }
    _intro.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    // Login password membatalkan SSO yang masih menunggu.
    _ssoAttempt++;
    _ssoWaiting = false;
    final username = _username.text.trim();
    final password = _password.text;
    if (username.isEmpty || password.isEmpty) {
      setState(
        () => _errors = ApiErrors({
          if (username.isEmpty) 'username': [requiredFieldMessage],
          if (password.isEmpty) 'password': [requiredFieldMessage],
        }, const []),
      );
      return;
    }
    setState(() {
      _loading = true;
      _errors = ApiErrors.empty;
    });
    final request = context.read<BakaraRequest>();
    try {
      // Server menerima username atau email pada field `username`.
      final response = await request.login(ApiConfig.login, {
        'username': username,
        'password': password,
      });
      if (!mounted) return;
      if (request.loggedIn) {
        if (AuthEntryScope.of(context) != null) return;
        goTo(
          context,
          ProfilePage(messages: [FlashMessage.success('${response['message'] ?? 'Berhasil masuk.'}')]),
        );
        return;
      }
      setState(() => _errors = ApiErrors.fromResponse(response));
    } catch (_) {
      if (mounted) {
        setState(
          () => _errors = ApiErrors(const {}, [
            'Tidak dapat terhubung ke server Bakara.',
          ]),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginSso() async {
    final attempt = ++_ssoAttempt;
    setState(() {
      _ssoWaiting = true;
      _messages = const [];
    });
    final request = context.read<BakaraRequest>();
    try {
      final response = await request.loginWithSso();
      if (!mounted || attempt != _ssoAttempt) return;
      if (response == null) return; // dibatalkan
      if (request.loggedIn && response['status'] == true) {
        if (AuthEntryScope.of(context) != null) return;
        goTo(
          context,
          ProfilePage(
            messages: [
              FlashMessage(
                '${response['level'] ?? 'success'}',
                '${response['message'] ?? 'Berhasil masuk.'}',
              ),
            ],
          ),
        );
        return;
      }
      setState(
        () => _messages = const [
          FlashMessage.error(BakaraRequest.ssoFailedMessage),
        ],
      );
    } catch (_) {
      if (mounted && attempt == _ssoAttempt) {
        setState(
          () => _messages = const [
            FlashMessage.error(BakaraRequest.ssoFailedMessage),
          ],
        );
      }
    } finally {
      if (mounted && attempt == _ssoAttempt) {
        setState(() => _ssoWaiting = false);
      }
    }
  }

  // --- Animasi pembuka -----------------------------------------------------
  //
  // Urutan (fraksi dari _introDuration):
  //   0.00–0.26  ikon tas-B muncul dengan pop + riak
  //   0.22–0.42  tulisan "Bakara" keluar dari balik ikon
  //   0.52–0.74  logo naik & mengecil ke tempatnya di bawah ilustrasi
  //   0.56–0.80  ilustrasi kampus turun & memudar masuk
  //   0.64–1.00  elemen formulir muncul satu per satu dari bawah
  static const _introDuration = Duration(milliseconds: 3400);
  static const _formStart = 0.64;
  static const _staggerStep = 0.028;
  static const _staggerSlots = 11;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: _introDuration,
  );
  late final List<CurvedAnimation> _items = [
    for (var i = 0; i < _staggerSlots; i++)
      CurvedAnimation(
        parent: _intro,
        curve: Interval(
          _formStart + i * _staggerStep,
          math.min(1.0, _formStart + i * _staggerStep + 0.2),
          curve: Curves.easeOutCubic,
        ),
      ),
  ];

  /// True setelah logo berada di tempatnya dan halaman boleh di-scroll.
  late bool _settled = !widget.animateIntro;

  @override
  void initState() {
    super.initState();
    if (widget.animateIntro) {
      _intro.forward().whenCompleteOrCancel(() {
        if (mounted) setState(() => _settled = true);
      });
    } else {
      // Di tab Profile cukup formulirnya yang muncul bertahap.
      _intro.value = _formStart;
      _intro.animateTo(1, duration: const Duration(milliseconds: 900));
    }
  }

  void _skipIntro() {
    if (_intro.isAnimating && _intro.value < 0.95) {
      _intro.animateTo(1, duration: const Duration(milliseconds: 350));
    }
  }

  double _phase(double begin, double end, [Curve curve = Curves.linear]) {
    if (!widget.animateIntro) return 1;
    final t = ((_intro.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  Widget _stagger(int slot, Widget child) {
    final a = _items[math.min(slot, _staggerSlots - 1)];
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.45),
          end: Offset.zero,
        ).animate(a),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildBakaraTheme(),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            final heroHeight = (size.height * 0.30).clamp(190.0, 290.0);
            final restTop = heroHeight - _logoLift;
            final bigIcon = introIconHeight(size.width);

            return Stack(
              children: [
                SingleChildScrollView(
                  physics: _settled
                      ? null
                      : const NeverScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      AnimatedBuilder(
                        animation: _intro,
                        builder: (context, child) {
                          final t = _phase(0.56, 0.80, Curves.easeOutCubic);
                          return Opacity(
                            opacity: t,
                            child: Transform.translate(
                              offset: Offset(0, -36 * (1 - t)),
                              child: child,
                            ),
                          );
                        },
                        child: _Hero(height: heroHeight),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -_logoLift),
                        child: _buildForm(),
                      ),
                    ],
                  ),
                ),
                if (!_settled) ...[
                  // Logo yang bergerak dari tengah layar ke tempatnya.
                  AnimatedBuilder(
                    animation: _intro,
                    builder: (context, _) {
                      final move = _phase(0.52, 0.74, Curves.easeInOutCubic);
                      final iconH = lerpDouble(bigIcon, _restIcon, move)!;
                      final width = BakaraLogo.fullWidth(iconH);
                      final centerTop = (size.height - bigIcon) / 2;
                      return Positioned(
                        top: lerpDouble(centerTop, restTop, move)!,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: SizedBox(
                            width: width,
                            child: Center(
                              child: BakaraLogo(
                                iconHeight: iconH,
                                icon: _phase(0.0, 0.26),
                                reveal: _phase(0.22, 0.42),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  // Tahan sentuhan selama animasi; ketuk untuk melewati.
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _skipIntro,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// Seberapa jauh logo menumpang ke bagian bawah ilustrasi yang memudar.
  static const _logoLift = 26.0;

  /// Tinggi ikon logo saat sudah di tempatnya.
  static const _restIcon = 44.0;

  Widget _buildForm() {
    // Tetap ada setelah kembali dari halaman Daftar.
    final onGuest = widget.onGuest ?? AuthEntryScope.of(context)?.onGuest;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: _restIcon,
                child: _settled
                    ? const Center(child: BakaraLogo(iconHeight: _restIcon))
                    : null,
              ),
              const SizedBox(height: 22),
              _stagger(
                0,
                const Text(
                  'Selamat Datang Kembali',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: BakaraFonts.heading,
                    fontWeight: FontWeight.w800,
                    fontSize: 24,
                    color: AppColors.primaryNavy,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _stagger(
                1,
                const Text(
                  'Selamat datang kembali di Bakara!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondarySlate,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _stagger(
                2,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final m in _messages) BakaraAlert(m),
                    for (final e in _errors.general)
                      BakaraAlert(FlashMessage.error(e)),
                  ],
                ),
              ),
              _stagger(
                3,
                _SoftField(
                  controller: _username,
                  hint: 'Username atau Email',
                  icon: Icons.mail_outline_rounded,
                  errors: _errors.of('username') + _errors.of('email'),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                ),
              ),
              const SizedBox(height: 14),
              _stagger(
                4,
                _SoftField(
                  controller: _password,
                  hint: 'Password',
                  icon: Icons.lock_outline_rounded,
                  errors: _errors.of('password'),
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _submit(),
                  suffix: IconButton(
                    tooltip: _obscure
                        ? 'Tampilkan password'
                        : 'Sembunyikan password',
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.textSecondarySlate,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _stagger(
                5,
                _PrimaryPillButton(
                  label: 'Masuk',
                  loading: _loading,
                  onPressed: _loading ? null : _submit,
                ),
              ),
              const SizedBox(height: 20),
              _stagger(
                6,
                const Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.borderLight)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'atau',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondarySlate,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.borderLight)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _stagger(
                7,
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFF5F7FA),
                      foregroundColor: AppColors.primaryNavy,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontFamily: BakaraFonts.body,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    onPressed: _loading ? null : _loginSso,
                    icon: const Icon(Icons.school_rounded, size: 20),
                    label: Text(
                      _ssoWaiting
                          ? 'Menunggu login SSO UI…'
                          : 'Masuk dengan SSO UI',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              _stagger(
                8,
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    const Text(
                      'Belum punya akun? ',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondarySlate,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => goTo(context, const RegisterPage()),
                      child: const Text(
                        'Daftar sekarang',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (onGuest != null) ...[
                const SizedBox(height: 18),
                _stagger(
                  9,
                  Center(
                    child: TextButton.icon(
                      onPressed: onGuest,
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Jelajahi sebagai Tamu'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFB7791F),
                        textStyle: const TextStyle(
                          fontFamily: BakaraFonts.body,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              _stagger(10, const InfoFooterLinks()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ilustrasi kampus yang memudar ke putih di bagian bawah.
class _Hero extends StatelessWidget {
  const _Hero({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
          stops: [0, 0.55, 1],
        ).createShader(rect),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFF4DA), AppColors.softCreamBadge],
                ),
              ),
            ),
            Image.asset(
              'assets/images/hero-illustration.webp',
              fit: BoxFit.cover,
              alignment: const Alignment(0.6, -0.2),
            ),
          ],
        ),
      ),
    );
  }
}

/// Input berlatar abu lembut dengan ikon di kiri (tanpa garis tepi).
class _SoftField extends StatelessWidget {
  const _SoftField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.errors = const [],
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final List<String> errors;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1.4]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color, width: width),
        );
    return TextField(
      controller: controller,
      obscureText: obscureText,
      autocorrect: false,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onSubmitted: onSubmitted,
      style: const TextStyle(fontSize: 15, color: AppColors.primaryNavy),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14.5),
        filled: true,
        fillColor: const Color(0xFFF5F7FA),
        prefixIcon: Icon(icon, size: 20, color: AppColors.textSecondarySlate),
        suffixIcon: suffix,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        errorText: errors.isEmpty ? null : errors.join(' '),
        errorStyle: const TextStyle(fontSize: 12.5, color: Color(0xFFDC2626)),
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(AppColors.accentYellow, 1.6),
        errorBorder: border(const Color(0xFFFCA5A5)),
        focusedErrorBorder: border(const Color(0xFFDC2626), 1.6),
      ),
    );
  }
}

/// Tombol utama berbentuk pil dengan gradasi kuning Bakara.
class _PrimaryPillButton extends StatelessWidget {
  const _PrimaryPillButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFC445), AppColors.accentYellow],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40F5B82E),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onPressed,
          child: SizedBox(
            height: 54,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.primaryNavy,
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        fontFamily: BakaraFonts.body,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppColors.primaryNavy,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
