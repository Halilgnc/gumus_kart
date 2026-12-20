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
}
