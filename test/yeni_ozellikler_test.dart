import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gumushane_ulasim/models/models.dart';
import 'package:gumushane_ulasim/screens/ana_ekran.dart';
import 'package:gumushane_ulasim/screens/profil_ekrani.dart';
import 'package:gumushane_ulasim/services/hava_servisi.dart';
import 'package:gumushane_ulasim/services/ulasim_provider.dart';
import 'package:gumushane_ulasim/widgets/ortak.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('A1: Gerçek sefer saatli canlı takip', () {
    test('Gündüz aktif sefer saatinde yolda araç ve geçerli ilerleme döner', () {
      final provider = UlasimProvider();
      final h1 = provider.hatBul('h1');
      final parca = h1.seferSaatleri.first.split(':');
      final aktifZaman = DateTime(
        2026,
        12,
        21,
        int.parse(parca[0]),
        int.parse(parca[1]),
      ).add(const Duration(minutes: 5));

      final araclar = provider.aktifSeferAraclari(h1, aktifZaman);
      expect(araclar, isNotEmpty);
      expect(araclar.first.ilerleme, greaterThanOrEqualTo(0.0));
      expect(araclar.first.ilerleme, lessThan(1.0));
      expect(araclar.first.simulasyonMu, isFalse);
    });

    test('Sefer dışı saatlerde boş liste ve sonraki kalkış bilgisi döner', () {
      final provider = UlasimProvider();
      final h1 = provider.hatBul('h1');

      final gece = DateTime(2026, 12, 21, 2, 30);
      expect(provider.aktifSeferAraclari(h1, gece), isEmpty);
      expect(
        provider.sonrakiKalkisBilgisi(h1, gece),
        contains('Sonraki sefer'),
      );

      final gunSonu = DateTime(2026, 12, 21, 23, 55);
      expect(provider.aktifSeferAraclari(h1, gunSonu), isEmpty);
      expect(
        provider.sonrakiKalkisBilgisi(h1, gunSonu),
        contains('İlk sefer yarın'),
      );
    });
  });

  group('A2: Gelişmiş yol tarifi (tekilleştirme, 65+ ücretsiz, aktarma ücreti)', () {
    test('Aktarmalı rotalar aynı hat çifti için tekilleştirilir', () {
      final provider = UlasimProvider();
      final rotalar = provider.rotaBul('toki2', 'universite');
      expect(rotalar, isNotEmpty);

      final ciftler = <String>{};
      for (final r in rotalar) {
        if (r.aktarmali) {
          final anahtar = '${r.adimlar[0].hat.id}->${r.adimlar[1].hat.id}';
          expect(ciftler.add(anahtar), isTrue);
        }
      }
    });

    test('65+ ücretsiz kartta toplam ücret her zaman 0 TL olur', () {
      final provider = UlasimProvider();
      final rotalar = provider.rotaBul('toki2', 'universite');
      expect(rotalar.first.toplamUcret(ucretsiz: true), 0.0);
    });

    test('Aktarmalı rotada 2. adım indirimli aktarma ücretiyle hesaplanır', () {
      final provider = UlasimProvider();
      final aktarmali =
          provider.rotaBul('toki2', 'universite').firstWhere((r) => r.aktarmali);

      expect(
        aktarmali.toplamUcret(
          ogrenci: true,
          ogrenciUcret: 25.0,
          ogrenciAktarmaUcret: 12.5,
        ),
        37.5,
      );
      expect(
        aktarmali.toplamUcret(
          ogrenci: false,
          tamUcret: 30.0,
          tamAktarmaUcret: 15.0,
        ),
        45.0,
      );
    });
  });

  group('B3: 60 dakika aktarma indirimi (%50 — Tam ₺15 / Öğrenci ₺12,50)', () {
    test('Öğrenci kartıyla farklı hatta geçişte ₺12,50 düşer ve hak sıfırlanır', () {
      final provider = UlasimProvider();
      final h1 = provider.hatBul('h1');
      final b1 = provider.hatBul('b1');
      final baslangic = provider.bakiye;

      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.bakiye, closeTo(baslangic - 25.0, 0.001));
      expect(provider.aktarmaKalanDakika(), greaterThan(0));
      expect(provider.aktarmaGecerliMi(b1), isTrue);
      expect(provider.qrBinisUcretiHesapla(b1), 12.5);

      expect(provider.qrBinisYap(b1), isTrue);
      expect(provider.bakiye, closeTo(baslangic - 37.5, 0.001));
      expect(provider.aktarmaKalanDakika(), 0);
    });

    test('Aynı hatta tekrar binişte aktarma indirimi uygulanmaz', () {
      final provider = UlasimProvider();
      final h1 = provider.hatBul('h1');

      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.ayniHatAktarmaEngeliMi(h1), isTrue);
      expect(provider.aktarmaGecerliMi(h1), isFalse);
      expect(provider.qrBinisUcretiHesapla(h1), 25.0);
    });

    test('Tam kartla farklı hatta aktarmada ₺15,00 uygulanır', () {
      final provider = UlasimProvider();
      provider.kartTipiDegistir(false);
      provider.bakiyeYukle(100.0);
      final h1 = provider.hatBul('h1');
      final b1 = provider.hatBul('b1');
      final baslangic = provider.bakiye;

      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.bakiye, closeTo(baslangic - 30.0, 0.001));
      expect(provider.qrBinisUcretiHesapla(b1), 15.0);
      expect(provider.qrBinisYap(b1), isTrue);
      expect(provider.bakiye, closeTo(baslangic - 45.0, 0.001));
    });

    test('Aktarma süresi SharedPreferences ile kalıcıdır', () async {
      final p1 = UlasimProvider();
      expect(p1.qrBinisYap(p1.hatBul('h1')), isTrue);
      expect(p1.aktarmaKalanDakika(), greaterThan(0));
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final p2 = UlasimProvider();
      await p2.yukle();
      expect(p2.aktarmaKalanDakika(), greaterThan(0));
      expect(p2.sonBinisHatKodu, 'H1');
    });
  });

  group('B2: Çevrimdışı mod, 3 biniş limiti, kuyruk ve hava önbelleği', () {
    test('Çevrimdışı mod açıldığında kalan QR biniş hakkı 3 olur', () async {
      final provider = UlasimProvider();
      await provider.cevrimdisiSimulasyonDegistir(true);
      expect(provider.cevrimdisiMi, isTrue);
      expect(provider.kalanCevrimdisiBinisHakki, 3);
    });

    test('Çevrimdışıyken en fazla 3 QR biniş yapılır, 4. biniş engellenir', () async {
      final provider = UlasimProvider();
      provider.bakiyeYukle(200.0);
      await provider.cevrimdisiSimulasyonDegistir(true);
      final h1 = provider.hatBul('h1');

      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.qrBinisYap(h1), isTrue);
      expect(provider.bekleyenCevrimdisiBinisSayisi, 3);
      expect(provider.kalanCevrimdisiBinisHakki, 0);

      expect(provider.qrBinisYap(h1), isFalse);
      expect(
        provider.sonBinisHataMesajiTuket(),
        contains('Çevrimdışı en fazla 3'),
      );
    });

    test('Çevrimdışı geri bildirim kuyruğa girer ve çevrimiçi olunca senkronize edilir', () async {
      final provider = UlasimProvider();
      await provider.cevrimdisiSimulasyonDegistir(true);

      provider.geriBildirimEkle(
        kategori: 'Öneri',
        hatKodu: 'H1',
        mesaj: 'Zigana tüneli öncesi test bildirimi',
      );
      expect(provider.bekleyenIslemler.length, 1);

      final senkronSayisi = await provider.cevrimdisiSimulasyonDegistir(false);
      expect(senkronSayisi, 1);
      expect(provider.bekleyenIslemler, isEmpty);
    });

    test('GumusHavaDurumu JSON ve onbellekten dönüşümleri veriyi korur', () {
      final zaman = DateTime(2026, 12, 21, 14, 30);
      final orijinal = GumusHavaDurumu(
        sicaklik: -1.5,
        hissedilen: -4.0,
        wmoKodu: 71,
        ruzgarKmh: 12.0,
        canliVeri: true,
        olcumZamani: zaman,
      );

      final cozulen = GumusHavaDurumu.fromJson(orijinal.toJson());
      expect(cozulen.sicaklik, -1.5);
      expect(cozulen.wmoKodu, 71);
      expect(cozulen.olcumZamani, zaman);
      expect(cozulen.canliVeri, isFalse);
      expect(orijinal.onbellekten().canliVeri, isFalse);
    });
  });

  group('B1: Belediye yönetici paneli', () {
    test('Hatalı yönetici şifresi reddedilir, doğru giriş kalıcıdır', () async {
      final p1 = UlasimProvider();
      await p1.yukle();

      final hata = await p1.yoneticiGirisYap(
        eposta: UlasimProvider.adminEposta,
        sifre: 'yanlis',
      );
      expect(hata, isNotNull);
      expect(p1.yoneticiMi, isFalse);

      final basari = await p1.girisYap(
        eposta: UlasimProvider.adminEposta,
        sifre: UlasimProvider.adminSifre,
      );
      expect(basari, isNull);
      expect(p1.yoneticiMi, isTrue);

      final p2 = UlasimProvider();
      await p2.yukle();
      expect(p2.yoneticiMi, isTrue);
    });

    test('Duyuru yayınlama ve silme SharedPreferences ile kalıcıdır', () async {
      final p1 = UlasimProvider();
      await p1.yukle();
      final ilkSayi = p1.duyurular.length;

      p1.duyuruYayinla(
        baslik: 'Buzlanma Test Duyurusu',
        icerik: 'Rampalarda dikkatli olunuz.',
        onemli: true,
      );
      expect(p1.duyurular.length, ilkSayi + 1);
      expect(p1.duyurular.first.baslik, 'Buzlanma Test Duyurusu');
      expect(p1.duyurular.first.onemli, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final p2 = UlasimProvider();
      await p2.yukle();
      expect(p2.duyurular.first.baslik, 'Buzlanma Test Duyurusu');

      p2.duyuruSil(0);
      expect(p2.duyurular.length, ilkSayi);
    });

    test('Canlı tarife güncellemesi QR biniş ücretine anında yansır ve kalıcıdır', () async {
      final p1 = UlasimProvider();
      await p1.yukle();

      p1.tarifeGuncelle(
        tam: 35.0,
        ogrenci: 28.0,
        kisaMesafe: 22.0,
        tamAktarma: 17.5,
        ogrenciAktarma: 14.0,
      );
      expect(p1.tekBinisUcreti, 28.0);
      expect(p1.qrBinisUcretiHesapla(p1.hatBul('h1')), 28.0);
      expect(p1.qrBinisUcretiHesapla(p1.hatBul('h1'), kisaMesafe: true), 22.0);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final p2 = UlasimProvider();
      await p2.yukle();
      expect(p2.tamUcret, 35.0);
      expect(p2.ogrenciAktarmaUcret, 14.0);
    });

    test('Demo öğrenci vize başvurusu onaylanınca vize bitiş tarihi 1 yıl uzar', () async {
      final provider = UlasimProvider();
      final eskiYil = provider.vizeBitisTarihi.year;

      provider.vizeBasvurusuKarar('vz_1', onayla: true);
      final vz1 = provider.vizeBasvurulari.firstWhere((b) => b.id == 'vz_1');
      expect(vz1.durum, BasvuruDurumu.onaylandi);
      expect(provider.vizeBitisTarihi.year, eskiYil + 1);
    });
  });

  group('Profil ekranı yolcu tipine göre görünürlük', () {
    testWidgets('Tam hesapta Öğrenci Vize kartı gizlenir, öğrenci hesapta görünür', (tester) async {
      final tamProvider = UlasimProvider();
      await tamProvider.kayitOl(
        ad: 'Ahmet Kaya',
        eposta: 'ahmet.tam@ornek.com',
        telefon: '05351234567',
        sifre: '123456',
        yolcuTipi: YolcuTipi.tam,
        kvkkOnayli: true,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: tamProvider,
          child: const MaterialApp(
            home: ProfilEkrani(sekmeModu: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Öğrenci Vize Durumu'), findsNothing);
      expect(find.text('Öğrenci Vizesini Yenile'), findsNothing);
      expect(find.text('Bu Ay Harcama'), findsOneWidget);

      final ogrProvider = UlasimProvider();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: ogrProvider,
          child: const MaterialApp(
            home: ProfilEkrani(sekmeModu: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Öğrenci Vize Durumu'), findsOneWidget);
      expect(find.text('Öğrenci Vizesini Yenile'), findsOneWidget);
    });
  });

  group('Dokunma basma efekti (GumusBasmaEfekti)', () {
    testWidgets('Basılıyken hafif içeri çöker, bırakılınca 1.0 olur ve onTap çalışır', (tester) async {
      var tiklandi = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GumusBasmaEfekti(
                basiliOlcek: 0.96,
                onTap: () => tiklandi = true,
                child: const SizedBox(width: 120, height: 48, child: Text('Test')),
              ),
            ),
          ),
        ),
      );

      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);

      final gesture = await tester.startGesture(tester.getCenter(find.text('Test')));
      await tester.pump();
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 0.96);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);
      expect(tiklandi, isTrue);
    });
  });

  group('Alt menü sıralaması ve orta Ana sayfa butonu', () {
    testWidgets('Sıralama Hatlar · Yol tarifi · Ana sayfa · Cüzdan · Profil ve başlangıç index 2', (tester) async {
      final provider = UlasimProvider();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(
            home: AnaEkran(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final indexedStack =
          tester.widget<IndexedStack>(find.byType(IndexedStack));
      expect(indexedStack.index, 2);

      final altMenuFinder = find.byWidget(
        tester.widget<Scaffold>(find.byType(Scaffold).first).bottomNavigationBar!,
      );
      final hatlarX = tester
          .getCenter(find.descendant(of: altMenuFinder, matching: find.text('Hatlar')))
          .dx;
      final yolTarifiX = tester
          .getCenter(find.descendant(of: altMenuFinder, matching: find.text('Yol tarifi')))
          .dx;
      final anaSayfaX = tester
          .getCenter(find.descendant(of: altMenuFinder, matching: find.text('Ana sayfa')))
          .dx;
      final cuzdanX = tester
          .getCenter(find.descendant(of: altMenuFinder, matching: find.text('Cüzdan')))
          .dx;
      final profilX = tester
          .getCenter(find.descendant(of: altMenuFinder, matching: find.text('Profil')))
          .dx;

      expect(hatlarX < yolTarifiX, isTrue);
      expect(yolTarifiX < anaSayfaX, isTrue);
      expect(anaSayfaX < cuzdanX, isTrue);
      expect(cuzdanX < profilX, isTrue);
    });
  });
}
