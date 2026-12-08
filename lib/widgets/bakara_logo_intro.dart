import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Logo resmi Bakara (ikon tas-B + tulisan "Bakara") yang bisa "dibangun".
///
/// Ikon dan tulisan diambil dari `logo-bakara.webp` lalu disusun ulang dengan
/// proporsi aslinya, sehingga saat [icon] dan [reveal] bernilai 1 hasilnya
/// sama persis dengan logo resmi.
///
/// * [icon] 0→1: ikon muncul dengan efek pop (membesar melewati ukuran lalu
///   kembali) disertai riak krem di belakangnya.
/// * [reveal] 0→1: tulisan "Bakara" keluar ke kanan dari balik ikon. Selama
///   itu lebar logo bertambah, jadi logo tetap di tengah.
class BakaraLogo extends StatelessWidget {
  const BakaraLogo({
    super.key,
    required this.iconHeight,
    this.icon = 1,
    this.reveal = 1,
  });

  /// Tinggi ikon; ukuran lain mengikuti proporsi logo resmi.
  final double iconHeight;
  final double icon;
  final double reveal;

  // Proporsi dari logo resmi, relatif terhadap tinggi ikon.
  static const _iconWidth = 0.774;
  static const _gap = 0.245;
  static const _textHeight = 0.530;
  static const _textWidth = 2.216;
  static const _textTop = 0.197;

  /// Lebar logo utuh untuk [iconHeight] tertentu.
  static double fullWidth(double iconHeight) =>
      iconHeight * (_iconWidth + _gap + _textWidth);

  @override
  Widget build(BuildContext context) {
    final h = iconHeight;
    final iconW = h * _iconWidth;
    final tail = h * (_gap + _textWidth);
    final r = Curves.easeOutCubic.transform(reveal.clamp(0.0, 1.0));
    final p = icon.clamp(0.0, 1.0);

    // Pop: membesar sampai ~112% lalu kembali ke 100%.
    final scale = p == 0 ? 0.0 : Curves.easeOutBack.transform(p) * 0.85 + 0.15;
    final iconOpacity = (p / 0.35).clamp(0.0, 1.0);
    final tilt = (1 - Curves.easeOutCubic.transform(p)) * -0.18;

    return SizedBox(
      height: h,
      width: iconW + tail * r,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Tulisan, terpotong di sisi kiri agar tampak keluar dari balik ikon.
          if (r > 0)
            Positioned(
              left: iconW,
              top: 0,
              bottom: 0,
              width: tail * r,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.centerRight,
                  minWidth: tail,
                  maxWidth: tail,
                  child: Opacity(
                    opacity: (r / 0.4).clamp(0.0, 1.0),
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: h * _gap,
                        top: h * _textTop,
                      ),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Image.asset(
                          'assets/images/logo-bakara-wordmark.png',
                          height: h * _textHeight,
                          width: h * _textWidth,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Riak krem di belakang ikon.
          if (p > 0.25 && p < 1)
            Positioned(
              left: iconW / 2 - h,
              top: -h / 2,
              width: h * 2,
              height: h * 2,
              child: IgnorePointer(child: _Ripple(progress: (p - 0.25) / 0.75)),
            ),
          Positioned(
            left: 0,
            top: 0,
            width: iconW,
            height: h,
            child: Opacity(
              opacity: iconOpacity,
              child: Transform.rotate(
                angle: tilt,
                child: Transform.scale(
                  scale: scale,
                  child: Image.asset(
                    'assets/images/logo-bakara-icon.png',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ripple extends StatelessWidget {
  const _Ripple({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final t = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    return CustomPaint(painter: _RipplePainter(t));
  }
}

class _RipplePainter extends CustomPainter {
  _RipplePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide / 2;
    final fade = 1 - t;
    // Lingkaran isi krem lembut.
    canvas.drawCircle(
      center,
      maxR * (0.35 + 0.65 * t),
      Paint()..color = AppColors.softCreamBadge.withValues(alpha: 0.9 * fade),
    );
    // Cincin kuning tipis yang mengembang lebih jauh.
    canvas.drawCircle(
      center,
      maxR * (0.4 + 0.75 * t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, maxR * 0.05 * fade)
        ..color = AppColors.accentYellow.withValues(alpha: 0.55 * fade),
    );
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}

/// Layar pembuka singkat saat sesi masih tersimpan: logo dibangun di tengah
/// layar putih, lalu [onFinished] dipanggil.
class BakaraLogoSplash extends StatefulWidget {
  const BakaraLogoSplash({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<BakaraLogoSplash> createState() => _BakaraLogoSplashState();
}

class _BakaraLogoSplashState extends State<BakaraLogoSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenCompleteOrCancel(() {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final h = introIconHeight(constraints.maxWidth);
          return Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final v = _controller.value;
                return BakaraLogo(
                  iconHeight: h,
                  icon: (v / 0.42).clamp(0.0, 1.0),
                  reveal: ((v - 0.38) / 0.32).clamp(0.0, 1.0),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Tinggi ikon saat logo tampil besar di tengah layar.
double introIconHeight(double screenWidth) =>
    math.max(0.0, math.min(76.0, (screenWidth - 72) / (0.774 + 0.245 + 2.216)));
