import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/ornek_veri.dart';
import '../models/models.dart';
import 'bildirim_servisi.dart';
import 'baglanti_servisi.dart';
import 'hava_servisi.dart';
import 'hesap_servisi.dart';

part 'provider/hesap_yonetimi.dart';
part 'provider/cuzdan_yonetimi.dart';
part 'provider/sefer_rota_yonetimi.dart';
part 'provider/sehirler_arasi_yonetimi.dart';
part 'provider/cevrimdisi_yonetimi.dart';
part 'provider/yonetici_yonetimi.dart';

/// 29 Gümüş Kart uygulamasının merkezi durum yöneticisi.
///
/// Sorumluluklar `lib/services/provider/` altındaki modüllere ayrılmıştır:
/// - `hesap_yonetimi.dart` (kimlik doğrulama, misafir, 4 haneli PIN, 65+ modu)
/// - `cuzdan_yonetimi.dart` (çoklu kart, bakiye yükleme, QR biniş, aktarma, transfer)
/// - `sefer_rota_yonetimi.dart` (alarmlar, favoriler, tarifeler, rota & canlı araç)
/// - `sehirler_arasi_yonetimi.dart` (Trabzon & Bayburt minibüs biletleme)
/// - `cevrimdisi_yonetimi.dart` (çevrimdışı mod & bekleyen işlem kuyruğu)
/// - `yonetici_yonetimi.dart` (belediye paneli: duyuru, tarife, vize onay)
class UlasimProvider extends ChangeNotifier {
  static const Distance _mesafe = Distance();
  static const int maxCevrimdisiBinis = 3;
  static const String adminEposta = 'admin@gumushane.bel.tr';
  static const String adminSifre = 'admin29';

  static DateTime _saatToDateTime(String saat, DateTime gun) {
    final p = saat.split(':');
    return DateTime(
      gun.year,
      gun.month,
      gun.day,
      int.parse(p[0]),
      int.parse(p[1]),
    );
  }

  /// Extension part dosyalarından `@protected` `notifyListeners` çağırmak için.
  void _bildir() => notifyListeners();

  final List<Durak> duraklar = ornekDuraklar;
  final List<Hat> hatlar = ornekHatlar;
  final List<Duyuru> _duyurular = List.of(ornekDuyurular);
  final List<DolumNoktasi> dolumNoktalari = ornekDolumNoktalari;
  final List<OzelMahalleServisi> mahalleServisleri = ozelMahalleServisleri;
  final List<SehirlerArasiHat> sehirlerArasiHatlar = ornekSehirlerArasiHatlar;
  final List<SehirlerArasiBilet> _biletler = [];

  List<Duyuru> get duyurular => List.unmodifiable(_duyurular);

  // Dinamik şehir içi tarifeler (B3 aktarma + B1 yönetici panelinden güncellenebilir)
  double _tamUcret = 30.0;
  double _ogrenciUcret = 25.0;
  double _kisaMesafeUcret = 20.0;
  double _tamAktarmaUcret = 15.0;
  double _ogrenciAktarmaUcret = 12.50;

  // 60 dk aktarma hakkı takibi (hesap bazlı kalıcı)
  DateTime? _sonBinisZamani;
  String? _sonBinisHatId;
  String? _sonBinisKartId;
  String? _sonBinisHataMesaji;

  // Çevrimdışı mod ve bekleyen işlemler kuyruğu (B2)
  bool _gercekCevrimdisi = false;
  bool _cevrimdisiSimulasyon = false;
  final List<BekleyenIslem> _bekleyenIslemler = [];

