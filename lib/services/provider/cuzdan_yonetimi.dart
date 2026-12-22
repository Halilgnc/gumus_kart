part of '../ulasim_provider.dart';

// Çoklu Gümüş Kart, bakiye yükleme, otomatik dolum, QR biniş ve transfer işlemleri.
extension CuzdanYonetimiExtension on UlasimProvider {
  void aktifKartSec(int index) {
    if (index < 0 || index >= _kartlar.length) return;
    _aktifKartIndex = index;
    _bildir();
    _kaydet();
  }

  void yeniKartEkle({
    required String etiket,
    required String sonDortHane,
    required bool ogrenciMi,
    bool ucretsizMi = false,
  }) {
    final temizDort = sonDortHane.replaceAll(RegExp(r'[^0-9]'), '');
    final son = temizDort.length >= 4
        ? temizDort.substring(temizDort.length - 4)
        : temizDort.padLeft(4, '9');
    final yeni = GumusKartModel(
      id: 'k${DateTime.now().millisecondsSinceEpoch}',
      etiket: etiket.trim().isEmpty ? 'Gümüş Kartım' : etiket.trim(),
      kartNo: '2900 •••• $son',
      ogrenciMi: ucretsizMi ? false : ogrenciMi,
      ucretsizMi: ucretsizMi,
      bakiye: 0.0,
    );
    _kartlar.add(yeni);
    _aktifKartIndex = _kartlar.length - 1;
    _bildir();
    _kaydet();
  }

  void kartIsmiGuncelle(String kartId, String yeniEtiket) {
    final temiz = yeniEtiket.trim();
    if (temiz.isEmpty) return;
    final idx = _kartlar.indexWhere((k) => k.id == kartId);
    if (idx < 0) return;
    _kartlar[idx] = _kartlar[idx].kopyala(etiket: temiz);
    _bildir();
    _kaydet();
  }

  bool kartSil(String kartId, {String? bakiyeAktarilacakKartId}) {
    final idx = _kartlar.indexWhere((k) => k.id == kartId);
    if (idx < 0) return false;
    final silinen = _kartlar[idx];

    if (silinen.bakiye > 0 &&
        bakiyeAktarilacakKartId != null &&
        bakiyeAktarilacakKartId != kartId) {
      final hedefIdx =
          _kartlar.indexWhere((k) => k.id == bakiyeAktarilacakKartId);
      if (hedefIdx >= 0) {
        final hedef = _kartlar[hedefIdx];
        _kartlar[hedefIdx] =
            hedef.kopyala(bakiye: hedef.bakiye + silinen.bakiye);
        _islemler.insert(
          0,
          CuzdanIslem(
            kartId: hedef.id,
            baslik: 'Bakiye Aktarımı (${silinen.etiket})',
            altBaslik: '${hedef.etiket} kartına aktarıldı',
            tutar: silinen.bakiye,
            tur: IslemTuru.transfer,
            tarih: DateTime.now(),
          ),
        );
      }
    }

    _kartlar.removeAt(idx);
    if (_kartlar.isEmpty) {
      _aktifKartIndex = 0;
    } else {
      _aktifKartIndex = _aktifKartIndex.clamp(0, _kartlar.length - 1);
    }
    _bildir();
    _kaydet();
    return true;
  }

  void kartTipiDegistir(bool ogrenciMi) {
    if (_kartlar.isEmpty) return;
    _kartlar[aktifKartIndex] = aktifKart.kopyala(ogrenciMi: ogrenciMi);
    _dusukBakiyeBildirimKontrolEt();
    _bildir();
    _kaydet();
  }

