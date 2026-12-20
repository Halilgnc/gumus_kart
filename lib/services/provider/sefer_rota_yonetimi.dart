part of '../ulasim_provider.dart';

// Alarmlar, favoriler, geri bildirim, durak/hat sorguları, sefer saatleri ve rota önerileri.
extension SeferRotaYonetimiExtension on UlasimProvider {
  // ---------------------------------------------------------------------------
  // Durak & Sefer Alarmları
  // ---------------------------------------------------------------------------

  void alarmEkle({
    required AlarmTipi tip,
    required String durakId,
    String? hatId,
    required int kacDkOnce,
  }) {
    _alarmlar.insert(
      0,
      SeferAlarmi(
        id: 'al_${DateTime.now().millisecondsSinceEpoch}',
        tip: tip,
        durakId: durakId,
        hatId: hatId,
        kacDkOnce: kacDkOnce,
        aktif: true,
      ),
    );
    _bildir();
  }

  void alarmDurumDegistir(String alarmId, bool aktif) {
    final idx = _alarmlar.indexWhere((a) => a.id == alarmId);
    if (idx < 0) return;
    _alarmlar[idx] = _alarmlar[idx].kopyala(aktif: aktif);
    _bildir();
  }

  void alarmSil(String alarmId) {
    _alarmlar.removeWhere((a) => a.id == alarmId);
    _bildir();
  }

  // ---------------------------------------------------------------------------
  // Geri bildirim
  // ---------------------------------------------------------------------------

  void geriBildirimEkle({
    required String kategori,
    required String hatKodu,
    required String mesaj,
  }) {
    final simdi = DateTime.now();
    _geriBildirimler.insert(
      0,
      GeriBildirimKaydi(
        kategori: kategori,
        hatKodu: hatKodu,
        mesaj: mesaj,
        tarih: simdi,
      ),
    );
    if (cevrimdisiMi) {
      _bekleyenIslemler.insert(
        0,
        BekleyenIslem(
          id: 'gb_${simdi.microsecondsSinceEpoch}',
          tur: 'geriBildirim',
          baslik: '$kategori ($hatKodu)',
          detay: mesaj,
          tarih: simdi,
        ),
      );
      _kaydet();
    }
    _bildir();
  }

  // ---------------------------------------------------------------------------
  // Favoriler
  // ---------------------------------------------------------------------------

  bool favoriHatMi(String hatId) => _favoriHatlar.contains(hatId);
  bool favoriDurakMi(String durakId) => _favoriDuraklar.contains(durakId);

  void favoriHatDegistir(String hatId) {
    if (!_favoriHatlar.remove(hatId)) _favoriHatlar.add(hatId);
    _bildir();
    _kaydet();
  }

  void favoriDurakDegistir(String durakId) {
    if (!_favoriDuraklar.remove(durakId)) _favoriDuraklar.add(durakId);
    _bildir();
    _kaydet();
  }

  List<Durak> get favoriDuraklar =>
      duraklar.where((d) => _favoriDuraklar.contains(d.id)).toList();

  // ---------------------------------------------------------------------------
  // Durak, Hat ve Dolum Noktası Sorguları
  // ---------------------------------------------------------------------------

  Durak durakBul(String id) => duraklar.firstWhere((d) => d.id == id);

  Hat hatBul(String id) => hatlar.firstWhere((h) => h.id == id);

  List<Durak> hattinDuraklari(Hat hat) =>
      hat.durakIdleri.map(durakBul).toList();

  List<Hat> duraktanGecenHatlar(String durakId) =>
      hatlar.where((h) => h.durakIdleri.contains(durakId)).toList();

  List<Durak> durakVeyaHatAra(String sorgu) {
    final q = sorgu.toLowerCase().trim();
    if (q.isEmpty) return duraklar;
    return duraklar.where((d) {
      if (d.ad.toLowerCase().contains(q) || d.kod.toLowerCase().contains(q)) {
        return true;
      }
      return duraktanGecenHatlar(d.id).any(
        (h) =>
            h.kod.toLowerCase().contains(q) || h.ad.toLowerCase().contains(q),
      );
    }).toList();
  }