  // Belediye yönetici paneli başvuruları (B1)
  final List<VizeBasvurusu> _vizeBasvurulari = [
    VizeBasvurusu(
      id: 'vz_1',
      kullaniciUid: YerelHesapServisi.demoUid,
      kullaniciAdi: 'Elif Yılmaz',
      eposta: YerelHesapServisi.demoEposta,
      yolcuTipi: YolcuTipi.ogrenci,
      belgeBilgisi: 'Gümüşhane Üni. 2026-2027 Öğrenci Belgesi (PDF)',
      durum: BasvuruDurumu.beklemede,
      basvuruTarihi: DateTime(2026, 12, 18, 14, 20),
    ),
    VizeBasvurusu(
      id: 'vz_2',
      kullaniciUid: 'usr_demo_65',
      kullaniciAdi: 'Mehmet Demir',
      eposta: 'mehmet.demir@ornek.com',
      yolcuTipi: YolcuTipi.altmisBesUstu,
      belgeBilgisi: 'e-Devlet Kimlik Yaş Doğrulaması (67 yaş)',
      durum: BasvuruDurumu.beklemede,
      basvuruTarihi: DateTime(2026, 12, 19, 10, 05),
    ),
    VizeBasvurusu(
      id: 'vz_3',
      kullaniciUid: 'usr_demo_ogr2',
      kullaniciAdi: 'Zeynep Kaya',
      eposta: 'zeynep.kaya@gumushane.edu.tr',
      yolcuTipi: YolcuTipi.ogrenci,
      belgeBilgisi: 'Sağlık Bilimleri Fak. Aktif Öğrenci Belgesi',
      durum: BasvuruDurumu.onaylandi,
      basvuruTarihi: DateTime(2026, 12, 15, 09, 40),
    ),
  ];

  GumusHavaDurumu? _havaDurumu;
  bool _havaYukleniyor = false;

  GumusHavaDurumu? get havaDurumu => _havaDurumu;
  bool get havaYukleniyor => _havaYukleniyor;

  Future<void> havaDurumuYenile() async {
    if (_havaYukleniyor) return;
    _havaYukleniyor = true;
    notifyListeners();
    try {
      final sonuc = await HavaServisi.gumushaneHavaGetir(
        cevrimdisiZorla: _cevrimdisiSimulasyon,
      );
      _havaDurumu = sonuc;
      if (!_cevrimdisiSimulasyon) {
        _gercekCevrimdisi = !sonuc.canliVeri && sonuc.olcumZamani == null
            ? _gercekCevrimdisi
            : !sonuc.canliVeri;
      }
    } finally {
      _havaYukleniyor = false;
      notifyListeners();
    }
  }

  final Set<String> _favoriHatlar = {};
  final Set<String> _favoriDuraklar = {'ataturk'};

  String _kullaniciAdi = 'Elif';
  String _kullaniciTelefon = '+90 535 029 29 29';
  String _kullaniciEposta = 'elif@gumushane.edu.tr';
  String _ogrenciOkul = 'Gümüşhane Üniversitesi · Mühendislik Fak.';
  DateTime _vizeBitisTarihi = DateTime(2027, 6, 30);
  bool _bildirimlerAcik = true;
  ThemeMode _temaModu = ThemeMode.light;

  OturumDurumu _oturumDurumu = OturumDurumu.kayitli;
  String? _aktifHesapUid = YerelHesapServisi.demoUid;
  YolcuTipi _yolcuTipi = YolcuTipi.ogrenci;
  bool _sadeModAktif = false;
  String? _transferPinHash;
  final List<YerelHesap> _hesaplar = [YerelHesapServisi.demoHesapOlustur()];

  LatLng _kullaniciKonumu = gumushaneMerkez;
  bool _gercekKonumKullaniliyor = false;

  // Çoklu Gümüş Kart listesi ve seçili kart indeksi
  final List<GumusKartModel> _kartlar = [
    const GumusKartModel(
      id: 'k1',
      etiket: 'Kişisel Kartım',
      kartNo: '2900 •••• 0429',
      ogrenciMi: true,
      bakiye: 84.50,
    ),
  ];
  int _aktifKartIndex = 0;

  // Kayıtlı banka/kredi kartları ve otomatik dolum talimatı
  final List<KayitliBankaKarti> _bankaKartlari = [];
  bool _otomatikDolumAktif = false;
  double _otomatikDolumEsik = 30.0;
  double _otomatikDolumTutar = 100.0;
  String? _otomatikDolumBankaKartId;
  double? _sonOtomatikDolumTutari;

