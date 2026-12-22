part of '../ulasim_provider.dart';

// Giriş, kayıt, misafir modu, 4 haneli PIN, vize ve 65+ sade arayüz yönetimi.
extension HesapYonetimiExtension on UlasimProvider {
  Future<String?> kayitOl({
    required String ad,
    required String eposta,
    required String telefon,
    required String sifre,
    required YolcuTipi yolcuTipi,
    String okul = '',
    required bool kvkkOnayli,
  }) async {
    final temizAd = ad.trim();
    final temizEposta = eposta.trim().toLowerCase();
    final temizTel = telefon.trim();
    if (temizAd.length < 2) return 'Lütfen ad soyadınızı girin.';
    if (!temizEposta.contains('@') || !temizEposta.contains('.')) {
      return 'Geçerli bir e-posta adresi girin.';
    }
    if (temizTel.length < 10) return 'Geçerli bir telefon numarası girin.';
    if (sifre.length < 6) return 'Şifre en az 6 karakter olmalıdır.';
    if (!kvkkOnayli) {
      return 'Devam etmek için KVKK Aydınlatma Metni\'ni onaylayın.';
    }
    if (_hesaplar.any((h) => h.eposta.toLowerCase() == temizEposta)) {
      return 'Bu e-posta adresiyle zaten kayıtlı bir hesap var.';
    }

    final yeni = YerelHesap(
      uid: 'usr_${DateTime.now().microsecondsSinceEpoch}',
      ad: temizAd,
      eposta: temizEposta,
      telefon: temizTel,
      okul: okul.trim(),
      sifreHash: guvenliOzet(sifre),
      yolcuTipi: yolcuTipi,
      sadeModAktif: yolcuTipi == YolcuTipi.altmisBesUstu,
      kvkkOnayli: true,
      kayitTarihi: DateTime.now(),
    );

    _hesaplar.add(yeni);
    await YerelHesapServisi.hesaplariKaydet(_hesaplar);

    _oturumDurumu = OturumDurumu.kayitli;
    _aktifHesapUid = yeni.uid;
    _kullaniciAdi = yeni.ad;
    _kullaniciTelefon = yeni.telefon;
    _kullaniciEposta = yeni.eposta;
    _ogrenciOkul = yeni.okul;
    _yolcuTipi = yeni.yolcuTipi;
    _sadeModAktif = yeni.sadeModAktif;
    _transferPinHash = null;

    // Yeni kullanıcı kartını satış noktasından alıp kendisi tanıtacağı için boş başlar.
    _kartlar.clear();
    _tumHesapKartlari[yeni.uid] = [];
    _bankaKartlari.clear();
    _biletler.clear();
    _islemler.clear();
    _otomatikDolumAktif = false;
    _otomatikDolumBankaKartId = null;
    _aktifKartIndex = 0;

    await _kaydet();
    _bildir();
    return null;
  }

  Future<String?> girisYap({
    required String eposta,
    required String sifre,
  }) async {
    final temizEposta = eposta.trim().toLowerCase();
    if (temizEposta == UlasimProvider.adminEposta) {
      return yoneticiGirisYap(eposta: temizEposta, sifre: sifre);
    }
    final idx = _hesaplar.indexWhere(
      (h) => h.eposta.toLowerCase() == temizEposta,
    );
    if (idx < 0) return 'Bu e-posta adresiyle kayıtlı hesap bulunamadı.';
    final hesap = _hesaplar[idx];
    if (hesap.askidaMi) {
      return 'Bu hesap belediye yöneticisi tarafından askıya alınmıştır. Lütfen Kart Merkezi ile iletişime geçin.';
    }
    if (hesap.sifreHash != guvenliOzet(sifre)) {
      return 'E-posta veya şifre hatalı.';
    }

    _oturumDurumu = OturumDurumu.kayitli;
    _aktifHesapUid = hesap.uid;
    _kullaniciAdi = hesap.ad;
    _kullaniciTelefon = hesap.telefon;
    _kullaniciEposta = hesap.eposta;
    _ogrenciOkul = hesap.okul;
    _yolcuTipi = hesap.yolcuTipi;
    _sadeModAktif = hesap.sadeModAktif;
    _transferPinHash = hesap.transferPinHash;

    final prefs = await SharedPreferences.getInstance();
    await _hesapVerisiniYukle(prefs);
    await _kaydet();
    _bildir();
    return null;
  }

