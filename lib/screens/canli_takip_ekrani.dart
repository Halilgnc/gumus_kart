import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/harita_rota_servisi.dart';
import '../services/konum_servisi.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/arac_detay_sheet.dart';
import '../widgets/harita_ortak.dart';
import '../widgets/ortak.dart';

/// Harita üzerinde seçili hattın gerçekçi vadi/cadde güzergahını,
/// uydu/sokak/arazi/gece katmanlarını ve hareket halindeki dolmuş/otobüsleri
/// pürüzsüz canlı animasyonla gösterir.
class CanliTakipEkrani extends StatefulWidget {
  final String? baslangicHatId;

  const CanliTakipEkrani({super.key, this.baslangicHatId});

  @override
  State<CanliTakipEkrani> createState() => _CanliTakipEkraniState();
}

class _CanliTakipEkraniState extends State<CanliTakipEkrani> {
  final MapController _harita = MapController();
  late String _aktifHatId;
  late Timer _animTimer;

  HaritaKatmanTipi? _kullaniciKatmani;
  bool _simulasyonOnizleme = false;
  DateTime _simdi = DateTime.now();
  double _ilerleme = 0.22; // Simülasyon modunda 0.0 -> 1.0 arası araç konumu
  double _nabiz = 0.0; // Mavi GPS noktası nabız fazı
  int _seciliAracIndex = 0;
  String? _seciliDurakId;