  // Aktif durak / sefer alarmları
  final List<SeferAlarmi> _alarmlar = [
    const SeferAlarmi(
      id: 'a1',
      tip: AlarmTipi.seferYaklasma,
      durakId: 'ataturk',
      hatId: 'h1',
      kacDkOnce: 5,
      aktif: true,
    ),
  ];

  final List<CuzdanIslem> _islemler = [
    CuzdanIslem(
      kartId: 'k1',
      baslik: 'H1 · Sarıköprü – Bağlarbaşı Üniversite',
      altBaslik: 'Atatürk Caddesi (Belediye Önü) · Öğrenci',
      tutar: -25.00,
      tur: IslemTuru.binis,
      tarih: DateTime(2026, 12, 5, 08, 45),
    ),
    CuzdanIslem(
      kartId: 'k1',
      baslik: 'Online Bakiye Yükleme',
      altBaslik: 'Banka / Kredi Kartı ile',
      tutar: 150.00,
      tur: IslemTuru.yukleme,
      tarih: DateTime(2026, 12, 4, 19, 20),
    ),
    CuzdanIslem(
      kartId: 'k1',
      baslik: 'B1 · Merkez – Yeni Hastane – Sema Doğan',
      altBaslik: '15 Temmuz Zafer Meydanı · Öğrenci',
      tutar: -25.00,
      tur: IslemTuru.binis,
      tarih: DateTime(2026, 12, 4, 14, 10),
    ),
    CuzdanIslem(
      kartId: 'k1',
      baslik: 'D2 · Tanjant – 2. Etap TOKİ – Hasanbey',
      altBaslik: 'Sarıköprü Durağı · Öğrenci',
      tutar: -25.00,
      tur: IslemTuru.binis,
      tarih: DateTime(2026, 12, 3, 17, 15),
    ),
  ];

  final List<GeriBildirimKaydi> _geriBildirimler = [];

  // Getters
  String get kullaniciAdi => _kullaniciAdi;
  String get kullaniciTelefon => _kullaniciTelefon;
  String get kullaniciEposta => _kullaniciEposta;
  String get ogrenciOkul => _ogrenciOkul;
  DateTime get vizeBitisTarihi => _vizeBitisTarihi;
  bool get bildirimlerAcik => _bildirimlerAcik;
  ThemeMode get temaModu => _temaModu;
  bool get karanlikModAktif => _temaModu == ThemeMode.dark;

  OturumDurumu get oturumDurumu => _oturumDurumu;
  String? get aktifHesapUid => _aktifHesapUid;
  YolcuTipi get yolcuTipi => _yolcuTipi;
  bool get sadeModAktif => _sadeModAktif;
  bool get misafirMi => _oturumDurumu == OturumDurumu.misafir;
  bool get kayitliMi => _oturumDurumu == OturumDurumu.kayitli;
  bool get yoneticiMi => _oturumDurumu == OturumDurumu.yonetici;
  bool get oturumAcikMi => _oturumDurumu != OturumDurumu.cikisYapildi;

  double get tamUcret => _tamUcret;
  double get ogrenciUcret => _ogrenciUcret;
  double get kisaMesafeUcret => _kisaMesafeUcret;
  double get tamAktarmaUcret => _tamAktarmaUcret;
  double get ogrenciAktarmaUcret => _ogrenciAktarmaUcret;

  bool get cevrimdisiMi => _gercekCevrimdisi || _cevrimdisiSimulasyon;
  bool get cevrimdisiSimulasyon => _cevrimdisiSimulasyon;
  List<BekleyenIslem> get bekleyenIslemler =>
      List.unmodifiable(_bekleyenIslemler);
  int get bekleyenCevrimdisiBinisSayisi =>
      _bekleyenIslemler.where((i) => i.tur == 'qrBinis').length;
  int get kalanCevrimdisiBinisHakki =>
      (maxCevrimdisiBinis - bekleyenCevrimdisiBinisSayisi)
          .clamp(0, maxCevrimdisiBinis);