  KayitliBankaKarti bankaKartiEkle({
    required String kartSahibi,
    required String kartNo,
    required String sonKullanma,
    String? takmaAd,
  }) {
    final rakamlar = kartNo.replaceAll(RegExp(r'[^0-9]'), '');
    final son4 = rakamlar.length >= 4
        ? rakamlar.substring(rakamlar.length - 4)
        : rakamlar.padLeft(4, '0');
    final sema = kartSemasiAlgila(rakamlar);
    final yeni = KayitliBankaKarti(
      id: 'bk_${DateTime.now().microsecondsSinceEpoch}',
      kartSahibi: kartSahibi.trim(),
      sonDortHane: son4,
      sonKullanma: sonKullanma.trim(),
      sema: sema,
      takmaAd: (takmaAd != null && takmaAd.trim().isNotEmpty)
          ? takmaAd.trim()
          : '${sema.ad} •••• $son4',
    );
    _bankaKartlari.add(yeni);
    _bildir();
    _kaydet();
    return yeni;
  }

  void bankaKartiSil(String bankaKartId) {
    _bankaKartlari.removeWhere((b) => b.id == bankaKartId);
    if (_otomatikDolumBankaKartId == bankaKartId) {
      _otomatikDolumBankaKartId = null;
      _otomatikDolumAktif = false;
    }
    _bildir();
    _kaydet();
  }

  bool otomatikDolumAyarla({
    required bool aktif,
    double? esik,
    double? tutar,
    String? bankaKartId,
  }) {
    if (esik != null && esik > 0) _otomatikDolumEsik = esik;
    if (tutar != null && tutar > 0) _otomatikDolumTutar = tutar;
    if (bankaKartId != null &&
        _bankaKartlari.any((b) => b.id == bankaKartId)) {
      _otomatikDolumBankaKartId = bankaKartId;
    }
    if (aktif) {
      if (_otomatikDolumBankaKartId == null && _bankaKartlari.isNotEmpty) {
        _otomatikDolumBankaKartId = _bankaKartlari.first.id;
      }
      if (otomatikDolumBankaKarti == null) {
        _otomatikDolumAktif = false;
        _bildir();
        _kaydet();
        return false;
      }
    }
    _otomatikDolumAktif = aktif;
    _bildir();
    _kaydet();
    return true;
  }

  void bakiyeYukle(
    double miktar, {
    String? odemeYontemiAciklama,
    bool otomatikMi = false,
  }) {
    if (_kartlar.isEmpty || miktar <= 0) return;
    _kartlar[aktifKartIndex] =
        aktifKart.kopyala(bakiye: aktifKart.bakiye + miktar);
    _islemler.insert(
      0,
      CuzdanIslem(
        kartId: aktifKart.id,
        baslik: otomatikMi ? 'Otomatik Bakiye Dolumu' : 'Online Bakiye Yükleme',
        altBaslik:
            '${aktifKart.etiket} · ${odemeYontemiAciklama ?? 'Mobil Dolum'}',
        tutar: miktar,
        tur: IslemTuru.yukleme,
        tarih: DateTime.now(),
      ),
    );
    _bildir();
    _kaydet();
  }

  void _otomatikDolumKontrolEt() {
    if (!_otomatikDolumAktif || !kartVarMi || bakiye >= _otomatikDolumEsik) {
      return;
    }
    final bk = otomatikDolumBankaKarti;
    if (bk == null) return;
    _sonOtomatikDolumTutari = _otomatikDolumTutar;
    _kartlar[aktifKartIndex] =
        aktifKart.kopyala(bakiye: aktifKart.bakiye + _otomatikDolumTutar);
    _islemler.insert(
      0,
      CuzdanIslem(
        kartId: aktifKart.id,
        baslik: 'Otomatik Bakiye Dolumu',
        altBaslik: '${aktifKart.etiket} · ${bk.sema.ad} •••• ${bk.sonDortHane}',
        tutar: _otomatikDolumTutar,
        tur: IslemTuru.yukleme,
        tarih: DateTime.now(),
      ),
    );
  }

  void _dusukBakiyeBildirimKontrolEt() {
    if (!_bildirimlerAcik || !dusukBakiyeMi) return;
    final kart = aktifKartOrNull;
    if (kart == null) return;
    unawaited(
      BildirimServisi.dusukBakiyeBildirimiGonder(
        kartAdi: kart.etiket,
        bakiye: kart.bakiye,
        tekBinisUcreti: tekBinisUcreti,
      ),
    );
  }

