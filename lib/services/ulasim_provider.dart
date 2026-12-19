import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/ornek_veri.dart';
import '../models/models.dart';
import 'bildirim_servisi.dart';
import 'hava_servisi.dart';
import 'hesap_servisi.dart';

/// 29 Gümüş Kart uygulamasının merkezi durum yöneticisi.
class UlasimProvider extends ChangeNotifier {
  final List<Durak> duraklar = ornekDuraklar;
  final List<Hat> hatlar = ornekHatlar;
  final List<Duyuru> duyurular = ornekDuyurular;
  final List<DolumNoktasi> dolumNoktalari = ornekDolumNoktalari;
  final List<OzelMahalleServisi> mahalleServisleri = ozelMahalleServisleri;
  final List<SehirlerArasiHat> sehirlerArasiHatlar = ornekSehirlerArasiHatlar;
  final List<SehirlerArasiBilet> _biletler = [];

  GumusHavaDurumu? _havaDurumu;
  bool _havaYukleniyor = false;

  GumusHavaDurumu? get havaDurumu => _havaDurumu;
  bool get havaYukleniyor => _havaYukleniyor;

  Future<void> havaDurumuYenile() async {
    if (_havaYukleniyor) return;
    _havaYukleniyor = true;
    notifyListeners();
    try {
      _havaDurumu = await HavaServisi.gumushaneHavaGetir();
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
  bool get oturumAcikMi => _oturumDurumu != OturumDurumu.cikisYapildi;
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
    return ogrenciKarti ? 25.0 : 30.0;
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
  }

  // ---------------------------------------------------------------------------
  // Tema, Profil ve Öğrenci Vizesi Yönetimi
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

  // ---------------------------------------------------------------------------
  // Giriş, Kayıt, Misafir Modu, 4 Haneli PIN & 65+ Sade Arayüz Yönetimi
  // ---------------------------------------------------------------------------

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
    _bankaKartlari.clear();
    _biletler.clear();
    _islemler.clear();
    _otomatikDolumAktif = false;
    _otomatikDolumBankaKartId = null;
    _aktifKartIndex = 0;

    await _kaydet();
    notifyListeners();
    return null;
  }

  Future<String?> girisYap({
    required String eposta,
    required String sifre,
  }) async {
    final temizEposta = eposta.trim().toLowerCase();
    final idx = _hesaplar.indexWhere(
      (h) => h.eposta.toLowerCase() == temizEposta,
    );
    if (idx < 0) return 'Bu e-posta adresiyle kayıtlı hesap bulunamadı.';
    final hesap = _hesaplar[idx];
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
    notifyListeners();
    return null;
  }

  Future<void> misafirGirisYap() async {
    _oturumDurumu = OturumDurumu.misafir;
    _aktifHesapUid = null;
    _kullaniciAdi = 'Misafir';
    _sadeModAktif = false;
    await _kaydet();
    notifyListeners();
  }

  Future<void> cikisYap() async {
    _oturumDurumu = OturumDurumu.cikisYapildi;
    _aktifHesapUid = null;
    _sadeModAktif = false;
    await _kaydet();
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
    return true;
  }

  void transferPinKaldir() {
    _transferPinHash = null;
    final idx = _hesaplar.indexWhere((h) => h.uid == _aktifHesapUid);
    if (idx >= 0) {
      _hesaplar[idx] = _hesaplar[idx].kopyala(pinTemizle: true);
      YerelHesapServisi.hesaplariKaydet(_hesaplar);
    }
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
  }

  void vizeYenile() {
    _vizeBitisTarihi = DateTime(
      _vizeBitisTarihi.year + 1,
      _vizeBitisTarihi.month,
      _vizeBitisTarihi.day,
    );
    notifyListeners();
    _kaydet();
  }

  void bildirimAyarDegistir(bool acik) {
    if (_bildirimlerAcik == acik) return;
    _bildirimlerAcik = acik;
    notifyListeners();
    _kaydet();
  }

  // ---------------------------------------------------------------------------
  // Çoklu Kart, Bakiye Yükleme, QR Biniş ve Arkadaşa Bakiye Transferi
  // ---------------------------------------------------------------------------

  void aktifKartSec(int index) {
    if (index < 0 || index >= _kartlar.length) return;
    _aktifKartIndex = index;
    notifyListeners();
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
    notifyListeners();
    _kaydet();
  }

  void kartIsmiGuncelle(String kartId, String yeniEtiket) {
    final temiz = yeniEtiket.trim();
    if (temiz.isEmpty) return;
    final idx = _kartlar.indexWhere((k) => k.id == kartId);
    if (idx < 0) return;
    _kartlar[idx] = _kartlar[idx].kopyala(etiket: temiz);
    notifyListeners();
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
    notifyListeners();
    _kaydet();
    return true;
  }