  List<VizeBasvurusu> get vizeBasvurulari =>
      List.unmodifiable(_vizeBasvurulari);
  int get bekleyenBasvuruSayisi => _vizeBasvurulari
      .where((b) => b.durum == BasvuruDurumu.beklemede)
      .length;

  /// Son QR biniş denemesinde oluşan özel hata mesajını bir kez döndürür.
  String? sonBinisHataMesajiTuket() {
    final m = _sonBinisHataMesaji;
    _sonBinisHataMesaji = null;
    return m;
  }
  bool get transferPinAktif =>
      _transferPinHash != null && _transferPinHash!.isNotEmpty;
  List<YerelHesap> get hesaplar => List.unmodifiable(_hesaplar);

  List<GumusKartModel> get kartlar => List.unmodifiable(_kartlar);
  bool get kartVarMi => _kartlar.isNotEmpty;
  int get aktifKartIndex => _kartlar.isEmpty
      ? 0
      : _aktifKartIndex.clamp(0, _kartlar.length - 1);
  GumusKartModel? get aktifKartOrNull =>
      _kartlar.isEmpty ? null : _kartlar[aktifKartIndex];
  GumusKartModel get aktifKart => _kartlar[aktifKartIndex];

  double get bakiye => aktifKartOrNull?.bakiye ?? 0.0;
  bool get ogrenciKarti => aktifKartOrNull?.ogrenciMi ?? true;
  double get tekBinisUcreti {
    if (aktifKartOrNull?.ucretsizMi ?? false) return 0.0;
    return ogrenciKarti ? _ogrenciUcret : _tamUcret;
  }

  bool get dusukBakiyeMi =>
      kartVarMi &&
      !(aktifKartOrNull?.ucretsizMi ?? false) &&
      bakiye < tekBinisUcreti;

  List<KayitliBankaKarti> get bankaKartlari =>
      List.unmodifiable(_bankaKartlari);
  bool get otomatikDolumAktif => _otomatikDolumAktif;
  double get otomatikDolumEsik => _otomatikDolumEsik;
  double get otomatikDolumTutar => _otomatikDolumTutar;
  String? get otomatikDolumBankaKartId => _otomatikDolumBankaKartId;

  KayitliBankaKarti? get otomatikDolumBankaKarti {
    if (_otomatikDolumBankaKartId == null) return null;
    for (final b in _bankaKartlari) {
      if (b.id == _otomatikDolumBankaKartId) return b;
    }
    return null;
  }

  /// Son biniş veya transferde otomatik dolum tetiklendiyse tutarı bir kez döndürür.
  double? sonOtomatikDolumTutariTuket() {
    final t = _sonOtomatikDolumTutari;
    _sonOtomatikDolumTutari = null;
    return t;
  }

  LatLng get kullaniciKonumu => _kullaniciKonumu;
  bool get gercekKonumKullaniliyor => _gercekKonumKullaniliyor;
  List<CuzdanIslem> get islemler => List.unmodifiable(_islemler);
  List<SeferAlarmi> get alarmlar => List.unmodifiable(_alarmlar);
  List<SeferAlarmi> get aktifAlarmlar =>
      _alarmlar.where((a) => a.aktif).toList();
  List<GeriBildirimKaydi> get geriBildirimler =>
      List.unmodifiable(_geriBildirimler);
  List<SehirlerArasiBilet> get biletler => List.unmodifiable(_biletler);
  List<SehirlerArasiBilet> get aktifBiletler =>
      _biletler.where((b) => b.durum == BiletDurumu.aktif).toList();

  SehirlerArasiHat sehirlerArasiHatBul(String id) =>
      sehirlerArasiHatlar.firstWhere((h) => h.id == id);

  // ---------------------------------------------------------------------------
  // Aylık Harcama & Tasarruf İstatistikleri
  // ---------------------------------------------------------------------------

