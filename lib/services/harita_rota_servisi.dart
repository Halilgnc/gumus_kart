import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../models/models.dart';

/// Gümüşhane şehir içi ulaşım hatları için dağları kesen düz çizgiler yerine
/// Harşit Çayı vadisi, Atatürk Cad., Hasan Bey Cad., D885 Bağlarbaşı–Tekke
/// karayolu, Oltanbey–Hacıemin ve Mordut–TOKİ kıvrımlarını takip eden
/// gerçekçi yol geometrisi ve araç yön/konum hesaplama servisi.
List<LatLng> gercekciHatRotasi(List<Durak> duraklar) =>
    HaritaRotaServisi.gercekciHatRotasi(duraklar);

/// Yoğunlaştırılmış güzergah poligonu üzerinde [ilerleme] (`0.0`..`1.0`) oranına
/// göre aracın anlık koordinatını, radyan cinsinden yön açısını (`0` = Kuzey,
/// saat yönünde), sıradaki durağı ve tahmini kalan dakikayı döndürür.
(LatLng konum, double aci, Durak sonrakiDurak, int kalanDakika)
    aracKonumuVeAcisi(
  List<Durak> duraklar,
  double ilerleme, {
  List<LatLng>? rotaNoktalari,
  int duraklarArasiDakika = 3,
}) =>
        HaritaRotaServisi.aracKonumuVeAcisi(
          duraklar,
          ilerleme,
          rotaNoktalari: rotaNoktalari,
          duraklarArasiDakika: duraklarArasiDakika,
        );

class _RotaOnbellekKaydi {
  final List<LatLng> noktalar;
  final List<double> kumulatifMesafe;
  final List<double> durakMesafeleri;

  const _RotaOnbellekKaydi({
    required this.noktalar,
    required this.kumulatifMesafe,
    required this.durakMesafeleri,
  });

  double get toplamMesafe =>
      kumulatifMesafe.isEmpty ? 0.0 : kumulatifMesafe.last;
}

class _KoridorKenari {
  final String baslangicId;
  final String bitisId;
  final List<LatLng> araNoktalar;

  const _KoridorKenari(this.baslangicId, this.bitisId, this.araNoktalar);
}

class HaritaRotaServisi {
  HaritaRotaServisi._();

  static final Map<String, _RotaOnbellekKaydi> _onbellek = {};

  /// Gümüşhane gerçek cadde ve vadi koridoru segment tablosu.
  static const Map<String, LatLng> _bilinenDurakKonumlari = {
    'toki2': LatLng(40.4692, 39.4590),
    'mordut': LatLng(40.4665, 39.4640),
    'haciemin': LatLng(40.4715, 39.4730),
    'hasanbey': LatLng(40.4648, 39.4685),
    'eskihastane': LatLng(40.4628, 39.4722),
    'inonu': LatLng(40.4622, 39.4755),
    'sarikopru': LatLng(40.4612, 39.4775),
    'ataturk': LatLng(40.4603, 39.4814),
    'meydan': LatLng(40.4596, 39.4800),
    'ogretmenevi': LatLng(40.4588, 39.4828),
    'otogar': LatLng(40.4545, 39.4905),
    'dsi': LatLng(40.4495, 39.4965),
    'sanayi': LatLng(40.4445, 39.5025),
    'harsit': LatLng(40.4395, 39.5075),
    'universite': LatLng(40.4334, 39.5126),
    'hastane': LatLng(40.4356, 39.5173),
    'semadogan': LatLng(40.4255, 39.5270),
    'tekke': LatLng(40.4150, 39.5460),
  };

