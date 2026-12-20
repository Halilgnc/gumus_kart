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
    if (_kartlar.isEmpty || miktar <= 0 || aktifKart.bakiye < miktar) {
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

  /// QR ile biniş simülasyonu (65+ ücretsiz, standart veya ₺20 kısa mesafe tarifesi).
  bool qrBinisYap(Hat hat, {bool kisaMesafe = false}) {
    if (_kartlar.isEmpty) return false;
    final double ucret = aktifKart.ucretsizMi
        ? 0.0
        : (kisaMesafe
            ? 20.0
            : (aktifKart.ogrenciMi ? hat.ogrenciUcret : hat.tamUcret));
    if (aktifKart.bakiye < ucret) return false;
    _kartlar[aktifKartIndex] =
        aktifKart.kopyala(bakiye: aktifKart.bakiye - ucret);
    _islemler.insert(
      0,
      CuzdanIslem(
        kartId: aktifKart.id,
        baslik: '${hat.kod} · ${hat.ad}',
        altBaslik: aktifKart.ucretsizMi
            ? 'QR Biniş · 65 Yaş+ Ücretsiz'
            : 'QR Biniş · ${kisaMesafe ? 'Kısa mesafe (₺20)' : (aktifKart.ogrenciMi ? 'Öğrenci tarifesi' : 'Tam tarife')}',
        tutar: -ucret,
        tur: IslemTuru.binis,
        tarih: DateTime.now(),
      ),
    );
    _otomatikDolumKontrolEt();
    _dusukBakiyeBildirimKontrolEt();
    _bildir();
    _kaydet();
    return true;
  }
}