  int get aylikBinisSayisi =>
      _islemler.where((i) => i.tur == IslemTuru.binis).length;

  double get aylikToplamHarcama => _islemler
      .where((i) => i.tutar < 0)
      .fold(0.0, (toplam, i) => toplam + i.tutar.abs());

  double get aylikToplamYukleme => _islemler
      .where((i) => i.tutar > 0)
      .fold(0.0, (toplam, i) => toplam + i.tutar);

  /// Öğrenci kartıyla yapılan binişlerden elde edilen indirim kazancı (Tam 30 - Öğrenci 25 = 5 TL).
  double get ogrenciTasarrufTutari => aylikBinisSayisi * 5.00;

  // ---------------------------------------------------------------------------
  // Kalıcı depolama (SharedPreferences)
  // ---------------------------------------------------------------------------

  String _k(String anahtar) {
    if (_aktifHesapUid == null ||
        _aktifHesapUid == YerelHesapServisi.demoUid) {
      return anahtar;
    }
    return '${_aktifHesapUid}_$anahtar';
  }

  Future<void> _hesapVerisiniYukle(SharedPreferences prefs) async {
    final kartJsonList = prefs.getStringList(_k('gumusKartlar'));
    if (kartJsonList != null) {
      _kartlar
        ..clear()
        ..addAll(
          kartJsonList.map((s) {
            final m = jsonDecode(s) as Map<String, dynamic>;
            return GumusKartModel(
              id: m['id'] as String,
              etiket: m['etiket'] as String,
              kartNo: m['kartNo'] as String,
              ogrenciMi: m['ogrenciMi'] as bool,
              ucretsizMi: (m['ucretsizMi'] as bool?) ?? false,
              bakiye: (m['bakiye'] as num).toDouble(),
            );
          }),
        );
    } else if (_aktifHesapUid == YerelHesapServisi.demoUid) {
      _kartlar
        ..clear()
        ..add(
          const GumusKartModel(
            id: 'k1',
            etiket: 'Kişisel Kartım',
            kartNo: '2900 •••• 0429',
            ogrenciMi: true,
            bakiye: 84.50,
          ),
        );
      final eskiBakiye = prefs.getDouble('bakiye');
      final eskiOgrenci = prefs.getBool('ogrenciKarti');
      if (eskiBakiye != null || eskiOgrenci != null) {
        _kartlar[0] = _kartlar[0].kopyala(
          bakiye: eskiBakiye,
          ogrenciMi: eskiOgrenci,
        );
      }
    } else {
      _kartlar.clear();
    }

    _aktifKartIndex = _kartlar.isEmpty
        ? 0
        : (prefs.getInt(_k('aktifKartIndex')) ?? 0).clamp(
            0,
            _kartlar.length - 1,
          );

    final bankaJsonList = prefs.getStringList(_k('kayitliBankaKartlari'));
    _bankaKartlari.clear();
    if (bankaJsonList != null) {
      _bankaKartlari.addAll(
        bankaJsonList.map(
          (s) => KayitliBankaKarti.fromJson(
            jsonDecode(s) as Map<String, dynamic>,
          ),
        ),
      );
    }
    _otomatikDolumAktif = prefs.getBool(_k('otomatikDolumAktif')) ?? false;
    _otomatikDolumEsik = prefs.getDouble(_k('otomatikDolumEsik')) ?? 30.0;
    _otomatikDolumTutar = prefs.getDouble(_k('otomatikDolumTutar')) ?? 100.0;
    _otomatikDolumBankaKartId = prefs.getString(_k('otomatikDolumBankaKartId'));
    if (_otomatikDolumAktif && otomatikDolumBankaKarti == null) {
      _otomatikDolumAktif = false;
    }

    final biletJsonList = prefs.getStringList(_k('sehirlerArasiBiletler'));
    _biletler.clear();
    if (biletJsonList != null) {
      _biletler.addAll(
        biletJsonList.map(
          (s) => SehirlerArasiBilet.fromJson(
            jsonDecode(s) as Map<String, dynamic>,
          ),
        ),
      );
    }

    final sonBinisStr = prefs.getString(_k('sonBinisZamani'));
    _sonBinisZamani =
        sonBinisStr != null ? DateTime.tryParse(sonBinisStr) : null;
    _sonBinisHatId = prefs.getString(_k('sonBinisHatId'));
    _sonBinisKartId = prefs.getString(_k('sonBinisKartId'));
  }