  static const List<_KoridorKenari> _koridorKenarlari = [
    // 2. Etap TOKİ – Mordut (Özcan Mah. / Harşit vadisi batı girişi)
    _KoridorKenari('toki2', 'mordut', [
      LatLng(40.4686, 39.4602),
      LatLng(40.4678, 39.4616),
      LatLng(40.4671, 39.4629),
    ]),
    // Mordut – Hasanbey Cad.
    _KoridorKenari('mordut', 'hasanbey', [
      LatLng(40.4660, 39.4653),
      LatLng(40.4655, 39.4667),
      LatLng(40.4651, 39.4677),
    ]),
    // Mordut – Oltanbey – Hacıemin tırmanış yolu
    _KoridorKenari('mordut', 'haciemin', [
      LatLng(40.4671, 39.4657),
      LatLng(40.4682, 39.4676),
      LatLng(40.4696, 39.4700),
      LatLng(40.4707, 39.4717),
    ]),
    // Hasanbey – Eski Hastane
    _KoridorKenari('hasanbey', 'eskihastane', [
      LatLng(40.4642, 39.4696),
      LatLng(40.4635, 39.4709),
      LatLng(40.4631, 39.4716),
    ]),
    // Eski Hastane – İnönü Mah. (Okullar Bölgesi)
    _KoridorKenari('eskihastane', 'inonu', [
      LatLng(40.4626, 39.4733),
      LatLng(40.4624, 39.4745),
    ]),
    // İnönü Mah. – Sarıköprü Kavşağı
    _KoridorKenari('inonu', 'sarikopru', [
      LatLng(40.4619, 39.4762),
      LatLng(40.4615, 39.4769),
    ]),
    // Sarıköprü – Atatürk Caddesi (Belediye Önü)
    _KoridorKenari('sarikopru', 'ataturk', [
      LatLng(40.4609, 39.4786),
      LatLng(40.4607, 39.4798),
      LatLng(40.4605, 39.4807),
    ]),
    // Sarıköprü – 15 Temmuz Zafer Meydanı (Hasan Bey Caddesi aksı)
    _KoridorKenari('sarikopru', 'meydan', [
      LatLng(40.4606, 39.4783),
      LatLng(40.4600, 39.4792),
    ]),
    // Atatürk Caddesi – 15 Temmuz Zafer Meydanı (Köprübaşı / Çarşı bağlantısı)
    _KoridorKenari('ataturk', 'meydan', [
      LatLng(40.4600, 39.4810),
      LatLng(40.4597, 39.4805),
    ]),
    // 15 Temmuz Zafer Meydanı – Öğretmenevi
    _KoridorKenari('meydan', 'ogretmenevi', [
      LatLng(40.4594, 39.4809),
      LatLng(40.4591, 39.4819),
    ]),
    // Atatürk Caddesi – Öğretmenevi
    _KoridorKenari('ataturk', 'ogretmenevi', [
      LatLng(40.4598, 39.4820),
      LatLng(40.4593, 39.4825),
    ]),
    // Öğretmenevi – Şehirlerarası Otogar (Harşit Çayı & D885 geçişi)
    _KoridorKenari('ogretmenevi', 'otogar', [
      LatLng(40.4581, 39.4844),
      LatLng(40.4573, 39.4862),
      LatLng(40.4563, 39.4880),
      LatLng(40.4553, 39.4894),
    ]),
    // Otogar – DSİ Durağı (D885 vadi virajları)
    _KoridorKenari('otogar', 'dsi', [
      LatLng(40.4533, 39.4920),
      LatLng(40.4520, 39.4935),
      LatLng(40.4507, 39.4950),
    ]),
    // DSİ – Sanayi Durağı
    _KoridorKenari('dsi', 'sanayi', [
      LatLng(40.4483, 39.4981),
      LatLng(40.4470, 39.4997),
      LatLng(40.4457, 39.5012),
    ]),
    // Sanayi – Harşit Lisesi Durağı
    _KoridorKenari('sanayi', 'harsit', [
      LatLng(40.4432, 39.5038),
      LatLng(40.4419, 39.5051),
      LatLng(40.4407, 39.5063),
    ]),
    // Harşit Lisesi – Bağlarbaşı Kampüsü (Üniversite)
    _KoridorKenari('harsit', 'universite', [
      LatLng(40.4381, 39.5088),
      LatLng(40.4365, 39.5101),
      LatLng(40.4349, 39.5114),
    ]),
    // Bağlarbaşı Kampüsü – Yeni Devlet Hastanesi (Bağlarbaşı bulvar tırmanışı)
    _KoridorKenari('universite', 'hastane', [
      LatLng(40.4337, 39.5141),
      LatLng(40.4344, 39.5154),
      LatLng(40.4351, 39.5164),
    ]),
    // Harşit Lisesi – Yeni Devlet Hastanesi (D3 direkt hastane kolu)
    _KoridorKenari('harsit', 'hastane', [
      LatLng(40.4381, 39.5088),
      LatLng(40.4364, 39.5103),
      LatLng(40.4346, 39.5126),
      LatLng(40.4343, 39.5146),
      LatLng(40.4351, 39.5163),
    ]),
    // Yeni Devlet Hastanesi – Sema Doğan / Akçakale
    _KoridorKenari('hastane', 'semadogan', [
      LatLng(40.4344, 39.5163),
      LatLng(40.4325, 39.5158),
      LatLng(40.4306, 39.5184),
      LatLng(40.4288, 39.5215),
      LatLng(40.4270, 39.5245),
    ]),
    // Bağlarbaşı Kampüsü – Sema Doğan / Akçakale (D885 ana aksı)
    _KoridorKenari('universite', 'semadogan', [
      LatLng(40.4321, 39.5148),
      LatLng(40.4306, 39.5180),
      LatLng(40.4288, 39.5214),
      LatLng(40.4270, 39.5245),
    ]),
    // Sema Doğan / Akçakale – Tekke Beldesi (D885 Gümüşhane–Bayburt yolu)
    _KoridorKenari('semadogan', 'tekke', [
      LatLng(40.4238, 39.5302),
      LatLng(40.4220, 39.5338),
      LatLng(40.4201, 39.5376),
      LatLng(40.4182, 39.5410),
      LatLng(40.4165, 39.5438),
    ]),
  ];

