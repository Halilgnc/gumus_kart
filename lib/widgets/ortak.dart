import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';

/// "09.48" formatı (tasarımdaki noktalı saat stili).
String saatNoktali(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

/// "₺84,50" formatı.
String tlFormatla(double tutar) {
  final mutlak = tutar.abs();
  final tam = mutlak.truncate();
  final kurus = ((mutlak - tam) * 100).round().toString().padLeft(2, '0');
  return '₺$tam,$kurus';
}

/// "120 m" veya "1,3 km" formatı.
String mesafeFormatla(double metre) => metre < 1000
    ? '${metre.round()} m'
    : '${(metre / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

/// Saate göre karşılama metni.
String karsilamaMetni(DateTime simdi) {
  final s = simdi.hour;
  if (s >= 5 && s < 12) return 'Günaydın';
  if (s >= 12 && s < 18) return 'İyi günler';
  if (s >= 18 && s < 23) return 'İyi akşamlar';
  return 'İyi geceler';
}

/// Haftanın Türkçe gün adı.
String turkceGunAdi(DateTime t) {
  const gunler = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  return gunler[t.weekday - 1];
}

/// Tasarımdaki üst başlık bloğu (ör: "GÜMÜŞ KART / Ana sayfa").
class GumusUstBaslik extends StatelessWidget {
  final String ustYazi;
  final String baslik;
  final IconData sagIkon;
  final VoidCallback? onSagTik;
  final bool bildirimNoktasi;
  final bool solLogoGoster;
  final bool sagIkonGoster;
  final Widget? ekstraSagWidget;

  const GumusUstBaslik({
    super.key,
    required this.ustYazi,
    required this.baslik,
    this.sagIkon = Icons.notifications_none_rounded,
    this.onSagTik,
    this.bildirimNoktasi = false,
    this.solLogoGoster = false,
    this.sagIkonGoster = true,
    this.ekstraSagWidget,
  });

  @override
  Widget build(BuildContext context) {
    final karanlik = GumusTema.karanlikMi(context);
    final overlayStili = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: karanlik ? Brightness.light : Brightness.dark,
      statusBarBrightness: karanlik ? Brightness.dark : Brightness.light,
    );
    final seftaliZemin = GumusTema.seftaliRengi(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStili,
      child: Container(
        decoration: BoxDecoration(
          color: GumusTema.kartRengi(context),
          border: Border(
            bottom: BorderSide(color: GumusTema.kenarlikRengi(context), width: 1),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (solLogoGoster) ...[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: GumusTema.turuncu.withValues(alpha: 0.18),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/gumus_kart_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ustYazi.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.9,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        baslik,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: GumusTema.metinAnaRengi(context),
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                if (ekstraSagWidget != null) ...[
                  ekstraSagWidget!,
                  if (sagIkonGoster) const SizedBox(width: 8),
                ],
                if (sagIkonGoster)
                  GumusBasmaEfekti(
                    basiliOlcek: 0.92,
                    child: Material(
                      color: seftaliZemin,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onSagTik,
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(sagIkon, color: GumusTema.turuncu, size: 22),
                              if (bildirimNoktasi)
                                Positioned(
                                  top: 11,
                                  right: 12,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: GumusTema.turuncu,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: seftaliZemin,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Yumuşak şeftali zeminli hat kodu rozeti (örn. [H1]).
class HatKoduEtiketi extends StatelessWidget {
  final Hat hat;
  final bool doluTuruncu;

  const HatKoduEtiketi({
    super.key,
    required this.hat,
    this.doluTuruncu = false,
  });

  @override
  Widget build(BuildContext context) {
    final karanlik = GumusTema.karanlikMi(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: doluTuruncu ? GumusTema.turuncu : GumusTema.seftaliRengi(context),
        borderRadius: BorderRadius.circular(10),
        border: (!doluTuruncu && karanlik)
            ? Border.all(color: GumusTema.seftaliKenarRengi(context), width: 1)
            : null,
      ),
      child: Text(
        hat.kod,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: doluTuruncu
              ? Colors.white
              : (karanlik ? GumusTema.turuncuAcik : GumusTema.turuncuKoyu),
        ),
      ),
    );
  }
}

/// Her 20 saniyede bir ekranı güncelleyen zamanlayıcı sarmalayıcı.
class ZamanlayiciYenileyici extends StatefulWidget {
  final Widget Function(BuildContext context, DateTime simdi) builder;

  const ZamanlayiciYenileyici({super.key, required this.builder});

  @override
  State<ZamanlayiciYenileyici> createState() => _ZamanlayiciYenileyiciState();
}

class _ZamanlayiciYenileyiciState extends State<ZamanlayiciYenileyici> {
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, DateTime.now());
}

/// Çevrimdışı mod veya bekleyen işlem kuyruğu için ince üst bilgi şeridi (B2).
class CevrimdisiDurumSeridi extends StatelessWidget {
  const CevrimdisiDurumSeridi({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final cevrimdisi = provider.cevrimdisiMi;
    final bekleyen = provider.bekleyenIslemler.length;

    if (!cevrimdisi && bekleyen == 0) {
      return const SizedBox.shrink();
    }

    final renk = cevrimdisi ? GumusTema.turuncuKoyu : GumusTema.basari;
    final metin = cevrimdisi
        ? 'Çevrimdışı mod · Kayıtlı saatler, biletler ve ${provider.kalanCevrimdisiBinisHakki} QR biniş hakkı aktif'
        : '$bekleyen bekleyen işlem var · Senkronize et';

    return Material(
      color: renk,
      child: InkWell(
        onTap: cevrimdisi
            ? () async {
                final baglandi = await provider.baglantiKontrolEt();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text(
                      baglandi && !provider.cevrimdisiSimulasyon
                          ? 'İnternet bağlantısı geri geldi.'
                          : (provider.cevrimdisiSimulasyon
                              ? 'Test amaçlı çevrimdışı mod açık. Profil\'den kapatabilirsiniz.'
                              : 'Hâlâ internet bağlantısı bulunamadı.'),
                    ),
                  ),
                );
              }
            : () {
                final sayi = provider.bekleyenIslemleriSenkronizeEt();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text(
                      '$sayi bekleyen işlem başarıyla senkronize edildi.',
                    ),
                  ),
                );
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            children: [
              Icon(
                cevrimdisi ? Icons.wifi_off_rounded : Icons.cloud_done_rounded,
                size: 15,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  metin,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              if (!cevrimdisi)
                const Icon(
                  Icons.sync_rounded,
                  size: 15,
                  color: Colors.white,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yaylanma ve titreşim olmadan yalnızca hafif içeri çökme (`scale`) +
/// yumuşak opaklık tepkisi veren ortak dokunma animasyon sarmalayıcısı.
class GumusBasmaEfekti extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double basiliOlcek;
  final bool opaklikEfekti;
  final bool etkin;

  const GumusBasmaEfekti({
    super.key,
    required this.child,
    this.onTap,
    this.basiliOlcek = 0.96,
    this.opaklikEfekti = true,
    this.etkin = true,
  });

  @override
  State<GumusBasmaEfekti> createState() => _GumusBasmaEfektiState();
}

class _GumusBasmaEfektiState extends State<GumusBasmaEfekti> {
  bool _basili = false;
  Offset? _baslangic;

  void _durumGuncelle(bool yeni) {
    if (_basili == yeni || !mounted) return;
    setState(() => _basili = yeni);
  }

  @override
  Widget build(BuildContext context) {
    final animasyonlu = AnimatedScale(
      scale: (widget.etkin && _basili) ? widget.basiliOlcek : 1.0,
      duration: Duration(milliseconds: _basili ? 90 : 120),
      curve: Curves.easeOutCubic,
      child: widget.opaklikEfekti
          ? AnimatedOpacity(
              opacity: (widget.etkin && _basili) ? 0.92 : 1.0,
              duration: Duration(milliseconds: _basili ? 90 : 120),
              curve: Curves.easeOutCubic,
              child: widget.child,
            )
          : widget.child,
    );

    final dinleyici = Listener(
      onPointerDown: widget.etkin
          ? (e) {
              _baslangic = e.position;
              _durumGuncelle(true);
            }
          : null,
      onPointerMove: widget.etkin
          ? (e) {
              if (_basili &&
                  _baslangic != null &&
                  (e.position - _baslangic!).distance > 10.0) {
                _durumGuncelle(false);
              }
            }
          : null,
      onPointerUp: (_) {
        _baslangic = null;
        _durumGuncelle(false);
      },
      onPointerCancel: (_) {
        _baslangic = null;
        _durumGuncelle(false);
      },
      child: animasyonlu,
    );

    if (widget.onTap != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.etkin ? widget.onTap : null,
        child: dinleyici,
      );
    }
    return dinleyici;
  }
}