  Future<void> yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final yuklenenHesaplar = await YerelHesapServisi.hesaplariYukle();
    _hesaplar
      ..clear()
      ..addAll(yuklenenHesaplar);

    final kayitliDuraklar = prefs.getStringList('favoriDuraklar');
    if (kayitliDuraklar != null) {
      _favoriDuraklar
        ..clear()
        ..addAll(kayitliDuraklar);
    }
    _favoriHatlar.addAll(prefs.getStringList('favoriHatlar') ?? []);
    _bildirimlerAcik = prefs.getBool('bildirimlerAcik') ?? true;
    _tamUcret = prefs.getDouble('tarifeTam') ?? 30.0;
    _ogrenciUcret = prefs.getDouble('tarifeOgrenci') ?? 25.0;
    _kisaMesafeUcret = prefs.getDouble('tarifeKisaMesafe') ?? 20.0;
    _tamAktarmaUcret = prefs.getDouble('tarifeTamAktarma') ?? 15.0;
    _ogrenciAktarmaUcret = prefs.getDouble('tarifeOgrenciAktarma') ?? 12.50;
    _cevrimdisiSimulasyon = prefs.getBool('cevrimdisiSimulasyon') ?? false;

    final ozelDuyuruJson = prefs.getStringList('ozelDuyurular');
    if (ozelDuyuruJson != null) {
      _duyurular
        ..clear()
        ..addAll(
          ozelDuyuruJson.map(
            (s) => Duyuru.fromJson(jsonDecode(s) as Map<String, dynamic>),
          ),
        );
    }

    final basvuruJson = prefs.getStringList('vizeBasvurulari');
    if (basvuruJson != null) {
      _vizeBasvurulari
        ..clear()
        ..addAll(
          basvuruJson.map(
            (s) =>
                VizeBasvurusu.fromJson(jsonDecode(s) as Map<String, dynamic>),
          ),
        );
    }

    final bekleyenJson = prefs.getStringList('bekleyenIslemler');
    if (bekleyenJson != null) {
      _bekleyenIslemler
        ..clear()
        ..addAll(
          bekleyenJson.map(
            (s) =>
                BekleyenIslem.fromJson(jsonDecode(s) as Map<String, dynamic>),
          ),
        );
    }

    final kayitliTema = prefs.getString('temaModu');
    if (kayitliTema != null) {
      _temaModu = ThemeMode.values.firstWhere(
        (m) => m.name == kayitliTema,
        orElse: () => ThemeMode.light,
      );
    }

    final kayitliOturum = prefs.getString('aktifOturumDurumu');
    final eskiVeriVarMi = prefs.getStringList('gumusKartlar') != null ||
        kayitliTema != null ||
        prefs.getString('vizeBitisTarihi') != null;

    if (kayitliOturum == null && !eskiVeriVarMi) {
      _oturumDurumu = OturumDurumu.cikisYapildi;
      _aktifHesapUid = null;
      notifyListeners();
      return;
    }

    _oturumDurumu = kayitliOturum == null
        ? OturumDurumu.kayitli
        : OturumDurumu.values.firstWhere(
            (o) => o.name == kayitliOturum,
            orElse: () => OturumDurumu.cikisYapildi,
          );

    if (_oturumDurumu == OturumDurumu.misafir) {
      _aktifHesapUid = null;
      _kullaniciAdi = 'Misafir';
      _sadeModAktif = false;
      notifyListeners();
      return;
    }