  @override
  void initState() {
    super.initState();
    _aktifHatId = widget.baslangicHatId ?? 'h1';
    _animTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      setState(() {
        _simdi = DateTime.now();
        if (_simulasyonOnizleme) {
          _ilerleme = (_ilerleme + 0.0020) % 1.0;
        }
        _nabiz = (_nabiz + 0.08) % 1.0;
      });
    });
  }

  @override
  void dispose() {
    _animTimer.cancel();
    super.dispose();
  }

  void _rotayiSigdir(List<LatLng> noktalar) {
    if (noktalar.length < 2) return;
    _harita.fitCamera(
      CameraFit.coordinates(
        coordinates: noktalar,
        padding: const EdgeInsets.fromLTRB(44, 120, 64, 240),
      ),
    );
  }

  Future<void> _konumumaOdakla(UlasimProvider provider) async {
    try {
      final konum = await KonumServisi.mevcutKonum();
      provider.konumGuncelle(konum);
      if (!mounted) return;
      _harita.move(konum, 16.0);
    } on KonumHatasi catch (e) {
      if (!mounted) return;
      _harita.move(provider.kullaniciKonumu, 15.6);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('${e.mesaj} Merkez referans konumuna odaklandı.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final aktifKatman = varsayilanHaritaKatmani(
      context,
      kullaniciSecimi: _kullaniciKatmani,
    );

    final aktifHat = provider.hatBul(_aktifHatId);
    final duraklar = provider.hattinDuraklari(aktifHat);
    final tersDuraklar = duraklar.reversed.toList();
    final rotaNoktalari = gercekciHatRotasi(duraklar);
    final yonOklari = HaritaRotaServisi.rotaYonOklari(duraklar, adet: 6);
    final hatKm = HaritaRotaServisi.rotaUzunluguKm(duraklar);

    final aktifAraclar = _simulasyonOnizleme
        ? <CanliSeferAraci>[
            CanliSeferAraci(
              id: '${aktifHat.id}_sim_g',
              hat: aktifHat,
              donusMu: false,
              kalkisSaati: 'Önizleme',
              ilerleme: _ilerleme,
              plaka: aktifHat.tip == HatTipi.otobus
                  ? '29 BLD 014'
                  : '29 M 0029',
              hizKms: 38,
              doluluk: 'Müsait',
              simulasyonMu: true,
            ),
            CanliSeferAraci(
              id: '${aktifHat.id}_sim_d',
              hat: aktifHat,
              donusMu: true,
              kalkisSaati: 'Önizleme',
              ilerleme: (_ilerleme + 0.48) % 1.0,
              plaka: aktifHat.tip == HatTipi.otobus
                  ? '29 BLD 029'
                  : '29 M 0061',
              hizKms: 34,
              doluluk: 'Orta Yoğun',
              simulasyonMu: true,
            ),
          ]
        : provider.aktifSeferAraclari(aktifHat, _simdi);

    final aracKonumlari = aktifAraclar
        .map(
          (a) => aracKonumuVeAcisi(
            a.donusMu ? tersDuraklar : duraklar,
            a.ilerleme,
            rotaNoktalari: a.donusMu ? null : rotaNoktalari,
            duraklarArasiDakika: aktifHat.duraklarArasiDakika,
          ),
        )
        .toList();

    final guvenliIndex = aktifAraclar.isEmpty
        ? 0
        : _seciliAracIndex.clamp(0, aktifAraclar.length - 1);
    final seciliSefer =
        aktifAraclar.isEmpty ? null : aktifAraclar[guvenliIndex];
    final seciliArac =
        aracKonumlari.isEmpty ? null : aracKonumlari[guvenliIndex];
    final yonAdi = seciliSefer == null
        ? ''
        : (seciliSefer.donusMu
            ? '${duraklar.first.ad} yönü'
            : '${duraklar.last.ad} yönü');
    final sonrakiSeferMetni = provider.sonrakiKalkisBilgisi(aktifHat, _simdi);

    final seciliDurak = _seciliDurakId != null &&
            duraklar.any((d) => d.id == _seciliDurakId)
        ? duraklar.firstWhere((d) => d.id == _seciliDurakId)
        : null;

    Durak? enYakinDurak;
    double? enYakinDurakMetre;
    for (final d in duraklar) {
      final mesafe = provider.duragaMesafe(d);
      if (enYakinDurakMetre == null || mesafe < enYakinDurakMetre) {
        enYakinDurak = d;
        enYakinDurakMetre = mesafe;
      }
    }

    final nabizDegeri = 0.5 + 0.5 * math.sin(_nabiz * 2 * math.pi);

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: Column(
        children: [
          GumusUstBaslik(
            ustYazi: 'ANLIK HARİTA · ${aktifKatman.etiket.toUpperCase()}',
            baslik: 'Canlı takip',
            sagIkon: Icons.arrow_back_rounded,
            onSagTik: () => Navigator.pop(context),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _harita,
                  options: MapOptions(
                    backgroundColor: aktifKatman.koyuZeminMi
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFF1EFEA),
                    initialCameraFit: CameraFit.coordinates(
                      coordinates: rotaNoktalari,
                      padding: const EdgeInsets.fromLTRB(44, 120, 64, 240),
                    ),
                    onTap: (_, __) {
                      if (_seciliDurakId != null) {
                        setState(() => _seciliDurakId = null);
                      }
                    },
                  ),
                  children: [
                    ...haritaKatmanlariOlustur(
                      aktifKatman,
                      atifGoster: false,
                    ),

                    // Google / Apple Haritalar tarzı çift katmanlı (dış kontur + iç hat) rota çizgisi
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: rotaNoktalari,
                          color: aktifKatman.koyuZeminMi
                              ? Colors.white.withValues(alpha: 0.92)
                              : Colors.white,
                          strokeWidth: 9.2,
                          borderStrokeWidth: aktifKatman.koyuZeminMi ? 0.0 : 1.4,
                          borderColor: aktifHat.renk.withValues(alpha: 0.35),
                        ),
                        Polyline(
                          points: rotaNoktalari,
                          color: aktifHat.renk,
                          strokeWidth: 5.5,
                        ),
                      ],
                    ),

                    // Güzergah akış yönü okları + duraklar + mavi konum noktası + canlı araçlar
                    MarkerLayer(
                      markers: [
                        // Güzergah yön okları
                        ...yonOklari.map(
                          (ok) => Marker(
                            point: ok.konum,
                            width: 16,
                            height: 16,
                            alignment: Alignment.center,
                            child: IgnorePointer(
                              child: Transform.rotate(
                                angle: ok.aci,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: aktifHat.renk,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.keyboard_arrow_up_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Durak işaretçileri (ilk/son durak ve seçili durak etiketli)
                        ...List.generate(duraklar.length, (i) {
                          final d = duraklar[i];
                          final ucDurakMi =
                              i == 0 || i == duraklar.length - 1;
                          final seciliMi = d.id == seciliDurak?.id;
                          return durakIsaretcisi(
                            d,
                            renk: aktifHat.renk,
                            secili: seciliMi,
                            etiketGoster: ucDurakMi || seciliMi,
                            koyuHarita: aktifKatman.koyuZeminMi,
                            onTap: () {
                              setState(() => _seciliDurakId = d.id);
                              _harita.move(
                                d.konum,
                                math.max(_harita.camera.zoom, 15.2),
                              );
                            },
                          );
                        }),

                        // Kullanıcının nabızlı mavi GPS noktası
                        kullaniciKonumIsaretcisi(
                          provider.kullaniciKonumu,
                          nabiz: nabizDegeri,
                          onTap: () => _konumumaOdakla(provider),
                        ),

                        // Gerçek sefer saatine veya simülasyon önizlemesine göre araçlar
                        for (var i = 0; i < aracKonumlari.length; i++)
                          _canliAracIsaretcisi(
                            konum: aracKonumlari[i].$1,
                            aci: aracKonumlari[i].$2,
                            hat: aktifHat,
                            secili: i == guvenliIndex,
                            onTap: () => setState(() {
                              _seciliAracIndex = i;
                              _seciliDurakId = null;
                            }),
                          ),
                      ],
                    ),

                    haritaAtfi(
                      tip: aktifKatman,
                      hiza: Alignment.topRight,
                    ),
                  ],
                ),

                // Üstte yatay hat seçici haplar
                Positioned(
                  top: 12,
                  left: 14,
                  right: 14,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: provider.hatlar.map((h) {
                        final secili = h.id == aktifHat.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GumusBasmaEfekti(
                            basiliOlcek: 0.94,
                            onTap: () {
                              final yeniDuraklar = provider.hattinDuraklari(h);
                              final yeniRota = gercekciHatRotasi(yeniDuraklar);
                              setState(() {
                                _aktifHatId = h.id;
                                _seciliDurakId = null;
                                _seciliAracIndex = 0;
                              });
                              _rotayiSigdir(yeniRota);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8.5,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? h.renk
                                    : GumusTema.kartRengi(context)
                                        .withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: secili
                                      ? h.renk
                                      : GumusTema.kenarlikRengi(context),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        Colors.black.withValues(alpha: 0.14),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    h.tip == HatTipi.otobus
                                        ? Icons.directions_bus_rounded
                                        : Icons.airport_shuttle_rounded,
                                    size: 15,
                                    color: secili ? Colors.white : h.renk,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${h.kod} · ${h.ad}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: secili
                                          ? Colors.white
                                          : GumusTema.metinAnaRengi(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                // Sol üstte hızlı 4 modlu Harita Katman Seçici (Sokak / Uydu / Arazi / Gece)
                Positioned(
                  top: 58,
                  left: 14,
                  child: HaritaHizliKatmanSecici(
                    aktif: aktifKatman,
                    onSecildi: (yeni) =>
                        setState(() => _kullaniciKatmani = yeni),
                  ),
                ),

                // Sağ üstte yüzen Harita Kontrol Çubuğu (Katman detayı, +/-, Konumum, Rota sığdır)
                Positioned(
                  top: 102,
                  right: 14,
                  child: HaritaKontrolCubugu(
                    aktifKatman: aktifKatman,
                    onKatmanDegisti: (yeni) =>
                        setState(() => _kullaniciKatmani = yeni),
                    onYakinlastir: () => _harita.move(
                      _harita.camera.center,
                      (_harita.camera.zoom + 1.0).clamp(9.0, 18.5),
                    ),
                    onUzaklastir: () => _harita.move(
                      _harita.camera.center,
                      (_harita.camera.zoom - 1.0).clamp(9.0, 18.5),
                    ),
                    onKonumumaOdakla: () => _konumumaOdakla(provider),
                    onRotayiSigdir: () => _rotayiSigdir(rotaNoktalari),
                  ),
                ),

                // Altta seçili durak bilgi balonu + canlı araç telemetri kartı
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 16,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (seciliDurak != null) ...[
                        _SeciliDurakBalonu(
                          durak: seciliDurak,
                          gecenHatlar:
                              provider.duraktanGecenHatlar(seciliDurak.id),
                          mesafeMetre: provider.duragaMesafe(seciliDurak),
                          onKapat: () =>
                              setState(() => _seciliDurakId = null),
                          onPaylas: () => disHaritaPaylasimAc(
                            context,
                            baslik: seciliDurak.ad,
                            altBaslik:
                                '${seciliDurak.kod} · Gümüşhane Toplu Taşıma Durağı',
                            konum: seciliDurak.konum,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      Container(
                        decoration:
                            GumusTema.kartDekorasyonu(context, yaricap: 22),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                HatKoduEtiketi(
                                  hat: aktifHat,
                                  doluTuruncu: true,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        aktifHat.ad,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              GumusTema.metinAnaRengi(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        seciliArac != null
                                            ? 'Sıradaki durak: ${seciliArac.$3.ad}'
                                            : sonrakiSeferMetni,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: GumusTema.metinIkincilRengi(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (_simulasyonOnizleme)
                                  GestureDetector(
                                    onTap: () => setState(
                                      () => _simulasyonOnizleme = false,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: GumusTema.seftaliRengi(context),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: GumusTema.turuncu
                                              .withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: const Text(
                                        'Önizleme · Canlıya dön',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: GumusTema.turuncu,
                                        ),
                                      ),
                                    ),
                                  )
                                else if (aktifAraclar.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: karanlik
                                          ? GumusTema.basari
                                              .withValues(alpha: 0.20)
                                          : const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${aktifAraclar.length} araç yolda',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: GumusTema.basari,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: GumusTema.arkaPlanRengi(context),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: GumusTema.kenarlikRengi(context),
                                      ),
                                    ),
                                    child: Text(
                                      'Sefer dışı',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: GumusTema.metinIkincilRengi(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 11),

                            if (seciliSefer == null || seciliArac == null) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: GumusTema.arkaPlanRengi(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: GumusTema.kenarlikRengi(context),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Şu an yolda aktif araç yok',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: GumusTema.metinAnaRengi(context),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      sonrakiSeferMetni,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: GumusTema.metinIkincilRengi(
                                          context,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: GumusTema.turuncu,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            _simulasyonOnizleme = true;
                                            _seciliAracIndex = 0;
                                          });
                                        },
                                        icon: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 18,
                                        ),
                                        label: const Text(
                                          'Simülasyon Önizle',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              // Aktif sefer araç seçici satırı
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (var i = 0;
                                        i < aktifAraclar.length;
                                        i++) ...[
                                      if (i > 0) const SizedBox(width: 8),
                                      SizedBox(
                                        width: aktifAraclar.length <= 2
                                            ? (MediaQuery.of(context)
                                                        .size
                                                        .width -
                                                    68) /
                                                2
                                            : 150,
                                        child: _AracSecimHapi(
                                          etiket: aktifAraclar[i].simulasyonMu
                                              ? 'Araç ${i + 1} · ${aktifAraclar[i].donusMu ? 'Dönüş' : 'Gidiş'}'
                                              : '${aktifAraclar[i].kalkisSaati} · ${aktifAraclar[i].donusMu ? 'Dönüş' : 'Gidiş'}',
                                          secili: i == guvenliIndex,
                                          renk: aktifHat.renk,
                                          onTap: () {
                                            setState(
                                              () => _seciliAracIndex = i,
                                            );
                                            _harita.move(
                                              aracKonumlari[i].$1,
                                              15.4,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Canlı telemetri şeridi (Plaka, Hız, Doluluk, Kalan dk)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: GumusTema.seftaliRengi(context),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color:
                                        GumusTema.seftaliKenarRengi(context),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${seciliSefer.plaka} · ${seciliSefer.hizKms} km/s · ${seciliSefer.doluluk} · ${hatKm.toStringAsFixed(1).replaceAll('.', ',')} km',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              GumusTema.metinAnaRengi(context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '~${seciliArac.$4} dk',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: GumusTema.turuncu,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Alt aksiyon satırı: Araca odakla + Araç detayı
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            GumusTema.metinAnaRengi(context),
                                        side: BorderSide(
                                          color:
                                              GumusTema.kenarlikRengi(context),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 9,
                                          horizontal: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: () =>
                                          _harita.move(seciliArac.$1, 16.0),
                                      icon: Icon(
                                        Icons.gps_fixed_rounded,
                                        size: 16,
                                        color: aktifHat.renk,
                                      ),
                                      label: const Text(
                                        'Aracı Takip Et',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            GumusTema.seftaliRengi(context),
                                        foregroundColor: GumusTema.turuncu,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 9,
                                          horizontal: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: () => aracDetaySheetAc(
                                        context,
                                        hat: aktifHat,
                                        plaka: seciliSefer.plaka,
                                        yonAdi: yonAdi,
                                        siradakiDurak: seciliArac.$3,
                                        kalanDakika: seciliArac.$4,
                                        doluluk: seciliSefer.doluluk,
                                        hizKms: seciliSefer.hizKms,
                                        enYakinDurak: enYakinDurak,
                                        enYakinDurakMetre: enYakinDurakMetre,
                                      ),
                                      icon: const Icon(
                                        Icons.info_outline_rounded,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Araç detayı',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Yol kıvrım açısına göre yön oku dönen gerçekçi toplu taşıma aracı işaretçisi.
  Marker _canliAracIsaretcisi({
    required LatLng konum,
    required double aci,
    required Hat hat,
    required bool secili,
    required VoidCallback onTap,
  }) {
    return Marker(
      point: konum,
      width: 68,
      height: 68,
      alignment: Alignment.center,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Dönen yön konisi / ok halkası
            Transform.rotate(
              angle: aci,
              child: SizedBox(
                width: 58,
                height: 58,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: hat.renk,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.8),
                    ),
                    child: const Icon(
                      Icons.navigation_rounded,
                      size: 11,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            // Araç gövde dairesi
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: secili ? 42 : 37,
              height: secili ? 42 : 37,
              decoration: BoxDecoration(
                color: hat.renk,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: secili ? 3.2 : 2.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: hat.renk.withValues(alpha: secili ? 0.55 : 0.38),
                    blurRadius: secili ? 14 : 9,
                    spreadRadius: secili ? 2 : 1,
                  ),
                ],
              ),
              child: Icon(
                hat.tip == HatTipi.otobus
                    ? Icons.directions_bus_rounded
                    : Icons.airport_shuttle_rounded,
                color: Colors.white,
                size: secili ? 21 : 18,
              ),
            ),

            // Alt kısımda kompakt hat kodu rozeti (H1 / B1)
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.white, width: 1.2),
                ),
                child: Text(
                  hat.kod,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AracSecimHapi extends StatelessWidget {
  final String etiket;
  final bool secili;
  final Color renk;
  final VoidCallback onTap;

  const _AracSecimHapi({
    required this.etiket,
    required this.secili,
    required this.renk,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
        decoration: BoxDecoration(
          color: secili
              ? renk.withValues(alpha: 0.14)
              : GumusTema.arkaPlanRengi(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: secili ? renk : GumusTema.kenarlikRengi(context),
            width: secili ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.sensors_rounded,
              size: 14,
              color: secili ? renk : GumusTema.metinIkincilRengi(context),
            ),
            const SizedBox(width: 5),
            Text(
              etiket,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: secili ? renk : GumusTema.metinIkincilRengi(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeciliDurakBalonu extends StatelessWidget {
  final Durak durak;
  final List<Hat> gecenHatlar;
  final double mesafeMetre;
  final VoidCallback onKapat;
  final VoidCallback onPaylas;

  const _SeciliDurakBalonu({
    required this.durak,
    required this.gecenHatlar,
    required this.mesafeMetre,
    required this.onKapat,
    required this.onPaylas,
  });

  @override
  Widget build(BuildContext context) {
    final hatMetni = gecenHatlar.map((h) => h.kod).join(' · ');
    return Container(
      decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
      padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: GumusTema.seftaliRengi(context),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.directions_bus_filled_rounded,
              color: GumusTema.turuncu,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  durak.ad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${durak.kod} · ${mesafeFormatla(mesafeMetre)} · Hatlar: $hatMetni',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: GumusTema.metinIkincilRengi(context),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Dış haritada paylaş',
            visualDensity: VisualDensity.compact,
            onPressed: onPaylas,
            icon: const Icon(
              Icons.ios_share_rounded,
              size: 18,
              color: GumusTema.turuncu,
            ),
          ),
          IconButton(
            tooltip: 'Kapat',
            visualDensity: VisualDensity.compact,
            onPressed: onKapat,
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: GumusTema.metinIkincilRengi(context),
            ),
          ),
        ],
      ),
    );
  }
}