  /// Hatları arama/tip/favori durumuna göre filtreler ve favori hatları en üste sabitler.
  List<Hat> filtreliVeSiraliHatlar({
    String sorgu = '',
    HatTipi? tipFiltresi,
    bool sadeceFavoriler = false,
  }) {
    final q = sorgu.toLowerCase().trim();
    final filtrelenmis = hatlar.where((h) {
      if (sadeceFavoriler && !favoriHatMi(h.id)) return false;
      if (tipFiltresi != null && h.tip != tipFiltresi) return false;
      if (q.isEmpty) return true;
      if (h.kod.toLowerCase().contains(q) || h.ad.toLowerCase().contains(q)) {
        return true;
      }
      return hattinDuraklari(h).any((d) => d.ad.toLowerCase().contains(q));
    }).toList();

    filtrelenmis.sort((a, b) {
      final fa = favoriHatMi(a.id) ? 0 : 1;
      final fb = favoriHatMi(b.id) ? 0 : 1;
      return fa.compareTo(fb);
    });
    return filtrelenmis;
  }

  // ---------------------------------------------------------------------------
  // Sefer saatleri ve kalan süre hesaplamaları
  // ---------------------------------------------------------------------------

  List<YaklasanSefer> yaklasanSeferler(
    String durakId, {
    DateTime? simdi,
    int limit = 10,
    bool yarinDahil = false,
  }) {
    final now = simdi ?? DateTime.now();
    final sonuc = <YaklasanSefer>[];

    void gunEkle(DateTime bazGun) {
      final tarifeGunu = TarifeGunuAciklama.bugunden(bazGun);
      for (final hat in duraktanGecenHatlar(durakId)) {
        final ilkDurak = durakBul(hat.durakIdleri.first);
        final sonDurak = durakBul(hat.durakIdleri.last);

        for (final donus in [false, true]) {
          final hedefId = donus ? ilkDurak.id : sonDurak.id;
          if (hedefId == durakId) continue;

          final ofset = hat.durakOfsetiDakika(durakId, donus: donus);
          for (final saat in hat.saatlerGetir(gun: tarifeGunu, donus: donus)) {
            final varis = UlasimProvider._saatToDateTime(saat, bazGun)
                .add(Duration(minutes: ofset));
            if (varis.isAfter(now)) {
              sonuc.add(
                YaklasanSefer(
                  hat: hat,
                  varisZamani: varis,
                  yon: '${donus ? ilkDurak.ad : sonDurak.ad} yönü',
                ),
              );
            }
          }
        }
      }
    }

    gunEkle(now);
    if (sonuc.isEmpty && yarinDahil) {
      gunEkle(now.add(const Duration(days: 1)));
    }

    sonuc.sort((a, b) => a.varisZamani.compareTo(b.varisZamani));
    return sonuc.take(limit).toList();
  }