    if (_oturumDurumu == OturumDurumu.yonetici) {
      _aktifHesapUid = null;
      _kullaniciAdi = 'Belediye Yöneticisi';
      _kullaniciEposta = adminEposta;
      _sadeModAktif = false;
      notifyListeners();
      return;
    }

    if (_oturumDurumu == OturumDurumu.cikisYapildi) {
      _aktifHesapUid = null;
      _sadeModAktif = false;
      notifyListeners();
      return;
    }

    final uid = prefs.getString('aktifHesapUid') ?? YerelHesapServisi.demoUid;
    final hesap = _hesaplar.cast<YerelHesap?>().firstWhere(
          (h) => h?.uid == uid,
          orElse: () => _hesaplar.isNotEmpty ? _hesaplar.first : null,
        );

    if (hesap == null) {
      _oturumDurumu = OturumDurumu.cikisYapildi;
      _aktifHesapUid = null;
      notifyListeners();
      return;
    }

    _aktifHesapUid = hesap.uid;
    _kullaniciAdi = prefs.getString(_k('kullaniciAdi')) ?? hesap.ad;
    _kullaniciTelefon = prefs.getString(_k('kullaniciTelefon')) ?? hesap.telefon;
    _kullaniciEposta = hesap.eposta;
    _ogrenciOkul = prefs.getString(_k('ogrenciOkul')) ?? hesap.okul;
    _yolcuTipi = hesap.yolcuTipi;
    _sadeModAktif = hesap.sadeModAktif;
    _transferPinHash = hesap.transferPinHash;

    final vizeStr = prefs.getString(_k('vizeBitisTarihi'));
    if (vizeStr != null) {
      _vizeBitisTarihi =
          DateTime.tryParse(vizeStr) ?? DateTime(2027, 6, 30);
    }

