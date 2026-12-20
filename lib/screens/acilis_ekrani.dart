import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import 'ana_ekran.dart';
import 'giris_ekrani.dart';
import 'sade_ana_ekran.dart';
import 'yonetici_ekrani.dart';

/// Görsel 1'deki 29 GÜMÜŞ KART açılış (splash) ekranı.
class AcilisEkrani extends StatefulWidget {
  const AcilisEkrani({super.key});

  @override
  State<AcilisEkrani> createState() => _AcilisEkraniState();
}

class _AcilisEkraniState extends State<AcilisEkrani>
    with SingleTickerProviderStateMixin {
  late final AnimationController _kontrol;
  late final Animation<double> _opaklik;
  late final Animation<double> _olcek;

  @override
  void initState() {
    super.initState();
    _kontrol = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();

    _opaklik = CurvedAnimation(
      parent: _kontrol,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _olcek = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _kontrol,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );

    _kontrol.addStatusListener((durum) {
      if (durum == AnimationStatus.completed && mounted) {
        final provider = context.read<UlasimProvider>();
        final Widget hedef = !provider.oturumAcikMi
            ? const GirisEkrani()
            : (provider.yoneticiMi
                ? const YoneticiEkrani()
                : (provider.sadeModAktif
                    ? const SadeAnaEkran()
                    : const AnaEkran()));
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 450),
            pageBuilder: (_, __, ___) => hedef,
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: GumusTema.turuncu,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFEB571F), Color(0xFFE34C15)],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Sağ üstteki dekoratif rota çizgisi ve durak halkası
              Positioned.fill(
                child: CustomPaint(painter: _RotaDeseniCizici()),
              ),
              Positioned.fill(
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                    const Spacer(flex: 5),
                    FadeTransition(
                      opacity: _opaklik,
                      child: ScaleTransition(
                        scale: _olcek,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 176,
                              height: 176,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        Colors.black.withValues(alpha: 0.14),
                                    blurRadius: 28,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/images/gumus_kart_logo.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 26),
                            const Text(
                              'GÜMÜŞ KART',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Şehirdeki yolculuğun\nburadan başlar.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.90),
                                fontSize: 15,
                                height: 1.4,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(flex: 6),
                    // Alttaki animasyonlu çizgi ve GÜMÜŞHANE yazısı
                    AnimatedBuilder(
                      animation: _kontrol,
                      builder: (context, _) {
                        return Container(
                          width: 56,
                          height: 4,
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.30),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: FractionallySizedBox(
                            widthFactor:
                                (0.35 + 0.65 * _kontrol.value).clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'GÜMÜŞHANE',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Görsel 1'in sağ üst köşesindeki S-kıvrımlı ince durak/hat çizgisi.
class _RotaDeseniCizici extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cizgi = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final solX = size.width * 0.64;
    final sagX = size.width * 0.935;
    const ustY = 66.0;
    final ortaY = size.height * 0.205;
    final altY = size.height * 0.305;
    const r = 26.0;

    final yol = Path()
      ..moveTo(size.width, ustY)
      ..lineTo(solX + r, ustY)
      ..arcToPoint(
        Offset(solX, ustY + r),
        radius: const Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(solX, ortaY - r)
      ..arcToPoint(
        Offset(solX + r, ortaY),
        radius: const Radius.circular(r),
        clockwise: false,
      )
      ..lineTo(sagX - r, ortaY)
      ..arcToPoint(
        Offset(sagX, ortaY + r),
        radius: const Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(sagX, altY - r)
      ..arcToPoint(
        Offset(sagX - r, altY),
        radius: const Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(size.width * 0.55, altY);

    canvas.drawPath(yol, cizgi);

    // Hat üzerindeki durak halkası
    final durakMerkezi = Offset(solX, ustY + (ortaY - ustY) * 0.64);
    final dolgu = Paint()
      ..color = const Color(0xFFEA551D)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(durakMerkezi, 7.5, dolgu);
    canvas.drawCircle(
      durakMerkezi,
      7.5,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