  /// İki komşu koridor düğümü arasındaki ara yol noktalarını bulur.
  static List<LatLng>? _dogrudanKenarAra(String aId, String bId) {
    for (final k in _koridorKenarlari) {
      if (k.baslangicId == aId && k.bitisId == bId) {
        return k.araNoktalar;
      }
      if (k.baslangicId == bId && k.bitisId == aId) {
        return k.araNoktalar.reversed.toList();
      }
    }
    return null;
  }

  /// Ekspres geçişlerde (ör. `dsi` -> `universite` veya `inonu` -> `mordut`)
  /// vadi yol ağındaki en kısa gerçek koridor zincirini BFS ile çözer.
  static List<String>? _koridorDugumYoluBul(String baslangicId, String bitisId) {
    if (!_bilinenDurakKonumlari.containsKey(baslangicId) ||
        !_bilinenDurakKonumlari.containsKey(bitisId)) {
      return null;
    }
    final kuyruk = <List<String>>[
      [baslangicId],
    ];
    final ziyaret = <String>{baslangicId};

    while (kuyruk.isNotEmpty) {
      final yol = kuyruk.removeAt(0);
      final son = yol.last;
      if (son == bitisId) return yol;

      for (final kenar in _koridorKenarlari) {
        String? komsu;
        if (kenar.baslangicId == son) {
          komsu = kenar.bitisId;
        } else if (kenar.bitisId == son) {
          komsu = kenar.baslangicId;
        }
        if (komsu != null && ziyaret.add(komsu)) {
          kuyruk.add([...yol, komsu]);
        }
      }
    }
    return null;
  }