  /// Arkadaşın Gümüş Kart'ına bakiye gönderme işlemi.
  bool arkadasaBakiyeGonder({
    required String aliciKartVeyaTel,
    required double miktar,
    String? not,
  }) {
    if (_kartlar.isEmpty ||
        aktifKart.blokeMi ||
        miktar <= 0 ||
        aktifKart.bakiye < miktar) {
      return false;
    }
    _kartlar[aktifKartIndex] =
        aktifKart.kopyala(bakiye: aktifKart.bakiye - miktar);
    final kisaAlici = aliciKartVeyaTel.trim();
    _islemler.insert(
      0,
      CuzdanIslem(
        kartId: aktifKart.id,
        baslik: 'Bakiye Transferi → $kisaAlici',
        altBaslik: (not != null && not.trim().isNotEmpty)
            ? not.trim()
            : '${aktifKart.etiket} üzerinden gönderildi',
        tutar: -miktar,
        tur: IslemTuru.transfer,
        tarih: DateTime.now(),
      ),
    );
    _otomatikDolumKontrolEt();
    _dusukBakiyeBildirimKontrolEt();
    _bildir();
    _kaydet();
    return true;
  }

  // ---------------------------------------------------------------------------
  // 60 Dakika Aktarma İndirimi Yardımcıları (B3)
  // ---------------------------------------------------------------------------

  /// Aktif kartın geçerli aktarma süresinden kalan dakikayı döndürür (0 = yok).
  int aktarmaKalanDakika({DateTime? simdi}) {
    if (!kartVarMi || _sonBinisZamani == null || _sonBinisHatId == null) {
      return 0;
    }
    if (aktifKart.ucretsizMi || _sonBinisKartId != aktifKart.id) {
      return 0;
    }
    final now = simdi ?? DateTime.now();
    final gecenSaniye = now.difference(_sonBinisZamani!).inSeconds;
    if (gecenSaniye < 0 || gecenSaniye >= 60 * 60) return 0;
    return ((60 * 60 - gecenSaniye) / 60).ceil().clamp(1, 60);
  }

  /// Son biniş yapılan hattın kodunu döndürür (ör. "H1").
  String? get sonBinisHatKodu {
    if (_sonBinisHatId == null) return null;
    for (final h in hatlar) {
      if (h.id == _sonBinisHatId) return h.kod;
    }
    return null;
  }

  /// Seçili [hedefHat] için 60 dk aktarma indiriminin geçerli olup olmadığını döndürür.
  bool aktarmaGecerliMi(Hat hedefHat, {DateTime? simdi}) =>
      aktarmaKalanDakika(simdi: simdi) > 0 &&
      _sonBinisHatId != null &&
      _sonBinisHatId != hedefHat.id;

  /// Aktarma hakkı aktifken aynı hatta tekrar binilmek istendiğinde true döner.
  bool ayniHatAktarmaEngeliMi(Hat hedefHat, {DateTime? simdi}) =>
      aktarmaKalanDakika(simdi: simdi) > 0 && _sonBinisHatId == hedefHat.id;

  /// Verilen hat ve tarife seçimine göre QR biniş ücretini hesaplar.
  double qrBinisUcretiHesapla(
    Hat hat, {
    bool kisaMesafe = false,
    DateTime? simdi,
  }) {
    if (!kartVarMi || aktifKart.ucretsizMi) return 0.0;
    if (aktarmaGecerliMi(hat, simdi: simdi)) {
      return aktifKart.ogrenciMi ? _ogrenciAktarmaUcret : _tamAktarmaUcret;
    }
    if (kisaMesafe) return _kisaMesafeUcret;
    return aktifKart.ogrenciMi ? _ogrenciUcret : _tamUcret;
  }