  Future<void> misafirGirisYap() async {
    _oturumDurumu = OturumDurumu.misafir;
    _aktifHesapUid = null;
    _kullaniciAdi = 'Misafir';
    _sadeModAktif = false;
    await _kaydet();
    _bildir();
  }

  Future<void> cikisYap() async {
    _oturumDurumu = OturumDurumu.cikisYapildi;
    _aktifHesapUid = null;
    _sadeModAktif = false;
    await _kaydet();
    _bildir();
  }

  Future<String?> sifreDegistir({
    required String mevcutSifre,
    required String yeniSifre,
  }) async {
    if (yeniSifre.length < 6) {
      return 'Yeni şifre en az 6 karakter olmalıdır.';
    }
    final idx = _hesaplar.indexWhere((h) => h.uid == _aktifHesapUid);
    if (idx < 0) return 'Aktif hesap bulunamadı.';
    if (_hesaplar[idx].sifreHash != guvenliOzet(mevcutSifre)) {
      return 'Mevcut şifreniz hatalı.';
    }
    _hesaplar[idx] = _hesaplar[idx].kopyala(
      sifreHash: guvenliOzet(yeniSifre),
    );
    await YerelHesapServisi.hesaplariKaydet(_hesaplar);
    _bildir();
    return null;
  }

  bool transferPinBelirle(String yeniPin) {
    final temiz = yeniPin.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(temiz)) return false;
    final ozet = guvenliOzet(temiz);
    _transferPinHash = ozet;
    final idx = _hesaplar.indexWhere((h) => h.uid == _aktifHesapUid);
    if (idx >= 0) {
      _hesaplar[idx] = _hesaplar[idx].kopyala(transferPinHash: ozet);
      YerelHesapServisi.hesaplariKaydet(_hesaplar);
    }
    _bildir();
    return true;
  }

  void transferPinKaldir() {
    _transferPinHash = null;
    final idx = _hesaplar.indexWhere((h) => h.uid == _aktifHesapUid);
    if (idx >= 0) {
      _hesaplar[idx] = _hesaplar[idx].kopyala(pinTemizle: true);
      YerelHesapServisi.hesaplariKaydet(_hesaplar);
    }
    _bildir();
  }

  bool transferPinDogrula(String pin) {
    if (!transferPinAktif) return true;
    return guvenliOzet(pin.trim()) == _transferPinHash;
  }

  void sadeModDegistir(bool aktif) {
    if (_sadeModAktif == aktif) return;
    _sadeModAktif = aktif;
    final idx = _hesaplar.indexWhere((h) => h.uid == _aktifHesapUid);
    if (idx >= 0) {
      _hesaplar[idx] = _hesaplar[idx].kopyala(sadeModAktif: aktif);
      YerelHesapServisi.hesaplariKaydet(_hesaplar);
    }
    _bildir();
  }

  Future<void> hesabiSil() async {
    final silinecekUid = _aktifHesapUid;
    if (silinecekUid != null) {
      final prefs = await SharedPreferences.getInstance();
      for (final key in [
        'kullaniciAdi',
        'kullaniciTelefon',
        'ogrenciOkul',
        'vizeBitisTarihi',
        'aktifKartIndex',
        'gumusKartlar',
        'kayitliBankaKartlari',
        'otomatikDolumAktif',
        'otomatikDolumEsik',
        'otomatikDolumTutar',
        'otomatikDolumBankaKartId',
        'sehirlerArasiBiletler',
      ]) {
        await prefs.remove(_k(key));
      }
      _hesaplar.removeWhere((h) => h.uid == silinecekUid);
      _tumHesapKartlari.remove(silinecekUid);
      await YerelHesapServisi.hesaplariKaydet(_hesaplar);
    }
    _kartlar.clear();
    _bankaKartlari.clear();
    _biletler.clear();
    _islemler.clear();
    _transferPinHash = null;
    _oturumDurumu = OturumDurumu.cikisYapildi;
    _aktifHesapUid = null;
    _sadeModAktif = false;
    await _kaydet();
    _bildir();
  }

  void vizeYenile() {
    _vizeBitisTarihi = DateTime(
      _vizeBitisTarihi.year + 1,
      _vizeBitisTarihi.month,
      _vizeBitisTarihi.day,
    );
    _bildir();
    _kaydet();
  }

  void bildirimAyarDegistir(bool acik) {
    if (_bildirimlerAcik == acik) return;
    _bildirimlerAcik = acik;
    _bildir();
    _kaydet();
  }
}