  /// İki durak arasındaki ham kontrol noktalarını (başlangıç ve bitiş dahil) üretir.
  static List<LatLng> _ikiDurakArasiKontrolNoktalari(Durak a, Durak b) {
    if (a.id == b.id) return [a.konum];

    final dogrudan = _dogrudanKenarAra(a.id, b.id);
    if (dogrudan != null) {
      return [a.konum, ...dogrudan, b.konum];
    }

    final dugumYolu = _koridorDugumYoluBul(a.id, b.id);
    if (dugumYolu != null && dugumYolu.length >= 2) {
      final zincir = <LatLng>[a.konum];
      for (var i = 0; i < dugumYolu.length - 1; i++) {
        final u = dugumYolu[i];
        final v = dugumYolu[i + 1];
        final ara = _dogrudanKenarAra(u, v) ?? const <LatLng>[];
        zincir.addAll(ara);
        if (i + 1 < dugumYolu.length - 1) {
          final araDurakKonum = _bilinenDurakKonumlari[v];
          if (araDurakKonum != null) zincir.add(araDurakKonum);
        } else {
          zincir.add(b.konum);
        }
      }
      return zincir;
    }

    // Bilinmeyen / özel test durakları için yumuşak vadi eğrisi üret
    final dLat = b.konum.latitude - a.konum.latitude;
    final dLng = b.konum.longitude - a.konum.longitude;
    final dikLat = -dLng * 0.08;
    final dikLng = dLat * 0.08;
    return [
      a.konum,
      LatLng(
        a.konum.latitude + dLat * 0.33 + dikLat,
        a.konum.longitude + dLng * 0.33 + dikLng,
      ),
      LatLng(
        a.konum.latitude + dLat * 0.67 + dikLat * 0.5,
        a.konum.longitude + dLng * 0.67 + dikLng * 0.5,
      ),
      b.konum,
    ];
  }

  /// Catmull-Rom eğri enterpolasyonu ile kontrol noktalarını pürüzsüz yol
  /// kıvrımlarına dönüştürür; uç noktaları birebir korur.
  static List<LatLng> _catmullRomYumusat(
    List<LatLng> kontrol, {
    int altAdim = 5,
  }) {
    if (kontrol.length < 2) return List<LatLng>.from(kontrol);
    final sonuc = <LatLng>[kontrol.first];

    for (var i = 0; i < kontrol.length - 1; i++) {
      final p0 = i == 0 ? kontrol[i] : kontrol[i - 1];
      final p1 = kontrol[i];
      final p2 = kontrol[i + 1];
      final p3 = (i + 2 < kontrol.length) ? kontrol[i + 2] : kontrol[i + 1];

      for (var s = 1; s <= altAdim; s++) {
        final t = s / altAdim;
        final t2 = t * t;
        final t3 = t2 * t;

        final lat = 0.5 *
            ((2 * p1.latitude) +
                (-p0.latitude + p2.latitude) * t +
                (2 * p0.latitude -
                        5 * p1.latitude +
                        4 * p2.latitude -
                        p3.latitude) *
                    t2 +
                (-p0.latitude +
                        3 * p1.latitude -
                        3 * p2.latitude +
                        p3.latitude) *
                    t3);

        final lng = 0.5 *
            ((2 * p1.longitude) +
                (-p0.longitude + p2.longitude) * t +
                (2 * p0.longitude -
                        5 * p1.longitude +
                        4 * p2.longitude -
                        p3.longitude) *
                    t2 +
                (-p0.longitude +
                        3 * p1.longitude -
                        3 * p2.longitude +
                        p3.longitude) *
                    t3);

        sonuc.add(LatLng(lat, lng));
      }
    }

    sonuc[sonuc.length - 1] = kontrol.last;
    return sonuc;
  }

  static String _onbellekAnahtari(List<Durak> duraklar) => duraklar
      .map(
        (d) =>
            '${d.id}:${d.konum.latitude.toStringAsFixed(5)},${d.konum.longitude.toStringAsFixed(5)}',
      )
      .join('>');

  static double _metreMesafe(LatLng a, LatLng b) {
    const r = 6371000.0;
    final dLat = (b.latitude - a.latitude) * math.pi / 180.0;
    final dLng = (b.longitude - a.longitude) * math.pi / 180.0;
    final sinLat = math.sin(dLat / 2);
    final sinLng = math.sin(dLng / 2);
    final h = sinLat * sinLat +
        math.cos(a.latitude * math.pi / 180.0) *
            math.cos(b.latitude * math.pi / 180.0) *
            sinLng *
            sinLng;
    return 2 * r * math.asin(math.sqrt(h.clamp(0.0, 1.0)));
  }

