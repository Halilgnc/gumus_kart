part of '../ulasim_provider.dart';

// Belediye yönetici paneli: giriş, duyuru/buzlanma, tarife güncelleme ve vize onayları (B1).
extension YoneticiYonetimiExtension on UlasimProvider {
  /// Belediye yönetici oturumu açar (`admin@gumushane.bel.tr` / `admin29`).
  Future<String?> yoneticiGirisYap({
    required String eposta,
    required String sifre,
  }) async {
    final temizEposta = eposta.trim().toLowerCase();
    if (temizEposta != UlasimProvider.adminEposta ||
        guvenliOzet(sifre) != guvenliOzet(UlasimProvider.adminSifre)) {
      return 'Yönetici e-posta veya şifresi hatalı.';
    }
    _oturumDurumu = OturumDurumu.yonetici;
    _aktifHesapUid = null;
    _kullaniciAdi = 'Belediye Yöneticisi';
    _kullaniciEposta = UlasimProvider.adminEposta;
    _sadeModAktif = false;
    await _kaydet();
    _bildir();
    return null;
  }

  /// Yolcu ekranlarına anında düşen yeni duyuru veya acil buzlanma uyarısı yayınlar.
  void duyuruYayinla({
    required String baslik,
    required String icerik,
    bool onemli = false,
  }) {
    final tBaslik = baslik.trim();
    final tIcerik = icerik.trim();
    if (tBaslik.isEmpty || tIcerik.isEmpty) return;
    final simdi = DateTime.now();
    final tarih =
        '${simdi.day.toString().padLeft(2, '0')}.${simdi.month.toString().padLeft(2, '0')}.${simdi.year} · '
        '${simdi.hour.toString().padLeft(2, '0')}:${simdi.minute.toString().padLeft(2, '0')}';
    _duyurular.insert(
      0,
      Duyuru(
        baslik: tBaslik,
        icerik: tIcerik,
        tarihEtiketi: tarih,
        onemli: onemli,
      ),
    );
    _bildir();
    _kaydet();
  }

  /// Verilen indeksteki duyuruyu kaldırır.
  void duyuruSil(int index) {
    if (index < 0 || index >= _duyurular.length) return;
    _duyurular.removeAt(index);
    _bildir();
    _kaydet();
  }

  /// Şehir içi Tam, Öğrenci, Kısa Mesafe ve 60 dk Aktarma tarifelerini günceller.
  void tarifeGuncelle({
    required double tam,
    required double ogrenci,
    required double kisaMesafe,
    required double tamAktarma,
    required double ogrenciAktarma,
  }) {
    if (tam <= 0 ||
        ogrenci <= 0 ||
        kisaMesafe <= 0 ||
        tamAktarma < 0 ||
        ogrenciAktarma < 0) {
      return;
    }
    _tamUcret = tam;
    _ogrenciUcret = ogrenci;
    _kisaMesafeUcret = kisaMesafe;
    _tamAktarmaUcret = tamAktarma;
    _ogrenciAktarmaUcret = ogrenciAktarma;
    // Sistem kart tiplerini (tam / ogrenci) yeni ücretlerle senkronize et.
    for (var i = 0; i < _kartTipleri.length; i++) {
      final tip = _kartTipleri[i];
      if (tip.id == 'tam') {
        _kartTipleri[i] = tip.kopyala(
          binisUcreti: tam,
          aktarmaUcreti: tamAktarma,
        );
      } else if (tip.id == 'ogrenci') {
        _kartTipleri[i] = tip.kopyala(
          binisUcreti: ogrenci,
          aktarmaUcreti: ogrenciAktarma,
        );
      }
    }
    _bildir();
    _kaydet();
  }

  /// Öğrenci veya 65+ vize başvurusunu onaylar ya da reddeder.
  void vizeBasvurusuKarar(String id, {required bool onayla}) {
    final idx = _vizeBasvurulari.indexWhere((b) => b.id == id);
    if (idx < 0) return;
    final basvuru = _vizeBasvurulari[idx];
    _vizeBasvurulari[idx] = basvuru.kopyala(
      durum: onayla ? BasvuruDurumu.onaylandi : BasvuruDurumu.reddedildi,
    );
    // Demo hesaba ait başvuru onaylandıysa vize bitiş tarihini gerçek zamanlı 1 yıl uzat.
    if (onayla && basvuru.kullaniciUid == YerelHesapServisi.demoUid) {
      _vizeBitisTarihi = DateTime(
        _vizeBitisTarihi.year + 1,
        _vizeBitisTarihi.month,
        _vizeBitisTarihi.day,
      );
    }
    _bildir();
    _kaydet();
  }

