part of '../ulasim_provider.dart';

// Şehirler arası Trabzon & Bayburt minibüs biletleme ve iptal işlemleri.
extension SehirlerArasiYonetimiExtension on UlasimProvider {
  /// Belirli bir sefer için dolu koltuk numaralarını döndürür (demo + satın alınan aktif biletler).
  Set<int> doluKoltuklar(String hatId, String tarihIso, String saat) {
    final sabitSeed = '$hatId|$tarihIso|$saat'
        .codeUnits
        .fold<int>(0, (toplam, c) => toplam * 31 + c);
    final sonuc = <int>{};
    for (var k = 0; k < 4; k++) {
      final koltuk = ((sabitSeed.abs() + k * 5 + 1) % 16) + 1;
      sonuc.add(koltuk);
    }
    for (final b in _biletler) {
      if (b.durum == BiletDurumu.aktif &&
          b.hatId == hatId &&
          b.tarihEtiketi == tarihIso &&
          b.kalkisSaati == saat) {
        sonuc.add(b.koltukNo);
      }
    }
    return sonuc;
  }

  /// Koltuk seçimiyle şehirler arası minibüs bileti satın alır.
  SehirlerArasiBilet? biletSatinAl({
    required SehirlerArasiHat hat,
    required String tarihIso,
    required String kalkisSaati,
    required int koltukNo,
    required String yolcuAdi,
    required String yolcuTelefon,
    required bool ogrenciBileti,
    required BiletOdemeYontemi odemeYontemi,
    String? bankaKartAciklama,
  }) {
    if (koltukNo < 1 || koltukNo > hat.koltukSayisi) return null;
    if (doluKoltuklar(hat.id, tarihIso, kalkisSaati).contains(koltukNo)) {
      return null;
    }

    final ucret = ogrenciBileti ? hat.ogrenciUcret : hat.tamUcret;
    late final String odemeDetay;

    if (odemeYontemi == BiletOdemeYontemi.gumusKart) {
      if (!kartVarMi || bakiye < ucret) return null;
      _kartlar[aktifKartIndex] =
          aktifKart.kopyala(bakiye: aktifKart.bakiye - ucret);
      _islemler.insert(
        0,
        CuzdanIslem(
          kartId: aktifKart.id,
          baslik: 'Minibüs Bileti · ${hat.nereden} → ${hat.nereye}',
          altBaslik: '$tarihIso · $kalkisSaati · Koltuk $koltukNo',
          tutar: -ucret,
          tur: IslemTuru.binis,
          tarih: DateTime.now(),
        ),
      );
      _otomatikDolumKontrolEt();
      _dusukBakiyeBildirimKontrolEt();
      odemeDetay = 'Gümüş Kart (${aktifKart.etiket})';
    } else {
      odemeDetay = bankaKartAciklama ?? 'Banka / Kredi Kartı';
    }

    final zaman = DateTime.now();
    final pnrSayi = (zaman.microsecondsSinceEpoch % 900000) + 100000;
    final yeniBilet = SehirlerArasiBilet(
      id: 'blt_${zaman.microsecondsSinceEpoch}',
      pnr: 'GK$pnrSayi',
      hatId: hat.id,
      nereden: hat.nereden,
      nereye: hat.nereye,
      kalkisNoktasi: hat.kalkisNoktasi,
      peron: hat.peron,
      isletmeci: hat.isletmeci,
      tarihEtiketi: tarihIso,
      kalkisSaati: kalkisSaati,
      koltukNo: koltukNo,
      yolcuAdi: yolcuAdi.trim(),
      yolcuTelefon: yolcuTelefon.trim(),
      ogrenciBileti: ogrenciBileti,
      ucret: ucret,
      odemeYontemi: odemeYontemi,
      odemeDetay: odemeDetay,
      durum: BiletDurumu.aktif,
      satinAlmaTarihi: zaman,
    );

    _biletler.insert(0, yeniBilet);
    _bildir();
    _kaydet();
    return yeniBilet;
  }

  /// Aktif bileti iptal eder; Gümüş Kart ile alınmışsa tutarı karta iade eder.
  bool biletIptalEt(String biletId) {
    final idx = _biletler.indexWhere((b) => b.id == biletId);
    if (idx < 0) return false;
    final bilet = _biletler[idx];
    if (bilet.durum == BiletDurumu.iptal) return false;

    _biletler[idx] = bilet.kopyala(durum: BiletDurumu.iptal);
    if (bilet.odemeYontemi == BiletOdemeYontemi.gumusKart && kartVarMi) {
      _kartlar[aktifKartIndex] =
          aktifKart.kopyala(bakiye: aktifKart.bakiye + bilet.ucret);
      _islemler.insert(
        0,
        CuzdanIslem(
          kartId: aktifKart.id,
          baslik: 'Bilet İadesi · ${bilet.pnr}',
          altBaslik: '${bilet.nereden} → ${bilet.nereye} iptal iadesi',
          tutar: bilet.ucret,
          tur: IslemTuru.yukleme,
          tarih: DateTime.now(),
        ),
      );
    }
    _bildir();
    _kaydet();
    return true;
  }
}