  static _RotaOnbellekKaydi _rotaKaydiOlustur(List<Durak> duraklar) {
    if (duraklar.isEmpty) {
      return const _RotaOnbellekKaydi(
        noktalar: [],
        kumulatifMesafe: [],
        durakMesafeleri: [],
      );
    }
    if (duraklar.length == 1) {
      return _RotaOnbellekKaydi(
        noktalar: [duraklar.first.konum],
        kumulatifMesafe: const [0.0],
        durakMesafeleri: const [0.0],
      );
    }

    final anahtar = _onbellekAnahtari(duraklar);
    final mevcut = _onbellek[anahtar];
    if (mevcut != null) return mevcut;

    final tumNoktalar = <LatLng>[duraklar.first.konum];
    final kumulatif = <double>[0.0];
    final durakMesafeleri = <double>[0.0];

    for (var i = 0; i < duraklar.length - 1; i++) {
      final kontrol = _ikiDurakArasiKontrolNoktalari(
        duraklar[i],
        duraklar[i + 1],
      );
      final yumusatilmis = _catmullRomYumusat(kontrol, altAdim: 5);

      for (var j = 1; j < yumusatilmis.length; j++) {
        final onceki = tumNoktalar.last;
        final yeni = yumusatilmis[j];
        final ekMesafe = _metreMesafe(onceki, yeni);
        tumNoktalar.add(yeni);
        kumulatif.add(kumulatif.last + ekMesafe);
      }
      durakMesafeleri.add(kumulatif.last);
    }

    final kayit = _RotaOnbellekKaydi(
      noktalar: List<LatLng>.unmodifiable(tumNoktalar),
      kumulatifMesafe: List<double>.unmodifiable(kumulatif),
      durakMesafeleri: List<double>.unmodifiable(durakMesafeleri),
    );
    _onbellek[anahtar] = kayit;
    return kayit;
  }

  /// Durak listesini takip eden gerçekçi yol poligonunu döndürür.
  static List<LatLng> gercekciHatRotasi(List<Durak> duraklar) =>
      _rotaKaydiOlustur(duraklar).noktalar;

  /// Güzergahın toplam yol uzunluğunu kilometre cinsinden döndürür.
  static double rotaUzunluguKm(List<Durak> duraklar) =>
      _rotaKaydiOlustur(duraklar).toplamMesafe / 1000.0;

  static LatLng _mesafedeNoktaBul(_RotaOnbellekKaydi kayit, double hedefMetre) {
    final noktalar = kayit.noktalar;
    final mesafeler = kayit.kumulatifMesafe;
    if (noktalar.isEmpty) return const LatLng(40.4601, 39.4808);
    if (noktalar.length == 1 || hedefMetre <= 0) return noktalar.first;
    if (hedefMetre >= mesafeler.last) return noktalar.last;

    // İkili arama ile aktif poligon segmentini bul
    var alt = 0;
    var ust = mesafeler.length - 1;
    while (alt < ust - 1) {
      final orta = (alt + ust) >> 1;
      if (mesafeler[orta] <= hedefMetre) {
        alt = orta;
      } else {
        ust = orta;
      }
    }

    final segUzunluk = mesafeler[ust] - mesafeler[alt];
    final oran = segUzunluk <= 1e-6
        ? 0.0
        : ((hedefMetre - mesafeler[alt]) / segUzunluk).clamp(0.0, 1.0);
    final a = noktalar[alt];
    final b = noktalar[ust];
    return LatLng(
      a.latitude + (b.latitude - a.latitude) * oran,
      a.longitude + (b.longitude - a.longitude) * oran,
    );
  }

  static double _radyanYonHesapla(LatLng a, LatLng b) {
    final dLat = b.latitude - a.latitude;
    final dLng =
        (b.longitude - a.longitude) * math.cos(a.latitude * math.pi / 180.0);
    if (dLat.abs() < 1e-9 && dLng.abs() < 1e-9) return 0.0;
    return math.atan2(dLng, dLat);
  }