  List<DateTime> durakHatGecisSaatleri(
    Hat hat,
    String durakId, {
    DateTime? simdi,
    TarifeGunu? tarifeGunu,
    bool donus = false,
  }) {
    final now = simdi ?? DateTime.now();
    final aktifGun = tarifeGunu ?? TarifeGunuAciklama.bugunden(now);
    final ofset = hat.durakOfsetiDakika(durakId, donus: donus);
    final saatListesi = hat.saatlerGetir(gun: aktifGun, donus: donus);

    final bugun = saatListesi
        .map(
          (s) =>
              UlasimProvider._saatToDateTime(s, now).add(Duration(minutes: ofset)),
        )
        .toList();
    if (tarifeGunu != null || bugun.any((t) => t.isAfter(now))) {
      return bugun;
    }
    final yarin = now.add(const Duration(days: 1));
    final yarinGun = TarifeGunuAciklama.bugunden(yarin);
    return hat
        .saatlerGetir(gun: yarinGun, donus: donus)
        .map(
          (s) => UlasimProvider._saatToDateTime(s, yarin)
              .add(Duration(minutes: ofset)),
        )
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Konum ve mesafe
  // ---------------------------------------------------------------------------

  double mesafeMetre(LatLng a, LatLng b) =>
      UlasimProvider._mesafe.as(LengthUnit.Meter, a, b);

  double duragaMesafe(Durak d) => mesafeMetre(_kullaniciKonumu, d.konum);

  double dolumNoktasinaMesafe(DolumNoktasi n) =>
      mesafeMetre(_kullaniciKonumu, n.konum);

  List<MapEntry<Durak, double>> enYakinDuraklar(
    LatLng konum, {
    int limit = 10,
  }) {
    final liste = duraklar
        .map((d) => MapEntry(d, mesafeMetre(konum, d.konum)))
        .toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return liste.take(limit).toList();
  }

  List<DolumNoktasi> siraliDolumNoktalari({DolumNoktasiTipi? tipFiltresi}) {
    final liste = dolumNoktalari
        .where((n) => tipFiltresi == null || n.tip == tipFiltresi)
        .toList()
      ..sort(
        (a, b) =>
            dolumNoktasinaMesafe(a).compareTo(dolumNoktasinaMesafe(b)),
      );
    return liste;
  }

  // ---------------------------------------------------------------------------
  // Rota önerisi (direkt + 1 aktarmalı)
  // ---------------------------------------------------------------------------

  RotaAdimi? _adim(Hat hat, String binisId, String inisId) {
    final i = hat.durakIdleri.indexOf(binisId);
    final j = hat.durakIdleri.indexOf(inisId);
    if (i < 0 || j < 0 || i == j) return null;
    return RotaAdimi(
      hat: hat,
      binis: durakBul(binisId),
      inis: durakBul(inisId),
      durakSayisi: (i - j).abs(),
    );
  }

  List<RotaOnerisi> rotaBul(String nereden, String nereye) {
    if (nereden == nereye) return [];
    final direktler = <RotaOnerisi>[];

    for (final hat in hatlar) {
      final adim = _adim(hat, nereden, nereye);
      if (adim != null) direktler.add(RotaOnerisi([adim]));
    }

    // Aynı (hat1, hat2) çifti için yalnızca en kısa süreli tek aktarma durağını tut.
    final enIyiAktarmalar = <String, RotaOnerisi>{};
    for (final hat1 in duraktanGecenHatlar(nereden)) {
      for (final hat2 in duraktanGecenHatlar(nereye)) {
        if (hat1.id == hat2.id) continue;
        final anahtar = '${hat1.id}->${hat2.id}';
        for (final aktarma in hat1.durakIdleri) {
          if (aktarma == nereden || aktarma == nereye) continue;
          if (!hat2.durakIdleri.contains(aktarma)) continue;
          final a1 = _adim(hat1, nereden, aktarma);
          final a2 = _adim(hat2, aktarma, nereye);
          if (a1 == null || a2 == null) continue;
          final aday = RotaOnerisi([a1, a2]);
          final mevcut = enIyiAktarmalar[anahtar];
          if (mevcut == null ||
              aday.toplamSureDakika < mevcut.toplamSureDakika) {
            enIyiAktarmalar[anahtar] = aday;
          }
        }
      }
    }

    final oneriler = <RotaOnerisi>[...direktler];
    if (direktler.isEmpty) {
      oneriler.addAll(enIyiAktarmalar.values);
    } else {
      final enYavasDirektSure = direktler
          .map((r) => r.toplamSureDakika)
          .reduce((a, b) => a > b ? a : b);
      for (final aktarmali in enIyiAktarmalar.values) {
        if (aktarmali.toplamSureDakika < enYavasDirektSure) {
          oneriler.add(aktarmali);
        }
      }
    }

    oneriler.sort((a, b) => a.toplamSureDakika.compareTo(b.toplamSureDakika));
    return oneriler.take(5).toList();
  }

  /// Verilen rota adımının biniş durağından bugünkü sıradaki kalkış/geçiş saatini döndürür.
  DateTime? adimIcinSonrakiKalkis(RotaAdimi adim, {DateTime? simdi}) {
    final now = simdi ?? DateTime.now();
    final binisIdx = adim.hat.durakIdleri.indexOf(adim.binis.id);
    final inisIdx = adim.hat.durakIdleri.indexOf(adim.inis.id);
    if (binisIdx < 0 || inisIdx < 0) return null;
    final donus = binisIdx > inisIdx;
    final gecisler = durakHatGecisSaatleri(
      adim.hat,
      adim.binis.id,
      simdi: now,
      tarifeGunu: TarifeGunuAciklama.bugunden(now),
      donus: donus,
    );
    for (final t in gecisler) {
      if (t.isAfter(now)) return t;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Gerçek sefer saatlerine bağlı canlı araç hesaplamaları
  // ---------------------------------------------------------------------------

  static String _dolulukTahmini(DateTime simdi, int sira) {
    final dk = simdi.hour * 60 + simdi.minute;
    final yogunSaat =
        (dk >= 7 * 60 + 30 && dk <= 9 * 60) ||
            (dk >= 16 * 60 + 30 && dk <= 18 * 60 + 30);
    if (yogunSaat) {
      return sira.isEven ? 'Yoğun' : 'Orta Yoğun';
    }
    return sira.isEven ? 'Müsait' : 'Orta Yoğun';
  }

  static String _plakaUret(Hat hat, bool donusMu, int sira) {
    final otobusPlakalar = ['29 BLD 014', '29 BLD 029', '29 BLD 042', '29 BLD 057'];
    final dolmusPlakalar = ['29 M 0029', '29 M 0061', '29 M 0084', '29 M 0103'];
    final liste = hat.tip == HatTipi.otobus ? otobusPlakalar : dolmusPlakalar;
    final idx = (sira + (donusMu ? 1 : 0)) % liste.length;
    return liste[idx];
  }

  /// Bugünün tarifesine göre [simdi] anında yolda olan aktif sefer araçlarını döndürür.
  List<CanliSeferAraci> aktifSeferAraclari(Hat hat, DateTime simdi) {
    final tarifeGunu = TarifeGunuAciklama.bugunden(simdi);
    final toplamSaniye = math.max(600, hat.toplamSureDakika * 60);
    final araclar = <CanliSeferAraci>[];

    for (final donus in [false, true]) {
      final saatler = hat.saatlerGetir(gun: tarifeGunu, donus: donus);
      for (var i = 0; i < saatler.length; i++) {
        final saatStr = saatler[i];
        final kalkis = UlasimProvider._saatToDateTime(saatStr, simdi);
        final gecenSaniye = simdi.difference(kalkis).inSeconds;
        if (gecenSaniye >= 0 && gecenSaniye < toplamSaniye) {
          final ilerleme = (gecenSaniye / toplamSaniye).clamp(0.0, 0.999);
          araclar.add(
            CanliSeferAraci(
              id: '${hat.id}_${donus ? 'd' : 'g'}_$saatStr',
              hat: hat,
              donusMu: donus,
              kalkisSaati: saatStr,
              ilerleme: ilerleme,
              plaka: _plakaUret(hat, donus, i),
              hizKms: 32 + ((i * 3 + (donus ? 2 : 0)) % 9),
              doluluk: _dolulukTahmini(simdi, i + (donus ? 1 : 0)),
            ),
          );
        }
      }
    }

    araclar.sort((a, b) {
      if (a.donusMu != b.donusMu) return a.donusMu ? 1 : -1;
      return b.ilerleme.compareTo(a.ilerleme);
    });
    return araclar;
  }

  /// Bugün kalan en yakın kalkış saatini veya yarınki ilk seferi metin olarak döndürür.
  String sonrakiKalkisBilgisi(Hat hat, DateTime simdi) {
    final tarifeGunu = TarifeGunuAciklama.bugunden(simdi);
    DateTime? enYakin;
    String? enYakinSaat;
    bool? enYakinDonus;

    for (final donus in [false, true]) {
      for (final saatStr in hat.saatlerGetir(gun: tarifeGunu, donus: donus)) {
        final kalkis = UlasimProvider._saatToDateTime(saatStr, simdi);
        if (kalkis.isAfter(simdi) &&
            (enYakin == null || kalkis.isBefore(enYakin))) {
          enYakin = kalkis;
          enYakinSaat = saatStr;
          enYakinDonus = donus;
        }
      }
    }

    if (enYakin != null && enYakinSaat != null && enYakinDonus != null) {
      final kalanDk = (enYakin.difference(simdi).inSeconds / 60).ceil();
      final yon = enYakinDonus ? 'Dönüş' : 'Gidiş';
      return 'Sonraki sefer $enYakinSaat ($yon) · ~$kalanDk dk sonra';
    }
    return 'İlk sefer yarın ${hat.ilkSaat}';
  }
}