  /// QR ile biniş simülasyonu (65+ ücretsiz, 60 dk aktarma, kısa mesafe veya standart).
  /// Çevrimdışıyken en fazla [UlasimProvider.maxCevrimdisiBinis] adet biniş kuyruğa alınır.
  bool qrBinisYap(Hat hat, {bool kisaMesafe = false}) {
    _sonBinisHataMesaji = null;
    if (_kartlar.isEmpty) {
      _sonBinisHataMesaji = 'Önce bir Gümüş Kart ekleyin.';
      return false;
    }
    if (aktifKart.blokeMi) {
      _sonBinisHataMesaji =
          'Bu Gümüş Kart bloke edilmiştir. Biniş için Kart Merkezi veya yönetici ile iletişime geçin.';
      return false;
    }
    if (cevrimdisiMi && kalanCevrimdisiBinisHakki <= 0) {
      _sonBinisHataMesaji =
          'Çevrimdışı en fazla ${UlasimProvider.maxCevrimdisiBinis} biniş yapılabilir. Devam etmek için internete bağlanın.';
      return false;
    }

    final simdi = DateTime.now();
    final aktarmaMi = aktarmaGecerliMi(hat, simdi: simdi);
    final ucret = qrBinisUcretiHesapla(
      hat,
      kisaMesafe: kisaMesafe,
      simdi: simdi,
    );
    if (aktifKart.bakiye < ucret) {
      _sonBinisHataMesaji =
          'Yetersiz bakiye! Lütfen Gümüş Kart\'ınıza bakiye yükleyin.';
      return false;
    }

    final cevrimdisiEtiket = cevrimdisiMi ? ' · Çevrimdışı kuyrukta' : '';
    final String altBaslik;
    if (aktifKart.ucretsizMi) {
      altBaslik = 'QR Biniş · 65 Yaş+ Ücretsiz$cevrimdisiEtiket';
    } else if (aktarmaMi) {
      altBaslik = 'QR Biniş · 60 dk Aktarma İndirimi$cevrimdisiEtiket';
    } else if (kisaMesafe) {
      altBaslik =
          'QR Biniş · Kısa mesafe (₺${_kisaMesafeUcret.toStringAsFixed(0)})$cevrimdisiEtiket';
    } else {
      altBaslik =
          'QR Biniş · ${aktifKart.ogrenciMi ? 'Öğrenci tarifesi' : 'Tam tarife'}$cevrimdisiEtiket';
    }

    _kartlar[aktifKartIndex] =
        aktifKart.kopyala(bakiye: aktifKart.bakiye - ucret);
    _islemler.insert(
      0,
      CuzdanIslem(
        kartId: aktifKart.id,
        baslik: '${hat.kod} · ${hat.ad}',
        altBaslik: altBaslik,
        tutar: -ucret,
        tur: IslemTuru.binis,
        tarih: simdi,
      ),
    );

    if (cevrimdisiMi) {
      _bekleyenIslemler.insert(
        0,
        BekleyenIslem(
          id: 'bkl_${simdi.microsecondsSinceEpoch}',
          tur: 'qrBinis',
          baslik: '${hat.kod} · QR Biniş',
          detay: '${aktifKart.etiket} · ${aktarmaMi ? 'Aktarma' : 'Standart'}',
          tarih: simdi,
          tutar: ucret,
        ),
      );
    }

    // Aktarma hakkı kullanıldıysa sıfırla; değilse ve kart ücretsiz değilse 60 dk başlat.
    if (aktarmaMi) {
      _sonBinisZamani = null;
      _sonBinisHatId = null;
      _sonBinisKartId = null;
    } else if (!aktifKart.ucretsizMi) {
      _sonBinisZamani = simdi;
      _sonBinisHatId = hat.id;
      _sonBinisKartId = aktifKart.id;
    }

    if (!cevrimdisiMi) {
      _otomatikDolumKontrolEt();
    }
    _dusukBakiyeBildirimKontrolEt();
    _bildir();
    _kaydet();
    return true;
  }
}