  // ---------------------------------------------------------------------------
  // Durak Yönetimi (CRUD)
  // ---------------------------------------------------------------------------

  bool _gecerliSaatMi(String saat) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(saat.trim());
    if (m == null) return false;
    final h = int.parse(m.group(1)!);
    final dk = int.parse(m.group(2)!);
    return h >= 0 && h < 24 && dk >= 0 && dk < 60;
  }

  String _saatNormalize(String saat) {
    final p = saat.trim().split(':');
    return '${int.parse(p[0]).toString().padLeft(2, '0')}:'
        '${int.parse(p[1]).toString().padLeft(2, '0')}';
  }

  void _saatSirala(List<String> saatler) {
    int dk(String s) {
      final p = s.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]);
    }

    saatler.sort((a, b) => dk(a).compareTo(dk(b)));
  }

  /// Yeni şehir içi durak ekler.
  Durak? durakEkle({
    required String kod,
    required String ad,
    required double lat,
    required double lng,
  }) {
    final tAd = ad.trim();
    if (tAd.isEmpty) return null;
    final sira = (_duraklar.length + 1).toString().padLeft(3, '0');
    final yeni = Durak(
      id: 'drk_${DateTime.now().microsecondsSinceEpoch}',
      kod: kod.trim().isEmpty ? 'Durak $sira' : kod.trim(),
      ad: tAd,
      konum: LatLng(lat, lng),
    );
    _duraklar.add(yeni);
    _bildir();
    _kaydet();
    return yeni;
  }

  /// Mevcut durağı günceller.
  bool durakGuncelle({
    required String id,
    required String kod,
    required String ad,
    required double lat,
    required double lng,
  }) {
    final idx = _duraklar.indexWhere((d) => d.id == id);
    if (idx < 0 || ad.trim().isEmpty) return false;
    _duraklar[idx] = _duraklar[idx].kopyala(
      kod: kod.trim().isEmpty ? _duraklar[idx].kod : kod.trim(),
      ad: ad.trim(),
      konum: LatLng(lat, lng),
    );
    _bildir();
    _kaydet();
    return true;
  }

  /// Durağı siler; herhangi bir hatta kullanılıyorsa hata mesajı döndürür.
  String? durakSil(String id) {
    final idx = _duraklar.indexWhere((d) => d.id == id);
    if (idx < 0) return 'Durak bulunamadı.';
    final kullananHatlar =
        _hatlar.where((h) => h.durakIdleri.contains(id)).toList();
    if (kullananHatlar.isNotEmpty) {
      final kodlar = kullananHatlar.map((h) => h.kod).join(', ');
      return 'Bu durak $kodlar hattında kullanılıyor. Önce hattan çıkarın.';
    }
    _duraklar.removeAt(idx);
    _favoriDuraklar.remove(id);
    _alarmlar.removeWhere((a) => a.durakId == id);
    _bildir();
    _kaydet();
    return null;
  }

  // ---------------------------------------------------------------------------
  // Hat & Sefer Saatleri Yönetimi (CRUD)
  // ---------------------------------------------------------------------------

  /// Yeni şehir içi hat ekler.
  Hat? hatEkle({
    required String kod,
    required String ad,
    required HatTipi tip,
    required Color renk,
    required List<String> durakIdleri,
    required int duraklarArasiDakika,
    required int seferAraligiDakika,
    required double tamUcret,
    required double ogrenciUcret,
    List<String>? ilkSaatler,
  }) {
    final tKod = kod.trim().toUpperCase();
    final tAd = ad.trim();
    if (tKod.isEmpty || tAd.isEmpty || durakIdleri.length < 2) return null;
    if (duraklarArasiDakika <= 0 || seferAraligiDakika <= 0) return null;
    final temizSaatler = (ilkSaatler ?? seferUret('07:30', '21:30', seferAraligiDakika))
        .where(_gecerliSaatMi)
        .map(_saatNormalize)
        .toSet()
        .toList();
    if (temizSaatler.isEmpty) {
      temizSaatler.addAll(['08:00', '12:00', '17:00']);
    }
    _saatSirala(temizSaatler);

    final yeni = Hat(
      id: 'hat_${DateTime.now().microsecondsSinceEpoch}',
      kod: tKod,
      ad: tAd,
      tip: tip,
      renk: renk,
      durakIdleri: List.of(durakIdleri),
      duraklarArasiDakika: duraklarArasiDakika,
      seferSaatleri: temizSaatler,
      seferAraligiDakika: seferAraligiDakika,
      tamUcret: tamUcret,
      ogrenciUcret: ogrenciUcret,
    );
    _hatlar.add(yeni);
    _bildir();
    _kaydet();
    return yeni;
  }

  /// Mevcut hattın temel bilgilerini ve güzergah durak sırasını günceller.
  bool hatGuncelle({
    required String id,
    required String kod,
    required String ad,
    required HatTipi tip,
    required Color renk,
    required List<String> durakIdleri,
    required int duraklarArasiDakika,
    required int seferAraligiDakika,
    required double tamUcret,
    required double ogrenciUcret,
  }) {
    final idx = _hatlar.indexWhere((h) => h.id == id);
    if (idx < 0 || kod.trim().isEmpty || ad.trim().isEmpty) return false;
    if (durakIdleri.length < 2 || duraklarArasiDakika <= 0 || seferAraligiDakika <= 0) {
      return false;
    }
    _hatlar[idx] = _hatlar[idx].kopyala(
      kod: kod.trim().toUpperCase(),
      ad: ad.trim(),
      tip: tip,
      renk: renk,
      durakIdleri: List.of(durakIdleri),
      duraklarArasiDakika: duraklarArasiDakika,
      seferAraligiDakika: seferAraligiDakika,
      tamUcret: tamUcret,
      ogrenciUcret: ogrenciUcret,
    );
    _bildir();
    _kaydet();
    return true;
  }

  /// Hattı siler (sistemde en az 1 hat kalmalıdır).
  String? hatSil(String id) {
    if (_hatlar.length <= 1) {
      return 'Sistemde en az bir aktif hat bulunmalıdır.';
    }
    final idx = _hatlar.indexWhere((h) => h.id == id);
    if (idx < 0) return 'Hat bulunamadı.';
    _hatlar.removeAt(idx);
    _favoriHatlar.remove(id);
    _alarmlar.removeWhere((a) => a.hatId == id);
    _bildir();
    _kaydet();
    return null;
  }

  Hat _hatSaatListesiGuncelle(
    Hat hat,
    TarifeGunu gun,
    bool donus,
    List<String> yeniSaatler,
  ) {
    if (!donus) {
      return switch (gun) {
        TarifeGunu.haftaIci => hat.kopyala(seferSaatleri: yeniSaatler),
        TarifeGunu.cumartesi => hat.kopyala(cumartesiSaatleri: yeniSaatler),
        TarifeGunu.pazar => hat.kopyala(pazarSaatleri: yeniSaatler),
      };
    }
    return switch (gun) {
      TarifeGunu.haftaIci => hat.kopyala(donusSeferSaatleri: yeniSaatler),
      TarifeGunu.cumartesi => hat.kopyala(donusCumartesiSaatleri: yeniSaatler),
      TarifeGunu.pazar => hat.kopyala(donusPazarSaatleri: yeniSaatler),
    };
  }

  /// Seçili tarife günü ve yöne tek bir sefer saati (HH:mm) ekler.
  bool hatSeferSaatiEkle({
    required String hatId,
    required TarifeGunu gun,
    required bool donus,
    required String saat,
  }) {
    if (!_gecerliSaatMi(saat)) return false;
    final idx = _hatlar.indexWhere((h) => h.id == hatId);
    if (idx < 0) return false;
    final normalSaat = _saatNormalize(saat);
    final hat = _hatlar[idx];
    final liste = List<String>.of(hat.saatlerGetir(gun: gun, donus: donus));
    if (liste.contains(normalSaat)) return false;
    liste.add(normalSaat);
    _saatSirala(liste);
    _hatlar[idx] = _hatSaatListesiGuncelle(hat, gun, donus, liste);
    _bildir();
    _kaydet();
    return true;
  }

  /// Seçili tarife günü ve yönden bir sefer saatini siler.
  String? hatSeferSaatiSil({
    required String hatId,
    required TarifeGunu gun,
    required bool donus,
    required String saat,
  }) {
    final idx = _hatlar.indexWhere((h) => h.id == hatId);
    if (idx < 0) return 'Hat bulunamadı.';
    final hat = _hatlar[idx];
    final liste = List<String>.of(hat.saatlerGetir(gun: gun, donus: donus));
    if (gun == TarifeGunu.haftaIci && !donus && liste.length <= 1) {
      return 'Hafta içi gidiş tarifesinde en az 1 sefer saati kalmalıdır.';
    }
    liste.remove(saat);
    _hatlar[idx] = _hatSaatListesiGuncelle(hat, gun, donus, liste);
    _bildir();
    _kaydet();
    return null;
  }

  /// Başlangıç, bitiş saati ve dakika aralığıyla toplu sefer saati üretir.
  String? hatSeferSaatleriTopluUret({
    required String hatId,
    required TarifeGunu gun,
    required bool donus,
    required String baslangic,
    required String bitis,
    required int aralikDakika,
  }) {
    if (!_gecerliSaatMi(baslangic) || !_gecerliSaatMi(bitis)) {
      return 'Saat formatı SS:DD olmalıdır (örn. 07:00).';
    }
    if (aralikDakika < 5 || aralikDakika > 240) {
      return 'Sefer aralığı 5 ile 240 dakika arasında olmalıdır.';
    }
    final idx = _hatlar.indexWhere((h) => h.id == hatId);
    if (idx < 0) return 'Hat bulunamadı.';
    final b1 = _saatNormalize(baslangic);
    final b2 = _saatNormalize(bitis);
    int dk(String s) {
      final p = s.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]);
    }

    if (dk(b2) < dk(b1)) {
      return 'Bitiş saati başlangıç saatinden önce olamaz.';
    }
    final uretilen = seferUret(b1, b2, aralikDakika);
    if (uretilen.isEmpty) {
      return 'Bu aralıkta sefer saati üretilemedi.';
    }
    _hatlar[idx] = _hatSaatListesiGuncelle(_hatlar[idx], gun, donus, uretilen);
    _bildir();
    _kaydet();
    return null;
  }

  // ---------------------------------------------------------------------------
  // Şehirler Arası Sefer Yönetimi (CRUD)
  // ---------------------------------------------------------------------------

  /// Yeni şehirler arası minibüs hattı ekler.
  SehirlerArasiHat? sehirlerArasiHatEkle({
    required String nereden,
    required String nereye,
    required String guzergahBaslik,
    required String kalkisNoktasi,
    required String peron,
    required String isletmeci,
    required List<String> araDuraklar,
    required int sureDakika,
    required double tamUcret,
    required double ogrenciUcret,
    required int koltukSayisi,
    required List<String> seferSaatleri,
  }) {
    if (nereden.trim().isEmpty ||
        nereye.trim().isEmpty ||
        sureDakika <= 0 ||
        tamUcret <= 0 ||
        ogrenciUcret < 0 ||
        koltukSayisi < 4) {
      return null;
    }
    final temizSaatler =
        seferSaatleri.where(_gecerliSaatMi).map(_saatNormalize).toSet().toList();
    if (temizSaatler.isEmpty) {
      temizSaatler.addAll(['08:00', '13:00', '18:00']);
    }
    _saatSirala(temizSaatler);

    final yeni = SehirlerArasiHat(
      id: 'sa_${DateTime.now().microsecondsSinceEpoch}',
      nereden: nereden.trim(),
      nereye: nereye.trim(),
      guzergahBaslik: guzergahBaslik.trim().isEmpty
          ? '${nereden.trim()} – ${nereye.trim()} Güzergahı'
          : guzergahBaslik.trim(),
      kalkisNoktasi: kalkisNoktasi.trim().isEmpty
          ? '${nereden.trim()} Otogar'
          : kalkisNoktasi.trim(),
      peron: peron.trim().isEmpty ? 'Peron 1' : peron.trim(),
      isletmeci: isletmeci.trim().isEmpty
          ? 'Gümüşhane Kooperatif'
          : isletmeci.trim(),
      araDuraklar: araDuraklar
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      sureDakika: sureDakika,
      tamUcret: tamUcret,
      ogrenciUcret: ogrenciUcret,
      seferSaatleri: temizSaatler,
      koltukSayisi: koltukSayisi,
    );
    _sehirlerArasiHatlar.add(yeni);
    _bildir();
    _kaydet();
    return yeni;
  }

  /// Mevcut şehirler arası hattı günceller.
  bool sehirlerArasiHatGuncelle({
    required String id,
    required String nereden,
    required String nereye,
    required String guzergahBaslik,
    required String kalkisNoktasi,
    required String peron,
    required String isletmeci,
    required List<String> araDuraklar,
    required int sureDakika,
    required double tamUcret,
    required double ogrenciUcret,
    required int koltukSayisi,
  }) {
    final idx = _sehirlerArasiHatlar.indexWhere((h) => h.id == id);
    if (idx < 0 ||
        nereden.trim().isEmpty ||
        nereye.trim().isEmpty ||
        sureDakika <= 0 ||
        tamUcret <= 0 ||
        ogrenciUcret < 0 ||
        koltukSayisi < 4) {
      return false;
    }
    _sehirlerArasiHatlar[idx] = _sehirlerArasiHatlar[idx].kopyala(
      nereden: nereden.trim(),
      nereye: nereye.trim(),
      guzergahBaslik: guzergahBaslik.trim(),
      kalkisNoktasi: kalkisNoktasi.trim(),
      peron: peron.trim(),
      isletmeci: isletmeci.trim(),
      araDuraklar: araDuraklar
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      sureDakika: sureDakika,
      tamUcret: tamUcret,
      ogrenciUcret: ogrenciUcret,
      koltukSayisi: koltukSayisi,
    );
    _bildir();
    _kaydet();
    return true;
  }

  /// Şehirler arası hatta yeni kalkış saati ekler.
  bool sehirlerArasiSeferSaatiEkle(String hatId, String saat) {
    if (!_gecerliSaatMi(saat)) return false;
    final idx = _sehirlerArasiHatlar.indexWhere((h) => h.id == hatId);
    if (idx < 0) return false;
    final norm = _saatNormalize(saat);
    final liste = List<String>.of(_sehirlerArasiHatlar[idx].seferSaatleri);
    if (liste.contains(norm)) return false;
    liste.add(norm);
    _saatSirala(liste);
    _sehirlerArasiHatlar[idx] =
        _sehirlerArasiHatlar[idx].kopyala(seferSaatleri: liste);
    _bildir();
    _kaydet();
    return true;
  }

  /// Şehirler arası hattan bir kalkış saatini siler (en az 1 saat kalmalı).
  String? sehirlerArasiSeferSaatiSil(String hatId, String saat) {
    final idx = _sehirlerArasiHatlar.indexWhere((h) => h.id == hatId);
    if (idx < 0) return 'Hat bulunamadı.';
    final liste = List<String>.of(_sehirlerArasiHatlar[idx].seferSaatleri);
    if (liste.length <= 1) {
      return 'Şehirler arası hatta en az 1 kalkış saati kalmalıdır.';
    }
    liste.remove(saat);
    _sehirlerArasiHatlar[idx] =
        _sehirlerArasiHatlar[idx].kopyala(seferSaatleri: liste);
    _bildir();
    _kaydet();
    return null;
  }

  /// Şehirler arası hattı siler (sistemde en az 1 hat kalmalı).
  String? sehirlerArasiHatSil(String id) {
    if (_sehirlerArasiHatlar.length <= 1) {
      return 'Sistemde en az bir şehirler arası hat bulunmalıdır.';
    }
    final idx = _sehirlerArasiHatlar.indexWhere((h) => h.id == id);
    if (idx < 0) return 'Hat bulunamadı.';
    _sehirlerArasiHatlar.removeAt(idx);
    _bildir();
    _kaydet();
    return null;
  }

  // ---------------------------------------------------------------------------
  // Kart Tipi Yönetimi (CRUD + Tarife Senkronu)
  // ---------------------------------------------------------------------------

  /// Yeni kart tipi tanımı ekler.
  KartTipiTanimi? kartTipiEkle({
    required String ad,
    required String aciklama,
    required double binisUcreti,
    required double aktarmaUcreti,
    required bool ucretsizMi,
    required bool vizeGerekliMi,
    required bool sadeModOnerilir,
    required Color renk,
  }) {
    final tAd = ad.trim();
    if (tAd.isEmpty) return null;
    final yeni = KartTipiTanimi(
      id: 'kt_${DateTime.now().microsecondsSinceEpoch}',
      ad: tAd,
      aciklama: aciklama.trim(),
      binisUcreti: ucretsizMi ? 0.0 : binisUcreti,
      aktarmaUcreti: ucretsizMi ? 0.0 : aktarmaUcreti,
      ucretsizMi: ucretsizMi,
      vizeGerekliMi: vizeGerekliMi,
      sadeModOnerilir: sadeModOnerilir,
      aktif: true,
      sistemTipiMi: false,
      renk: renk,
    );
    _kartTipleri.add(yeni);
    _bildir();
    _kaydet();
    return yeni;
  }

  /// Kart tipini günceller; `tam` ve `ogrenci` sistem tipleri şehir içi tarifeyi senkronize eder.
  bool kartTipiGuncelle({
    required String id,
    required String ad,
    required String aciklama,
    required double binisUcreti,
    required double aktarmaUcreti,
    required bool ucretsizMi,
    required bool vizeGerekliMi,
    required bool sadeModOnerilir,
    required bool aktif,
    required Color renk,
  }) {
    final idx = _kartTipleri.indexWhere((t) => t.id == id);
    if (idx < 0 || ad.trim().isEmpty) return false;
    final sonBinis = ucretsizMi ? 0.0 : binisUcreti;
    final sonAktarma = ucretsizMi ? 0.0 : aktarmaUcreti;
    _kartTipleri[idx] = _kartTipleri[idx].kopyala(
      ad: ad.trim(),
      aciklama: aciklama.trim(),
      binisUcreti: sonBinis,
      aktarmaUcreti: sonAktarma,
      ucretsizMi: ucretsizMi,
      vizeGerekliMi: vizeGerekliMi,
      sadeModOnerilir: sadeModOnerilir,
      aktif: aktif,
      renk: renk,
    );
    if (id == 'tam' && sonBinis > 0) {
      _tamUcret = sonBinis;
      _tamAktarmaUcret = sonAktarma;
    } else if (id == 'ogrenci' && sonBinis > 0) {
      _ogrenciUcret = sonBinis;
      _ogrenciAktarmaUcret = sonAktarma;
    }
    _bildir();
    _kaydet();
    return true;
  }

  /// Özel kart tipini siler (sistem tipleri silinemez).
  String? kartTipiSil(String id) {
    final idx = _kartTipleri.indexWhere((t) => t.id == id);
    if (idx < 0) return 'Kart tipi bulunamadı.';
    if (_kartTipleri[idx].sistemTipiMi) {
      return 'Varsayılan sistem kart tipleri silinemez.';
    }
    _kartTipleri.removeAt(idx);
    _bildir();
    _kaydet();
    return null;
  }

  // ---------------------------------------------------------------------------
  // Kullanıcı & Kart Yönetimi + Bloke / Kayıp Kart İşlemleri
  // ---------------------------------------------------------------------------

  Future<void> _kullaniciKartlariniKaydet(
    String uid,
    List<GumusKartModel> guncelListe,
  ) async {
    _tumHesapKartlari[uid] = List.of(guncelListe);
    if (_oturumDurumu == OturumDurumu.kayitli && _aktifHesapUid == uid) {
      _kartlar
        ..clear()
        ..addAll(guncelListe);
      if (_kartlar.isNotEmpty) {
        _aktifKartIndex = _aktifKartIndex.clamp(0, _kartlar.length - 1);
      } else {
        _aktifKartIndex = 0;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _uidAnahtar(uid, 'gumusKartlar'),
      guncelListe.map((k) => jsonEncode(k.toJson())).toList(),
    );
  }

  List<GumusKartModel> _duzenlenebilirKartlar(String uid) {
    if (_oturumDurumu == OturumDurumu.kayitli && _aktifHesapUid == uid) {
      return List<GumusKartModel>.of(_kartlar);
    }
    return List<GumusKartModel>.of(_tumHesapKartlari[uid] ?? const []);
  }

  /// Kullanıcının hesabını askıya alır veya yeniden aktifleştirir.
  void yoneticiKullaniciAskidaDegistir(String uid, bool askidaMi) {
    final idx = _hesaplar.indexWhere((h) => h.uid == uid);
    if (idx < 0) return;
    _hesaplar[idx] = _hesaplar[idx].kopyala(askidaMi: askidaMi);
    YerelHesapServisi.hesaplariKaydet(_hesaplar);
    _bildir();
  }

  /// Kullanıcının yolcu tipini günceller (65+ seçilirse sade modu önerilen şekilde ayarlar).
  void yoneticiKullaniciTipiDegistir(String uid, YolcuTipi yeniTip) {
    final idx = _hesaplar.indexWhere((h) => h.uid == uid);
    if (idx < 0) return;
    _hesaplar[idx] = _hesaplar[idx].kopyala(
      yolcuTipi: yeniTip,
      sadeModAktif: yeniTip == YolcuTipi.altmisBesUstu,
    );
    if (_oturumDurumu == OturumDurumu.kayitli && _aktifHesapUid == uid) {
      _yolcuTipi = yeniTip;
      _sadeModAktif = yeniTip == YolcuTipi.altmisBesUstu;
    }
    YerelHesapServisi.hesaplariKaydet(_hesaplar);
    _bildir();
  }

  /// Yönetici tarafından belirtilen kullanıcıya yeni Gümüş Kart tanımlar.
  Future<GumusKartModel?> yoneticiKullaniciyaKartEkle({
    required String uid,
    required String etiket,
    required String sonDortHane,
    required bool ogrenciMi,
    bool ucretsizMi = false,
    double baslangicBakiye = 0.0,
  }) async {
    if (!_hesaplar.any((h) => h.uid == uid)) return null;
    final temizDort = sonDortHane.replaceAll(RegExp(r'[^0-9]'), '');
    final son = temizDort.length >= 4
        ? temizDort.substring(temizDort.length - 4)
        : temizDort.padLeft(4, '2');
    final yeni = GumusKartModel(
      id: 'k_${DateTime.now().microsecondsSinceEpoch}',
      etiket: etiket.trim().isEmpty ? 'Gümüş Kart' : etiket.trim(),
      kartNo: '2900 •••• $son',
      ogrenciMi: ucretsizMi ? false : ogrenciMi,
      ucretsizMi: ucretsizMi,
      bakiye: baslangicBakiye < 0 ? 0.0 : baslangicBakiye,
    );
    final liste = _duzenlenebilirKartlar(uid)..add(yeni);
    await _kullaniciKartlariniKaydet(uid, liste);
    _bildir();
    return yeni;
  }

  /// Yönetici tarafından karta bakiye ekler veya düşer (+/- TL).
  Future<bool> yoneticiKartBakiyeDuzelt({
    required String uid,
    required String kartId,
    required double fark,
    String? aciklama,
  }) async {
    final liste = _duzenlenebilirKartlar(uid);
    final idx = liste.indexWhere((k) => k.id == kartId);
    if (idx < 0 || fark == 0) return false;
    final yeniBakiye = (liste[idx].bakiye + fark).clamp(0.0, 99999.0);
    final gercekFark = yeniBakiye - liste[idx].bakiye;
    liste[idx] = liste[idx].kopyala(bakiye: yeniBakiye);
    await _kullaniciKartlariniKaydet(uid, liste);
    if (uid == _aktifHesapUid || uid == YerelHesapServisi.demoUid) {
      _islemler.insert(
        0,
        CuzdanIslem(
          kartId: kartId,
          baslik: gercekFark >= 0
              ? 'Yönetici Bakiye Ekleme'
              : 'Yönetici Bakiye Düzeltme',
          altBaslik: (aciklama != null && aciklama.trim().isNotEmpty)
              ? aciklama.trim()
              : '${liste[idx].etiket} · Belediye Paneli',
          tutar: gercekFark,
          tur: gercekFark >= 0 ? IslemTuru.yukleme : IslemTuru.transfer,
          tarih: DateTime.now(),
        ),
      );
    }
    _bildir();
    return true;
  }

  /// Yönetici tarafından kartın tarife türünü (Öğrenci / Tam / 65+ Ücretsiz) değiştirir.
  Future<bool> yoneticiKartTarifeDegistir({
    required String uid,
    required String kartId,
    required bool ogrenciMi,
    required bool ucretsizMi,
  }) async {
    final liste = _duzenlenebilirKartlar(uid);
    final idx = liste.indexWhere((k) => k.id == kartId);
    if (idx < 0) return false;
    liste[idx] = liste[idx].kopyala(
      ogrenciMi: ucretsizMi ? false : ogrenciMi,
      ucretsizMi: ucretsizMi,
    );
    await _kullaniciKartlariniKaydet(uid, liste);
    _bildir();
    return true;
  }

  /// Yönetici tarafından kartı bloke eder veya blokesini kaldırır.
  Future<bool> yoneticiKartBlokeDegistir({
    required String uid,
    required String kartId,
    required bool blokeMi,
    String? neden,
  }) async {
    final liste = _duzenlenebilirKartlar(uid);
    final idx = liste.indexWhere((k) => k.id == kartId);
    if (idx < 0) return false;
    liste[idx] = liste[idx].kopyala(
      blokeMi: blokeMi,
      blokeNedeni: blokeMi
          ? (neden != null && neden.trim().isNotEmpty
              ? neden.trim()
              : 'Yönetici tarafından bloke edildi')
          : null,
      blokeNedeniTemizle: !blokeMi,
    );
    await _kullaniciKartlariniKaydet(uid, liste);
    _bildir();
    return true;
  }

  /// Yönetici tarafından manuel kayıp / çalıntı / hasarlı kart talebi oluşturur.
  KayipKartTalebi? kayipKartTalebiOlustur({
    required String uid,
    required String kartId,
    required String neden,
  }) {
    final hesap = _hesaplar.cast<YerelHesap?>().firstWhere(
          (h) => h?.uid == uid,
          orElse: () => null,
        );
    if (hesap == null) return null;
    final kart = _duzenlenebilirKartlar(uid).cast<GumusKartModel?>().firstWhere(
          (k) => k?.id == kartId,
          orElse: () => null,
        );
    if (kart == null) return null;

    final yeni = KayipKartTalebi(
      id: 'kk_${DateTime.now().microsecondsSinceEpoch}',
      kullaniciUid: hesap.uid,
      kullaniciAdi: hesap.ad,
      kartId: kart.id,
      kartNo: kart.kartNo,
      kartEtiket: kart.etiket,
      neden: neden.trim().isEmpty ? 'Kayıp / çalıntı bildirimi' : neden.trim(),
      talepAnindakiBakiye: kart.bakiye,
      durum: KayipKartDurumu.bekliyor,
      tarih: DateTime.now(),
    );
    _kayipKartTalepleri.insert(0, yeni);
    _bildir();
    _kaydet();
    return yeni;
  }

  /// Kayıp kart talebindeki kartı bloke eder ve talebi `blokeEdildi` olarak kapatır.
  Future<bool> kayipKartBlokeEt(String talepId) async {
    final idx = _kayipKartTalepleri.indexWhere((t) => t.id == talepId);
    if (idx < 0) return false;
    final talep = _kayipKartTalepleri[idx];
    final sonuc = await yoneticiKartBlokeDegistir(
      uid: talep.kullaniciUid,
      kartId: talep.kartId,
      blokeMi: true,
      neden: talep.neden,
    );
    if (!sonuc) return false;
    _kayipKartTalepleri[idx] =
        talep.kopyala(durum: KayipKartDurumu.blokeEdildi);
    _bildir();
    await _kaydet();
    return true;
  }

  /// Kayıp kartı bloke edip bakiyesini sıfırlar, kullanıcıya yeni bir aktif kart açıp kalan bakiyeyi aktarır.
  Future<GumusKartModel?> kayipKartBakiyeAktarVeYeniKartCikar({
    required String talepId,
    required String yeniSonDortHane,
  }) async {
    final idx = _kayipKartTalepleri.indexWhere((t) => t.id == talepId);
    if (idx < 0) return null;
    final talep = _kayipKartTalepleri[idx];
    final liste = _duzenlenebilirKartlar(talep.kullaniciUid);
    final kartIdx = liste.indexWhere((k) => k.id == talep.kartId);
    if (kartIdx < 0) return null;

    final eskiKart = liste[kartIdx];
    final aktarilanBakiye = eskiKart.bakiye;
    liste[kartIdx] = eskiKart.kopyala(
      bakiye: 0.0,
      blokeMi: true,
      blokeNedeni: '${talep.neden} · Bakiye yeni karta aktarıldı',
    );

    final temizDort = yeniSonDortHane.replaceAll(RegExp(r'[^0-9]'), '');
    final son = temizDort.length >= 4
        ? temizDort.substring(temizDort.length - 4)
        : temizDort.padLeft(4, '9');
    final yeniKart = GumusKartModel(
      id: 'k_yeni_${DateTime.now().microsecondsSinceEpoch}',
      etiket: '${eskiKart.etiket} (Yeni)',
      kartNo: '2900 •••• $son',
      ogrenciMi: eskiKart.ogrenciMi,
      ucretsizMi: eskiKart.ucretsizMi,
      bakiye: aktarilanBakiye,
    );
    liste.add(yeniKart);
    await _kullaniciKartlariniKaydet(talep.kullaniciUid, liste);

    _kayipKartTalepleri[idx] = talep.kopyala(
      durum: KayipKartDurumu.bakiyeAktarildi,
      yeniKartNo: yeniKart.kartNo,
    );
    _bildir();
    await _kaydet();
    return yeniKart;
  }

  /// Kayıp kart talebini reddeder.
  void kayipKartTalebiReddet(String talepId) {
    final idx = _kayipKartTalepleri.indexWhere((t) => t.id == talepId);
    if (idx < 0) return;
    _kayipKartTalepleri[idx] =
        _kayipKartTalepleri[idx].kopyala(durum: KayipKartDurumu.reddedildi);
    _bildir();
    _kaydet();
  }
}