  void kartTipiDegistir(bool ogrenciMi) {
    if (_kartlar.isEmpty) return;
    _kartlar[aktifKartIndex] = aktifKart.kopyala(ogrenciMi: ogrenciMi);
    _dusukBakiyeBildirimKontrolEt();
    notifyListeners();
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
    notifyListeners();
    _kaydet();
    return yeni;
  }

  void bankaKartiSil(String bankaKartId) {
    _bankaKartlari.removeWhere((b) => b.id == bankaKartId);
    if (_otomatikDolumBankaKartId == bankaKartId) {
      _otomatikDolumBankaKartId = null;
      _otomatikDolumAktif = false;
    }
    notifyListeners();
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
        notifyListeners();
        _kaydet();
        return false;
      }
    }
    _otomatikDolumAktif = aktif;
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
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
    notifyListeners();
    _kaydet();
    return true;
  }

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
    notifyListeners();
  }

  void alarmDurumDegistir(String alarmId, bool aktif) {
    final idx = _alarmlar.indexWhere((a) => a.id == alarmId);
    if (idx < 0) return;
    _alarmlar[idx] = _alarmlar[idx].kopyala(aktif: aktif);
    notifyListeners();
  }

  void alarmSil(String alarmId) {
    _alarmlar.removeWhere((a) => a.id == alarmId);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Geri bildirim & Konum
  // ---------------------------------------------------------------------------

  void geriBildirimEkle({
    required String kategori,
    required String hatKodu,
    required String mesaj,
  }) {
    _geriBildirimler.insert(
      0,
      GeriBildirimKaydi(
        kategori: kategori,
        hatKodu: hatKodu,
        mesaj: mesaj,
        tarih: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void konumGuncelle(LatLng yeniKonum, {bool gercek = true}) {
    _kullaniciKonumu = yeniKonum;
    _gercekKonumKullaniliyor = gercek;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Favoriler
  // ---------------------------------------------------------------------------

  bool favoriHatMi(String hatId) => _favoriHatlar.contains(hatId);
  bool favoriDurakMi(String durakId) => _favoriDuraklar.contains(durakId);

  void favoriHatDegistir(String hatId) {
    if (!_favoriHatlar.remove(hatId)) _favoriHatlar.add(hatId);
    notifyListeners();
    _kaydet();
  }

  void favoriDurakDegistir(String durakId) {
    if (!_favoriDuraklar.remove(durakId)) _favoriDuraklar.add(durakId);
    notifyListeners();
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
            final varis =
                _saatToDateTime(saat, bazGun).add(Duration(minutes: ofset));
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
        .map((s) => _saatToDateTime(s, now).add(Duration(minutes: ofset)))
        .toList();
    if (tarifeGunu != null || bugun.any((t) => t.isAfter(now))) {
      return bugun;
    }
    final yarin = now.add(const Duration(days: 1));
    final yarinGun = TarifeGunuAciklama.bugunden(yarin);
    return hat
        .saatlerGetir(gun: yarinGun, donus: donus)
        .map((s) => _saatToDateTime(s, yarin).add(Duration(minutes: ofset)))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Konum ve mesafe
  // ---------------------------------------------------------------------------

  static const Distance _mesafe = Distance();

  double mesafeMetre(LatLng a, LatLng b) => _mesafe.as(LengthUnit.Meter, a, b);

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
    final oneriler = <RotaOnerisi>[];

    for (final hat in hatlar) {
      final adim = _adim(hat, nereden, nereye);
      if (adim != null) oneriler.add(RotaOnerisi([adim]));
    }

    if (oneriler.isEmpty) {
      for (final hat1 in duraktanGecenHatlar(nereden)) {
        for (final hat2 in duraktanGecenHatlar(nereye)) {
          if (hat1.id == hat2.id) continue;
          for (final aktarma in hat1.durakIdleri) {
            if (!hat2.durakIdleri.contains(aktarma)) continue;
            final a1 = _adim(hat1, nereden, aktarma);
            final a2 = _adim(hat2, aktarma, nereye);
            if (a1 != null && a2 != null) {
              oneriler.add(RotaOnerisi([a1, a2]));
            }
          }
        }
      }
    }

    oneriler.sort((a, b) => a.toplamSureDakika.compareTo(b.toplamSureDakika));
    return oneriler.take(5).toList();
  }

  // ---------------------------------------------------------------------------
  // Şehirler Arası Trabzon & Bayburt Minibüs Biletleme
  // ---------------------------------------------------------------------------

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
    notifyListeners();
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
    notifyListeners();
    _kaydet();
    return true;
  }
}
