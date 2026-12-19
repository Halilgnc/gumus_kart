import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gumushane_ulasim/models/models.dart';
import 'package:gumushane_ulasim/services/bildirim_servisi.dart';
import 'package:gumushane_ulasim/services/harita_rota_servisi.dart';
import 'package:gumushane_ulasim/services/hava_servisi.dart';
import 'package:gumushane_ulasim/services/ulasim_provider.dart';
import 'package:gumushane_ulasim/theme/gumus_tema.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Atatürk Caddesi ile Bağlarbaşı Üniversite arasında H1 direkt rotası bulunur', () {
    final provider = UlasimProvider();
    final sonuc = provider.rotaBul('ataturk', 'universite');
    expect(sonuc, isNotEmpty);
    expect(sonuc.first.aktarmali, isFalse);
    expect(sonuc.any((r) => r.adimlar.first.hat.kod == 'H1'), isTrue);
  });

  test('2. Etap TOKİ ile Bağlarbaşı Üniversite arasında aktarmalı rota bulunur', () {
    final provider = UlasimProvider();
    final sonuc = provider.rotaBul('toki2', 'universite');
    expect(sonuc, isNotEmpty);
    expect(sonuc.first.aktarmali, isTrue);
  });

  test('Çoklu kart ekleme ve arkadaşa bakiye gönderme çalışır', () {
    final provider = UlasimProvider();
    final ilkBakiye = provider.bakiye;
    final gonderildi = provider.arkadasaBakiyeGonder(
      aliciKartVeyaTel: '2900 1929',
      miktar: 25.0,
    );
    expect(gonderildi, isTrue);
    expect(provider.bakiye, ilkBakiye - 25.0);

    provider.yeniKartEkle(
      etiket: 'Kardeşimin Kartı',
      sonDortHane: '5529',
      ogrenciMi: true,
    );
    expect(provider.kartlar.length, 2);
    expect(provider.aktifKart.etiket, 'Kardeşimin Kartı');
  });

  test('Durak alarmı ekleme ve gerçek Gümüşhane dolum noktaları çalışır', () {
    final provider = UlasimProvider();
    final baslangicSayi = provider.alarmlar.length;
    provider.alarmEkle(
      tip: AlarmTipi.inisDuragi,
      durakId: 'universite',
      kacDkOnce: 3,
    );
    expect(provider.alarmlar.length, baslangicSayi + 1);
    expect(provider.siraliDolumNoktalari(), isNotEmpty);
  });

  group('Karanlık mod', () {
    test('Varsayılan açık tema; karanlikModDegistir ve temaModuDegistir çalışır', () {
      final provider = UlasimProvider();
      var bildirimSayisi = 0;
      provider.addListener(() => bildirimSayisi++);

      expect(provider.temaModu, ThemeMode.light);
      expect(provider.karanlikModAktif, isFalse);

      provider.karanlikModDegistir(true);
      expect(provider.temaModu, ThemeMode.dark);
      expect(provider.karanlikModAktif, isTrue);

      provider.karanlikModDegistir(false);
      expect(provider.temaModu, ThemeMode.light);
      expect(provider.karanlikModAktif, isFalse);

      provider.temaModuDegistir(ThemeMode.system);
      expect(provider.temaModu, ThemeMode.system);
      expect(provider.karanlikModAktif, isFalse);

      expect(bildirimSayisi, greaterThanOrEqualTo(3));
    });

    test('Tema modu SharedPreferences ile kalıcıdır', () async {
      final provider = UlasimProvider();
      provider.temaModuDegistir(ThemeMode.dark);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final yeni = UlasimProvider();
      await yeni.yukle();
      expect(yeni.temaModu, ThemeMode.dark);
      expect(yeni.karanlikModAktif, isTrue);
    });

    testWidgets('GumusTema renk yardımcıları açık/koyu temaya uyum sağlar', (tester) async {
      late Color acikKart, koyuKart, acikArka, koyuArka, koyuMetin;
      late bool acikKaranlik, koyuKaranlik;

      await tester.pumpWidget(MaterialApp(
        theme: GumusTema.acikTema,
        home: Builder(builder: (context) {
          acikKart = GumusTema.kartRengi(context);
          acikArka = GumusTema.arkaPlanRengi(context);
          acikKaranlik = GumusTema.karanlikMi(context);
          return const SizedBox();
        }),
      ));
      await tester.pumpWidget(MaterialApp(
        theme: GumusTema.koyuTema,
        home: Builder(builder: (context) {
          koyuKart = GumusTema.kartRengi(context);
          koyuArka = GumusTema.arkaPlanRengi(context);
          koyuMetin = GumusTema.metinAnaRengi(context);
          koyuKaranlik = GumusTema.karanlikMi(context);
          return const SizedBox();
        }),
      ));
      // MaterialApp tema geçişini animasyonla yapar; geçişin bitmesini bekle.
      await tester.pumpAndSettle();

      expect(GumusTema.koyuTema.brightness, Brightness.dark);
      expect(acikKaranlik, isFalse);
      expect(koyuKaranlik, isTrue);
      expect(acikKart, const Color(0xFFFFFFFF));
      expect(koyuKart, const Color(0xFF1C1A18));
      expect(acikArka, const Color(0xFFFAF9F7));
      expect(koyuArka, const Color(0xFF121110));
      expect(koyuMetin, const Color(0xFFF5F3F0));
    });
  });

  group('Profil & öğrenci vizesi', () {
    test('profilGuncelle alanları günceller, boş değerleri yok sayar', () {
      final provider = UlasimProvider();
      expect(provider.kullaniciTelefon, '+90 535 029 29 29');
      expect(provider.kullaniciEposta, 'elif@gumushane.edu.tr');

      provider.profilGuncelle(
        ad: '  Ayşe ',
        telefon: '+90 555 111 22 33',
        eposta: 'ayse@gumushane.edu.tr',
        okul: 'Gümüşhane Üniversitesi · İktisat Fak.',
      );
      expect(provider.kullaniciAdi, 'Ayşe');
      expect(provider.kullaniciTelefon, '+90 555 111 22 33');
      expect(provider.kullaniciEposta, 'ayse@gumushane.edu.tr');
      expect(provider.ogrenciOkul, 'Gümüşhane Üniversitesi · İktisat Fak.');

      provider.profilGuncelle(telefon: '+90 532 000 00 00');
      expect(provider.kullaniciAdi, 'Ayşe');
      expect(provider.kullaniciTelefon, '+90 532 000 00 00');
    });

    test('vizeYenile bitiş tarihini 1 yıl uzatır ve kalıcıdır', () async {
      final provider = UlasimProvider();
      expect(provider.vizeBitisTarihi, DateTime(2027, 6, 30));

      provider.vizeYenile();
      expect(provider.vizeBitisTarihi, DateTime(2028, 6, 30));
      provider.vizeYenile();
      expect(provider.vizeBitisTarihi, DateTime(2029, 6, 30));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final yeni = UlasimProvider();
      await yeni.yukle();
      expect(yeni.vizeBitisTarihi, DateTime(2029, 6, 30));
    });

    test('bildirimAyarDegistir çalışır', () {
      final provider = UlasimProvider();
      expect(provider.bildirimlerAcik, isTrue);
      provider.bildirimAyarDegistir(false);
      expect(provider.bildirimlerAcik, isFalse);
    });
  });

  group('Gerçekçi yol geometrisi', () {
    const mesafe = Distance();

    test('gercekciHatRotasi her hat için durakları takip eden yoğun poligon üretir', () {
      final provider = UlasimProvider();
      for (final hat in provider.hatlar) {
        final duraklar = provider.hattinDuraklari(hat);
        final rota = gercekciHatRotasi(duraklar);

        expect(rota.length, greaterThan(duraklar.length),
            reason: '${hat.kod} rotası düz çizgiden yoğun olmalı');
        expect(mesafe(rota.first, duraklar.first.konum), lessThan(50),
            reason: '${hat.kod} ilk duraktan başlamalı');
        expect(mesafe(rota.last, duraklar.last.konum), lessThan(50),
            reason: '${hat.kod} son durakta bitmeli');

        // Her durak rotaya yakın olmalı (yol durakların önünden geçer)
        for (final d in duraklar) {
          final enYakin = rota
              .map((p) => mesafe(p, d.konum))
              .reduce((a, b) => a < b ? a : b);
          expect(enYakin, lessThan(150),
              reason: '${hat.kod} rotası ${d.ad} durağına yakın geçmeli');
        }

        // Ardışık noktalar arasında dağları kesen uzun düz atlamalar olmamalı
        for (var i = 1; i < rota.length; i++) {
          expect(mesafe(rota[i - 1], rota[i]), lessThan(1500));
        }

        // Tüm noktalar Gümüşhane çevresinde
        for (final p in rota) {
          expect(p.latitude, inInclusiveRange(40.3, 40.6));
          expect(p.longitude, inInclusiveRange(39.3, 39.7));
        }
      }
    });

    test('Boş ve tek duraklı listelerde güvenli davranır', () {
      final provider = UlasimProvider();
      expect(() => gercekciHatRotasi(const []), returnsNormally);
      final tek = gercekciHatRotasi([provider.duraklar.first]);
      expect(tek.length, lessThanOrEqualTo(1));
    });

    test('aracKonumuVeAcisi rota üzerinde konum, açı ve sonraki durak verir', () {
      final provider = UlasimProvider();
      final hat = provider.hatlar.first;
      final duraklar = provider.hattinDuraklari(hat);
      final rota = gercekciHatRotasi(duraklar);

      for (final ilerleme in [0.0, 0.1, 0.33, 0.5, 0.77, 0.95]) {
        final (konum, aci, sonraki, kalan) =
            aracKonumuVeAcisi(duraklar, ilerleme, rotaNoktalari: rota);
        expect(aci.isFinite, isTrue);
        expect(kalan, greaterThanOrEqualTo(0));
        expect(duraklar.map((d) => d.id), contains(sonraki.id));
        final enYakin = rota
            .map((p) => mesafe(p, konum))
            .reduce((a, b) => a < b ? a : b);
        expect(enYakin, lessThan(800));
      }
    });
  });

  group('Aşama 1: Hatlar yön/tarife, favori sabitleme ve hava durumu', () {
    test('Hat.saatlerGetir hafta içi/cumartesi/pazar ve gidiş/dönüş saatlerini doğru verir', () {
      final provider = UlasimProvider();
      final h1 = provider.hatBul('h1');

      final haftaIciGidis = h1.saatlerGetir(gun: TarifeGunu.haftaIci, donus: false);
      final haftaIciDonus = h1.saatlerGetir(gun: TarifeGunu.haftaIci, donus: true);
      final cumartesi = h1.saatlerGetir(gun: TarifeGunu.cumartesi);
      final pazar = h1.saatlerGetir(gun: TarifeGunu.pazar);

      expect(haftaIciGidis.first, '07:10');
      expect(haftaIciDonus.first, '07:20');
      expect(cumartesi.first, '07:30');
      expect(pazar.first, '08:00');
      expect(h1.yoneGoreDurakIdleri(donus: true).first, h1.durakIdleri.last);
    });

    test('filtreliVeSiraliHatlar favori hatları en üste sabitler', () {
      final provider = UlasimProvider();
      expect(provider.filtreliVeSiraliHatlar().first.kod, 'H1');

      provider.favoriHatDegistir('d4');
      final sirali = provider.filtreliVeSiraliHatlar();
      expect(sirali.first.kod, 'D4');

      final sadeceFav = provider.filtreliVeSiraliHatlar(sadeceFavoriler: true);
      expect(sadeceFav.length, 1);
      expect(sadeceFav.first.kod, 'D4');
    });

    test('GumusHavaDurumu buzlanmaRiski eşiği doğru çalışır', () {
      const soguk = GumusHavaDurumu(
        sicaklik: 1.5,
        hissedilen: -1.0,
        wmoKodu: 1,
        ruzgarKmh: 10,
      );
      const ilik = GumusHavaDurumu(
        sicaklik: 12.0,
        hissedilen: 12.0,
        wmoKodu: 0,
        ruzgarKmh: 5,
      );
      const karli = GumusHavaDurumu(
        sicaklik: 3.5,
        hissedilen: 1.0,
        wmoKodu: 71,
        ruzgarKmh: 12,
      );

      expect(soguk.buzlanmaRiski, isTrue);
      expect(ilik.buzlanmaRiski, isFalse);
      expect(karli.buzlanmaRiski, isTrue);
    });
  });

  group('Aşama 2: Kart silme/düzenleme, banka kartı, otomatik dolum ve QR biniş', () {
    test('kartIsmiGuncelle kart adını günceller ve SharedPreferences ile kalıcıdır', () async {
      final provider = UlasimProvider();
      final kartId = provider.aktifKart.id;
      provider.kartIsmiGuncelle(kartId, '  Üniversite Kartım ');
      expect(provider.aktifKart.etiket, 'Üniversite Kartım');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final yeni = UlasimProvider();
      await yeni.yukle();
      expect(yeni.aktifKart.etiket, 'Üniversite Kartım');
    });

    test('kartSil bakiye aktarır ve tüm kartlar silinince çökmeden boş duruma geçer', () async {
      final provider = UlasimProvider();
      final ilkKart = provider.aktifKart;
      provider.yeniKartEkle(
        etiket: 'Yedek Kart',
        sonDortHane: '8829',
        ogrenciMi: false,
      );
      final ikinciKart = provider.aktifKart;
      expect(provider.kartlar.length, 2);

      final silindi = provider.kartSil(
        ilkKart.id,
        bakiyeAktarilacakKartId: ikinciKart.id,
      );
      expect(silindi, isTrue);
      expect(provider.kartlar.length, 1);
      expect(provider.aktifKart.bakiye, ilkKart.bakiye);

      final hepsiSilindi = provider.kartSil(ikinciKart.id);
      expect(hepsiSilindi, isTrue);
      expect(provider.kartVarMi, isFalse);
      expect(provider.aktifKartOrNull, isNull);
      expect(provider.bakiye, 0.0);
      expect(provider.dusukBakiyeMi, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final yeni = UlasimProvider();
      await yeni.yukle();
      expect(yeni.kartVarMi, isFalse);
      expect(yeni.aktifKartOrNull, isNull);
      expect(yeni.bakiye, 0.0);
    });

    test('kartSemasiAlgila TROY/VISA/Mastercard algılar ve banka kartı kalıcı eklenir/silinir', () async {
      expect(kartSemasiAlgila('9792 0011 2233 4455'), KartSema.troy);
      expect(kartSemasiAlgila('4543 6000 1234 5678'), KartSema.visa);
      expect(kartSemasiAlgila('5406 6700 1234 5678'), KartSema.mastercard);
      expect(kartSemasiAlgila('2221 0011 2233 4455'), KartSema.mastercard);

      final provider = UlasimProvider();
      final bk = provider.bankaKartiEkle(
        kartSahibi: 'Elif Yılmaz',
        kartNo: '9792 1122 3344 5566',
        sonKullanma: '08/29',
      );
      expect(bk.sema, KartSema.troy);
      expect(bk.sonDortHane, '5566');
      expect(provider.bankaKartlari.length, 1);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final yeni = UlasimProvider();
      await yeni.yukle();
      expect(yeni.bankaKartlari.length, 1);
      expect(yeni.bankaKartlari.first.sema, KartSema.troy);

      yeni.bankaKartiSil(bk.id);
      expect(yeni.bankaKartlari, isEmpty);
    });

    test('dusukBakiyeMi ve otomatikDolumAyarla biniş sonrası otomatik dolum yapar', () {
      final provider = UlasimProvider();
      final h1 = provider.hatBul('h1');

      // Öğrenci kartı başlangıç bakiyesi ₺84,50 -> 3 biniş (3 × ₺25 = ₺75) sonrası ₺9,50 kalır
      expect(provider.dusukBakiyeMi, isFalse);
      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.bakiye, closeTo(9.5, 0.01));
      expect(provider.dusukBakiyeMi, isTrue);

      // Banka kartı kaydedip otomatik dolumu aç (₺30 altı -> +₺100)
      final bk = provider.bankaKartiEkle(
        kartSahibi: 'Elif Yılmaz',
        kartNo: '4543 1111 2222 3333',
        sonKullanma: '11/28',
      );
      expect(
        provider.otomatikDolumAyarla(
          aktif: true,
          esik: 30.0,
          tutar: 100.0,
          bankaKartId: bk.id,
        ),
        isTrue,
      );

      // +₺35 ekleyip ₺44,50'ye çıkar -> sonra ₺25 biniş yap -> ₺19,50 (<₺30) olunca +₺100 yüklenmeli
      provider.bakiyeYukle(35.0, odemeYontemiAciklama: 'VISA •••• 3333');
      expect(provider.bakiye, closeTo(44.5, 0.01));

      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.sonOtomatikDolumTutariTuket(), 100.0);
      expect(provider.sonOtomatikDolumTutariTuket(), isNull);
      expect(provider.bakiye, closeTo(119.5, 0.01));
      expect(provider.islemler.first.baslik, 'Otomatik Bakiye Dolumu');
    });

    test('qrBinisYap kısa mesafe modunda ₺20,00 düşer', () {
      final provider = UlasimProvider();
      final h1 = provider.hatBul('h1');
      final ilk = provider.bakiye;

      expect(provider.qrBinisYap(h1, kisaMesafe: true), isTrue);
      expect(provider.bakiye, closeTo(ilk - 20.0, 0.01));
      expect(provider.islemler.first.altBaslik, contains('Kısa mesafe'));
    });

    test('düşük bakiyeye düşünce telefon bildirimi tetiklenir', () {
      String? gelenBaslik;
      String? gelenMesaj;
      BildirimServisi.testDinleyici = (b, m) {
        gelenBaslik = b;
        gelenMesaj = m;
      };
      addTearDown(() => BildirimServisi.testDinleyici = null);

      final provider = UlasimProvider();
      final h1 = provider.hatBul('h1');

      // 3 biniş sonrası ₺9,50 kalır (< ₺25) ve bildirim gönderilir.
      provider.qrBinisYap(h1);
      provider.qrBinisYap(h1);
      expect(gelenBaslik, isNull);
      provider.qrBinisYap(h1);
      expect(gelenBaslik, 'Gümüş Kart · Düşük Bakiye Uyarısı');
      expect(gelenMesaj, contains('₺9,50'));

      // Bildirimler kapatıldığında tekrar tetiklenmez.
      gelenBaslik = null;
      provider.bildirimAyarDegistir(false);
      provider.kartTipiDegistir(false);
      expect(gelenBaslik, isNull);
    });
  });

  group('Aşama 3: Şehirler arası Trabzon & Bayburt biletleme', () {
    test('4 bölgesel hat (Trabzon/Bayburt gidiş-dönüş) tanımlıdır', () {
      final provider = UlasimProvider();
      expect(provider.sehirlerArasiHatlar.length, 4);
      final trb = provider.sehirlerArasiHatBul('trb_gidis');
      final byb = provider.sehirlerArasiHatBul('byb_gidis');
      expect(trb.nereye, 'Trabzon');
      expect(byb.nereye, 'Bayburt');
      expect(trb.seferSaatleri, isNotEmpty);
      expect(byb.seferSaatleri, isNotEmpty);
    });

    test('Gümüş Kart ile koltuk seçerek bilet alma, kalıcılık, iptal ve iade çalışır', () async {
      final provider = UlasimProvider();
      provider.bakiyeYukle(150.0); // 84.50 + 150 = 234.50 TL
      final hat = provider.sehirlerArasiHatBul('trb_gidis');
      const tarih = '2026-12-10';
      const saat = '09:30';

      final baslangicDolu = provider.doluKoltuklar(hat.id, tarih, saat);
      final bosKoltuk =
          List.generate(16, (i) => i + 1).firstWhere((k) => !baslangicDolu.contains(k));

      final ilkBakiye = provider.bakiye;
      final bilet = provider.biletSatinAl(
        hat: hat,
        tarihIso: tarih,
        kalkisSaati: saat,
        koltukNo: bosKoltuk,
        yolcuAdi: 'Elif Yılmaz',
        yolcuTelefon: '+90 535 029 29 29',
        ogrenciBileti: true,
        odemeYontemi: BiletOdemeYontemi.gumusKart,
      );

      expect(bilet, isNotNull);
      expect(bilet!.pnr, startsWith('GK'));
      expect(provider.bakiye, closeTo(ilkBakiye - hat.ogrenciUcret, 0.01));
      expect(provider.doluKoltuklar(hat.id, tarih, saat), contains(bosKoltuk));

      // Aynı dolu koltuğu tekrar satın almaya çalışınca reddedilir
      final cift = provider.biletSatinAl(
        hat: hat,
        tarihIso: tarih,
        kalkisSaati: saat,
        koltukNo: bosKoltuk,
        yolcuAdi: 'Başka Yolcu',
        yolcuTelefon: '+90 535 000 00 00',
        ogrenciBileti: false,
        odemeYontemi: BiletOdemeYontemi.bankaKarti,
      );
      expect(cift, isNull);

      await Future<void>.delayed(const Duration(milliseconds: 50));
      final yeni = UlasimProvider();
      await yeni.yukle();
      expect(yeni.aktifBiletler.length, 1);
      expect(yeni.aktifBiletler.first.pnr, bilet.pnr);

      // İptal edince koltuk açılır ve Gümüş Kart'a iade yapılır
      final iadeOncesi = yeni.bakiye;
      expect(yeni.biletIptalEt(bilet.id), isTrue);
      expect(yeni.aktifBiletler, isEmpty);
      expect(yeni.doluKoltuklar(hat.id, tarih, saat), isNot(contains(bosKoltuk)));
      expect(yeni.bakiye, closeTo(iadeOncesi + hat.ogrenciUcret, 0.01));
    });

    test('Banka kartı ile bilet alma Gümüş Kart bakiyesini düşürmez', () {
      final provider = UlasimProvider();
      final hat = provider.sehirlerArasiHatBul('byb_gidis');
      const tarih = '2026-12-11';
      const saat = '10:00';
      final dolu = provider.doluKoltuklar(hat.id, tarih, saat);
      final bosKoltuk =
          List.generate(16, (i) => i + 1).firstWhere((k) => !dolu.contains(k));
      final ilkBakiye = provider.bakiye;

      final bilet = provider.biletSatinAl(
        hat: hat,
        tarihIso: tarih,
        kalkisSaati: saat,
        koltukNo: bosKoltuk,
        yolcuAdi: 'Elif Yılmaz',
        yolcuTelefon: '+90 535 029 29 29',
        ogrenciBileti: false,
        odemeYontemi: BiletOdemeYontemi.bankaKarti,
        bankaKartAciklama: 'TROY •••• 5566',
      );

      expect(bilet, isNotNull);
      expect(bilet!.ucret, hat.tamUcret);
      expect(bilet.odemeDetay, 'TROY •••• 5566');
      expect(provider.bakiye, ilkBakiye);
    });
  });

  group('Hesap, Misafir Modu, Transfer PIN ve 65+ Sade Mod', () {
    test('Yeni kayıtta otomatik kart oluşmaz; 65+ seçilince Sade Mod açılır, Öğrenci/Tam standart kalır', () async {
      final provider = UlasimProvider();

      // KVKK onaysız kayıt reddedilir
      final kvkkHata = await provider.kayitOl(
        ad: 'Mehmet Demir',
        eposta: 'mehmet@example.com',
        telefon: '+90 532 111 22 33',
        sifre: '123456',
        yolcuTipi: YolcuTipi.altmisBesUstu,
        kvkkOnayli: false,
      );
      expect(kvkkHata, isNotNull);

      // 65+ kaydı başarılı -> kart sayısı 0, Sade Mod aktif
      final hata = await provider.kayitOl(
        ad: 'Mehmet Demir',
        eposta: 'mehmet@example.com',
        telefon: '+90 532 111 22 33',
        sifre: '123456',
        yolcuTipi: YolcuTipi.altmisBesUstu,
        kvkkOnayli: true,
      );
      expect(hata, isNull);
      expect(provider.kayitliMi, isTrue);
      expect(provider.kartVarMi, isFalse);
      expect(provider.sadeModAktif, isTrue);

      // 65+ kullanıcı kendi fiziksel kartını tanıtınca ₺0,00 ücretsiz QR biniş yapar
      provider.yeniKartEkle(
        etiket: '65 Yaş+ Kartım',
        sonDortHane: '1960',
        ogrenciMi: false,
        ucretsizMi: true,
      );
      expect(provider.kartVarMi, isTrue);
      expect(provider.aktifKart.ucretsizMi, isTrue);
      expect(provider.dusukBakiyeMi, isFalse);
      expect(provider.qrBinisYap(provider.hatBul('h1')), isTrue);
      expect(provider.bakiye, 0.0);

      // Öğrenci kaydı -> Sade Mod kapalı (standart 5 sekme), kart sayısı 0
      final ogrHata = await provider.kayitOl(
        ad: 'Ali Kaya',
        eposta: 'ali@example.com',
        telefon: '+90 533 222 33 44',
        sifre: '123456',
        yolcuTipi: YolcuTipi.ogrenci,
        okul: 'Gümüşhane Üni',
        kvkkOnayli: true,
      );
      expect(ogrHata, isNull);
      expect(provider.sadeModAktif, isFalse);
      expect(provider.kartVarMi, isFalse);
    });

    test('Çoklu hesap arası veri izolasyonu, Misafir Modu, Transfer PIN ve Hesap Silme çalışır', () async {
      final provider = UlasimProvider();

      // Yeni hesap aç ve 4 haneli Transfer PIN belirle
      await provider.kayitOl(
        ad: 'Zeynep Ak',
        eposta: 'zeynep@example.com',
        telefon: '+90 534 333 44 55',
        sifre: 'sifre123',
        yolcuTipi: YolcuTipi.tam,
        kvkkOnayli: true,
      );
      expect(provider.transferPinBelirle('2929'), isTrue);
      expect(provider.transferPinBelirle('12'), isFalse);
      expect(provider.transferPinDogrula('2929'), isTrue);
      expect(provider.transferPinDogrula('0000'), isFalse);

      // Şifre değiştir
      expect(
        await provider.sifreDegistir(
          mevcutSifre: 'yanlis',
          yeniSifre: 'yeni1234',
        ),
        isNotNull,
      );
      expect(
        await provider.sifreDegistir(
          mevcutSifre: 'sifre123',
          yeniSifre: 'yeni1234',
        ),
        isNull,
      );

      // Misafir moda geç
      await provider.misafirGirisYap();
      expect(provider.misafirMi, isTrue);
      expect(provider.kayitliMi, isFalse);
      expect(provider.oturumAcikMi, isTrue);

      // Zeynep hesabına yeni şifreyle geri dön
      await provider.cikisYap();
      expect(provider.oturumAcikMi, isFalse);
      expect(
        await provider.girisYap(
          eposta: 'zeynep@example.com',
          sifre: 'yeni1234',
        ),
        isNull,
      );
      expect(provider.kullaniciAdi, 'Zeynep Ak');

      // Hesabı silince oturum kapanır ve aynı e-posta ile tekrar girilemez
      await provider.hesabiSil();
      expect(provider.oturumAcikMi, isFalse);
      expect(
        await provider.girisYap(
          eposta: 'zeynep@example.com',
          sifre: 'yeni1234',
        ),
        isNotNull,
      );
    });
  });
}