    await _hesapVerisiniYukle(prefs);
    notifyListeners();
  }

  Future<void> _kaydet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favoriHatlar', _favoriHatlar.toList());
    await prefs.setStringList('favoriDuraklar', _favoriDuraklar.toList());
    await prefs.setBool('bildirimlerAcik', _bildirimlerAcik);
    await prefs.setString('temaModu', _temaModu.name);
    await prefs.setDouble('tarifeTam', _tamUcret);
    await prefs.setDouble('tarifeOgrenci', _ogrenciUcret);
    await prefs.setDouble('tarifeKisaMesafe', _kisaMesafeUcret);
    await prefs.setDouble('tarifeTamAktarma', _tamAktarmaUcret);
    await prefs.setDouble('tarifeOgrenciAktarma', _ogrenciAktarmaUcret);
    await prefs.setBool('cevrimdisiSimulasyon', _cevrimdisiSimulasyon);
    await prefs.setStringList(
      'ozelDuyurular',
      _duyurular.map((d) => jsonEncode(d.toJson())).toList(),
    );
    await prefs.setStringList(
      'vizeBasvurulari',
      _vizeBasvurulari.map((b) => jsonEncode(b.toJson())).toList(),
    );
    await prefs.setStringList(
      'bekleyenIslemler',
      _bekleyenIslemler.map((b) => jsonEncode(b.toJson())).toList(),
    );
    await prefs.setString('aktifOturumDurumu', _oturumDurumu.name);
    if (_aktifHesapUid != null) {
      await prefs.setString('aktifHesapUid', _aktifHesapUid!);
    } else {
      await prefs.remove('aktifHesapUid');
    }

    if (_oturumDurumu != OturumDurumu.kayitli || _aktifHesapUid == null) {
      return;
    }

    await prefs.setString(_k('kullaniciAdi'), _kullaniciAdi);
    await prefs.setString(_k('kullaniciTelefon'), _kullaniciTelefon);
    await prefs.setString(_k('ogrenciOkul'), _ogrenciOkul);
    await prefs.setString(
      _k('vizeBitisTarihi'),
      _vizeBitisTarihi.toIso8601String(),
    );
    await prefs.setInt(_k('aktifKartIndex'), _aktifKartIndex);
    await prefs.setStringList(
      _k('gumusKartlar'),
      _kartlar
          .map(
            (k) => jsonEncode({
              'id': k.id,
              'etiket': k.etiket,
              'kartNo': k.kartNo,
              'ogrenciMi': k.ogrenciMi,
              'ucretsizMi': k.ucretsizMi,
              'bakiye': k.bakiye,
            }),
          )
          .toList(),
    );
    await prefs.setStringList(
      _k('kayitliBankaKartlari'),
      _bankaKartlari.map((b) => jsonEncode(b.toJson())).toList(),
    );
    await prefs.setBool(_k('otomatikDolumAktif'), _otomatikDolumAktif);
    await prefs.setDouble(_k('otomatikDolumEsik'), _otomatikDolumEsik);
    await prefs.setDouble(_k('otomatikDolumTutar'), _otomatikDolumTutar);
    if (_otomatikDolumBankaKartId != null) {
      await prefs.setString(
        _k('otomatikDolumBankaKartId'),
        _otomatikDolumBankaKartId!,
      );
    } else {
      await prefs.remove(_k('otomatikDolumBankaKartId'));
    }
    await prefs.setStringList(
      _k('sehirlerArasiBiletler'),
      _biletler.map((b) => jsonEncode(b.toJson())).toList(),
    );
    if (_sonBinisZamani != null) {
      await prefs.setString(
        _k('sonBinisZamani'),
        _sonBinisZamani!.toIso8601String(),
      );
    } else {
      await prefs.remove(_k('sonBinisZamani'));
    }
    if (_sonBinisHatId != null) {
      await prefs.setString(_k('sonBinisHatId'), _sonBinisHatId!);
    } else {
      await prefs.remove(_k('sonBinisHatId'));
    }
    if (_sonBinisKartId != null) {
      await prefs.setString(_k('sonBinisKartId'), _sonBinisKartId!);
    } else {
      await prefs.remove(_k('sonBinisKartId'));
    }
  }

  // ---------------------------------------------------------------------------
  // Tema, Profil ve Konum
  // ---------------------------------------------------------------------------

  void temaModuDegistir(ThemeMode mod) {
    if (_temaModu == mod) return;
    _temaModu = mod;
    notifyListeners();
    _kaydet();
  }

  void karanlikModDegistir(bool koyuMu) {
    temaModuDegistir(koyuMu ? ThemeMode.dark : ThemeMode.light);
  }

  void kullaniciAdiGuncelle(String ad) {
    final temiz = ad.trim();
    if (temiz.isEmpty) return;
    _kullaniciAdi = temiz;
    notifyListeners();
    _kaydet();
  }

  void profilGuncelle({
    String? ad,
    String? telefon,
    String? eposta,
    String? okul,
  }) {
    var degisti = false;
    if (ad != null && ad.trim().isNotEmpty) {
      _kullaniciAdi = ad.trim();
      degisti = true;
    }
    if (telefon != null && telefon.trim().isNotEmpty) {
      _kullaniciTelefon = telefon.trim();
      degisti = true;
    }
    if (eposta != null && eposta.trim().isNotEmpty) {
      _kullaniciEposta = eposta.trim();
      degisti = true;
    }
    if (okul != null && okul.trim().isNotEmpty) {
      _ogrenciOkul = okul.trim();
      degisti = true;
    }
    if (!degisti) return;
    final idx = _hesaplar.indexWhere((h) => h.uid == _aktifHesapUid);
    if (idx >= 0) {
      _hesaplar[idx] = _hesaplar[idx].kopyala(
        ad: _kullaniciAdi,
        telefon: _kullaniciTelefon,
        okul: _ogrenciOkul,
      );
      YerelHesapServisi.hesaplariKaydet(_hesaplar);
    }
    notifyListeners();
    _kaydet();
  }

  void konumGuncelle(LatLng yeniKonum, {bool gercek = true}) {
    _kullaniciKonumu = yeniKonum;
    _gercekKonumKullaniliyor = gercek;
    notifyListeners();
  }
}