  /// Yoğun rota poligonu üzerinde hareket eden aracın:
  /// `(konum, radyanAci, sonrakiDurak, kalanDakika)` bilgilerini hesaplar.
  static (LatLng konum, double aci, Durak sonrakiDurak, int kalanDakika)
      aracKonumuVeAcisi(
    List<Durak> duraklar,
    double ilerleme, {
    List<LatLng>? rotaNoktalari,
    int duraklarArasiDakika = 3,
  }) {
    if (duraklar.isEmpty) {
      const varsayilan = Durak(
        id: 'merkez',
        kod: 'Durak 000',
        ad: 'Gümüşhane Merkez',
        konum: LatLng(40.4601, 39.4808),
      );
      return (varsayilan.konum, 0.0, varsayilan, 1);
    }
    if (duraklar.length == 1) {
      return (duraklar.first.konum, 0.0, duraklar.first, 1);
    }

    final kayit = _rotaKaydiOlustur(duraklar);
    final normalize = ilerleme.isNaN ? 0.0 : (ilerleme % 1.0 + 1.0) % 1.0;
    final toplam = kayit.toplamMesafe;
    final hedefMetre = normalize * toplam;

    final konum = _mesafedeNoktaBul(kayit, hedefMetre);
    // Köşe dönüşlerinde titremeyi önlemek için 18m geriden 22m ileriye teğet açı
    final geriNokta = _mesafedeNoktaBul(
      kayit,
      (hedefMetre - 18.0).clamp(0.0, toplam),
    );
    final ileriNokta = _mesafedeNoktaBul(
      kayit,
      (hedefMetre + 22.0).clamp(0.0, toplam),
    );
    final aci = _radyanYonHesapla(geriNokta, ileriNokta);

    // Sıradaki durağı ve o durağa kalan dakikayı hesapla
    var sonrakiIndex = duraklar.length - 1;
    for (var i = 1; i < kayit.durakMesafeleri.length; i++) {
      if (hedefMetre <= kayit.durakMesafeleri[i]) {
        sonrakiIndex = i;
        break;
      }
    }

    final oncekiDurakMetre = kayit.durakMesafeleri[sonrakiIndex - 1];
    final sonrakiDurakMetre = kayit.durakMesafeleri[sonrakiIndex];
    final aralikMetre = (sonrakiDurakMetre - oncekiDurakMetre).clamp(
      1.0,
      double.infinity,
    );
    final kalanOran =
        ((sonrakiDurakMetre - hedefMetre) / aralikMetre).clamp(0.0, 1.0);
    final kalanDakika =
        (kalanOran * duraklarArasiDakika).ceil().clamp(1, duraklarArasiDakika);

    return (konum, aci, duraklar[sonrakiIndex], kalanDakika);
  }

  /// Harita üzerinde güzergah akış yönünü gösteren ok işaretleri için
  /// eşit aralıklı koordinat ve açı listesi döndürür.
  static List<({LatLng konum, double aci})> rotaYonOklari(
    List<Durak> duraklar, {
    int adet = 6,
  }) {
    final kayit = _rotaKaydiOlustur(duraklar);
    if (kayit.noktalar.length < 2 || kayit.toplamMesafe <= 50 || adet <= 0) {
      return const [];
    }

    final oklar = <({LatLng konum, double aci})>[];
    for (var i = 1; i <= adet; i++) {
      final oran = i / (adet + 1);
      final m = oran * kayit.toplamMesafe;
      final nokta = _mesafedeNoktaBul(kayit, m);
      final once = _mesafedeNoktaBul(kayit, (m - 15).clamp(0, kayit.toplamMesafe));
      final sonra = _mesafedeNoktaBul(kayit, (m + 15).clamp(0, kayit.toplamMesafe));
      oklar.add((konum: nokta, aci: _radyanYonHesapla(once, sonra)));
    }
    return oklar;
  }
}
