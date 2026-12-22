import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Bir otobüs/dolmuş durağı.
class Durak {
  final String id;
  final String kod;
  final String ad;
  final LatLng konum;

  const Durak({
    required this.id,
    required this.kod,
    required this.ad,
    required this.konum,
  });

  Durak kopyala({
    String? kod,
    String? ad,
    LatLng? konum,
  }) =>
      Durak(
        id: id,
        kod: kod ?? this.kod,
        ad: ad ?? this.ad,
        konum: konum ?? this.konum,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kod': kod,
        'ad': ad,
        'lat': konum.latitude,
        'lng': konum.longitude,
      };

  factory Durak.fromJson(Map<String, dynamic> m) => Durak(
        id: m['id'] as String,
        kod: m['kod'] as String,
        ad: m['ad'] as String,
        konum: LatLng(
          (m['lat'] as num).toDouble(),
          (m['lng'] as num).toDouble(),
        ),
      );
}

enum HatTipi { otobus, dolmus }

extension HatTipiAciklama on HatTipi {
  String get ad => this == HatTipi.otobus ? 'Otobüs' : 'Dolmuş';
  IconData get ikon => this == HatTipi.otobus
      ? Icons.directions_bus_outlined
      : Icons.airport_shuttle_outlined;
}

/// Haftanın gününe göre sefer tarifesi türü.
enum TarifeGunu { haftaIci, cumartesi, pazar }

extension TarifeGunuAciklama on TarifeGunu {
  String get etiket => switch (this) {
        TarifeGunu.haftaIci => 'Hafta İçi',
        TarifeGunu.cumartesi => 'Cumartesi',
        TarifeGunu.pazar => 'Pazar',
      };

  static TarifeGunu bugunden(DateTime t) {
    if (t.weekday == DateTime.saturday) return TarifeGunu.cumartesi;
    if (t.weekday == DateTime.sunday) return TarifeGunu.pazar;
    return TarifeGunu.haftaIci;
  }
}

/// Bir otobüs veya dolmuş hattı.
class Hat {
  final String id;
  final String kod;
  final String ad;
  final HatTipi tip;
  final Color renk;
  final List<String> durakIdleri;
  final int duraklarArasiDakika;
  final List<String> seferSaatleri;
  final List<String>? cumartesiSaatleri;
  final List<String>? pazarSaatleri;
  final List<String>? donusSeferSaatleri;
  final List<String>? donusCumartesiSaatleri;
  final List<String>? donusPazarSaatleri;
  final int seferAraligiDakika;
  final double tamUcret;
  final double ogrenciUcret;

  const Hat({
    required this.id,
    required this.kod,
    required this.ad,
    required this.tip,
    required this.renk,
    required this.durakIdleri,
    required this.duraklarArasiDakika,
    required this.seferSaatleri,
    this.cumartesiSaatleri,
    this.pazarSaatleri,
    this.donusSeferSaatleri,
    this.donusCumartesiSaatleri,
    this.donusPazarSaatleri,
    required this.seferAraligiDakika,
    required this.tamUcret,
    required this.ogrenciUcret,
  });

  static List<String> _saatKaydir(List<String> saatler, int ekDakika) {
    return saatler.map((s) {
      final p = s.split(':');
      final toplam = (int.parse(p[0]) * 60 + int.parse(p[1]) + ekDakika)
          .clamp(0, 23 * 60 + 55);
      final h = (toplam ~/ 60).toString().padLeft(2, '0');
      final m = (toplam % 60).toString().padLeft(2, '0');
      return '$h:$m';
    }).toList();
  }

  /// Seçili tarife günü ve yön (Gidiş/Dönüş) için kalkış saatlerini döndürür.
  List<String> saatlerGetir({
    TarifeGunu gun = TarifeGunu.haftaIci,
    bool donus = false,
  }) {
    if (!donus) {
      return switch (gun) {
        TarifeGunu.haftaIci => seferSaatleri,
        TarifeGunu.cumartesi => cumartesiSaatleri ?? seferSaatleri,
        TarifeGunu.pazar => pazarSaatleri ?? cumartesiSaatleri ?? seferSaatleri,
      };
    }

    final ozelDonus = switch (gun) {
      TarifeGunu.haftaIci => donusSeferSaatleri,
      TarifeGunu.cumartesi => donusCumartesiSaatleri,
      TarifeGunu.pazar => donusPazarSaatleri,
    };
    if (ozelDonus != null) return ozelDonus;

    final gidis = saatlerGetir(gun: gun, donus: false);
    return _saatKaydir(gidis, 10);
  }

  /// Yöne göre durak ID sırasını döndürür.
  List<String> yoneGoreDurakIdleri({bool donus = false}) =>
      donus ? durakIdleri.reversed.toList() : durakIdleri;

  int durakOfsetiDakika(String durakId, {bool donus = false}) {
    final index = durakIdleri.indexOf(durakId);
    if (index < 0) return 0;
    final sira = donus ? durakIdleri.length - 1 - index : index;
    return sira * duraklarArasiDakika;
  }

  int get toplamSureDakika => (durakIdleri.length - 1) * duraklarArasiDakika;

  String get ilkSaat =>
      seferSaatleri.isEmpty ? '--.--' : seferSaatleri.first.replaceAll(':', '.');
  String get sonSaat =>
      seferSaatleri.isEmpty ? '--.--' : seferSaatleri.last.replaceAll(':', '.');

  Hat kopyala({
    String? kod,
    String? ad,
    HatTipi? tip,
    Color? renk,
    List<String>? durakIdleri,
    int? duraklarArasiDakika,
    List<String>? seferSaatleri,
    List<String>? cumartesiSaatleri,
    List<String>? pazarSaatleri,
    List<String>? donusSeferSaatleri,
    List<String>? donusCumartesiSaatleri,
    List<String>? donusPazarSaatleri,
    int? seferAraligiDakika,
    double? tamUcret,
    double? ogrenciUcret,
  }) =>
      Hat(
        id: id,
        kod: kod ?? this.kod,
        ad: ad ?? this.ad,
        tip: tip ?? this.tip,
        renk: renk ?? this.renk,
        durakIdleri: durakIdleri ?? this.durakIdleri,
        duraklarArasiDakika: duraklarArasiDakika ?? this.duraklarArasiDakika,
        seferSaatleri: seferSaatleri ?? this.seferSaatleri,
        cumartesiSaatleri: cumartesiSaatleri ?? this.cumartesiSaatleri,
        pazarSaatleri: pazarSaatleri ?? this.pazarSaatleri,
        donusSeferSaatleri: donusSeferSaatleri ?? this.donusSeferSaatleri,
        donusCumartesiSaatleri:
            donusCumartesiSaatleri ?? this.donusCumartesiSaatleri,
        donusPazarSaatleri: donusPazarSaatleri ?? this.donusPazarSaatleri,
        seferAraligiDakika: seferAraligiDakika ?? this.seferAraligiDakika,
        tamUcret: tamUcret ?? this.tamUcret,
        ogrenciUcret: ogrenciUcret ?? this.ogrenciUcret,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kod': kod,
        'ad': ad,
        'tip': tip.name,
        'renk': renk.toARGB32(),
        'durakIdleri': durakIdleri,
        'duraklarArasiDakika': duraklarArasiDakika,
        'seferSaatleri': seferSaatleri,
        'cumartesiSaatleri': cumartesiSaatleri,
        'pazarSaatleri': pazarSaatleri,
        'donusSeferSaatleri': donusSeferSaatleri,
        'donusCumartesiSaatleri': donusCumartesiSaatleri,
        'donusPazarSaatleri': donusPazarSaatleri,
        'seferAraligiDakika': seferAraligiDakika,
        'tamUcret': tamUcret,
        'ogrenciUcret': ogrenciUcret,
      };

  factory Hat.fromJson(Map<String, dynamic> m) => Hat(
        id: m['id'] as String,
        kod: m['kod'] as String,
        ad: m['ad'] as String,
        tip: HatTipi.values.firstWhere(
          (t) => t.name == m['tip'],
          orElse: () => HatTipi.otobus,
        ),
        renk: Color((m['renk'] as num).toInt()),
        durakIdleri: List<String>.from(m['durakIdleri'] as List),
        duraklarArasiDakika: (m['duraklarArasiDakika'] as num).toInt(),
        seferSaatleri: List<String>.from(m['seferSaatleri'] as List),
        cumartesiSaatleri: m['cumartesiSaatleri'] == null
            ? null
            : List<String>.from(m['cumartesiSaatleri'] as List),
        pazarSaatleri: m['pazarSaatleri'] == null
            ? null
            : List<String>.from(m['pazarSaatleri'] as List),
        donusSeferSaatleri: m['donusSeferSaatleri'] == null
            ? null
            : List<String>.from(m['donusSeferSaatleri'] as List),
        donusCumartesiSaatleri: m['donusCumartesiSaatleri'] == null
            ? null
            : List<String>.from(m['donusCumartesiSaatleri'] as List),
        donusPazarSaatleri: m['donusPazarSaatleri'] == null
            ? null
            : List<String>.from(m['donusPazarSaatleri'] as List),
        seferAraligiDakika: (m['seferAraligiDakika'] as num).toInt(),
        tamUcret: (m['tamUcret'] as num).toDouble(),
        ogrenciUcret: (m['ogrenciUcret'] as num).toDouble(),
      );
}

/// Haftanın belirli günlerinde çalışan belediye mahalle servisi (Canca, Çamlıköy vb.).
class OzelMahalleServisi {
  final String mahalle;
  final String gunler;
  final List<String> kalkisSaatleri;
  final String kalkisYeri;

  const OzelMahalleServisi({
    required this.mahalle,
    required this.gunler,
    required this.kalkisSaatleri,
    required this.kalkisYeri,
  });
}

/// Bir durağa yaklaşan sefer bilgisi.
class YaklasanSefer {
  final Hat hat;
  final DateTime varisZamani;
  final String yon;

  const YaklasanSefer({
    required this.hat,
    required this.varisZamani,
    required this.yon,
  });

  int kalanDakika(DateTime simdi) {
    final farkSaniye = varisZamani.difference(simdi).inSeconds;
    if (farkSaniye <= 0) return 0;
    return (farkSaniye / 60).ceil();
  }
}

/// Duyuru modeli.
class Duyuru {
  final String baslik;
  final String icerik;
  final String tarihEtiketi;
  final bool onemli;

  const Duyuru({
    required this.baslik,
    required this.icerik,
    required this.tarihEtiketi,
    this.onemli = false,
  });

  Map<String, dynamic> toJson() => {
        'baslik': baslik,
        'icerik': icerik,
        'tarihEtiketi': tarihEtiketi,
        'onemli': onemli,
      };

  factory Duyuru.fromJson(Map<String, dynamic> m) => Duyuru(
        baslik: m['baslik'] as String,
        icerik: m['icerik'] as String,
        tarihEtiketi: m['tarihEtiketi'] as String,
        onemli: (m['onemli'] as bool?) ?? false,
      );
}

/// Rota önerisinin tek bir adımı.
class RotaAdimi {
  final Hat hat;
  final Durak binis;
  final Durak inis;
  final int durakSayisi;

  const RotaAdimi({
    required this.hat,
    required this.binis,
    required this.inis,
    required this.durakSayisi,
  });

  int get sureDakika => durakSayisi * hat.duraklarArasiDakika;
}

/// Nereden-nereye rota önerisi.
class RotaOnerisi {
  final List<RotaAdimi> adimlar;

  const RotaOnerisi(this.adimlar);

  bool get aktarmali => adimlar.length > 1;

  int get toplamSureDakika =>
      adimlar.fold(0, (t, a) => t + a.sureDakika) + (aktarmali ? 5 : 0);

  double toplamUcret({
    bool ogrenci = false,
    bool ucretsiz = false,
    double? tamUcret,
    double? ogrenciUcret,
    double? tamAktarmaUcret,
    double? ogrenciAktarmaUcret,
  }) {
    if (ucretsiz) return 0.0;
    var toplam = 0.0;
    for (var i = 0; i < adimlar.length; i++) {
      final a = adimlar[i];
      if (i == 0) {
        toplam += ogrenci
            ? (ogrenciUcret ?? a.hat.ogrenciUcret)
            : (tamUcret ?? a.hat.tamUcret);
      } else {
        toplam += ogrenci
            ? (ogrenciAktarmaUcret ?? 12.5)
            : (tamAktarmaUcret ?? 15.0);
      }
    }
    return toplam;
  }
}

// -----------------------------------------------------------------------------
// YENİ ÖZELLİK MODELLERİ (Çoklu Kart, Dolum Noktaları, Durak/Sefer Alarmı)
// -----------------------------------------------------------------------------

/// Kullanıcının cüzdanındaki bir Gümüş Kart.
class GumusKartModel {
  final String id;
  final String etiket; // örn: "Kişisel Kartım", "Kardeşimin Kartı"
  final String kartNo; // örn: "2900 •••• 0429"
  final bool ogrenciMi;
  final bool ucretsizMi;
  final double bakiye;
  final bool blokeMi;
  final String? blokeNedeni;

  const GumusKartModel({
    required this.id,
    required this.etiket,
    required this.kartNo,
    required this.ogrenciMi,
    this.ucretsizMi = false,
    required this.bakiye,
    this.blokeMi = false,
    this.blokeNedeni,
  });

  String get tarifeEtiketi => ucretsizMi
      ? '65 Yaş+ Ücretsiz'
      : (ogrenciMi ? 'Öğrenci Kartı' : 'Tam Kart');

  GumusKartModel kopyala({
    String? etiket,
    bool? ogrenciMi,
    bool? ucretsizMi,
    double? bakiye,
    bool? blokeMi,
    String? blokeNedeni,
    bool blokeNedeniTemizle = false,
  }) {
    return GumusKartModel(
      id: id,
      etiket: etiket ?? this.etiket,
      kartNo: kartNo,
      ogrenciMi: ogrenciMi ?? this.ogrenciMi,
      ucretsizMi: ucretsizMi ?? this.ucretsizMi,
      bakiye: bakiye ?? this.bakiye,
      blokeMi: blokeMi ?? this.blokeMi,
      blokeNedeni:
          blokeNedeniTemizle ? null : (blokeNedeni ?? this.blokeNedeni),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'etiket': etiket,
        'kartNo': kartNo,
        'ogrenciMi': ogrenciMi,
        'ucretsizMi': ucretsizMi,
        'bakiye': bakiye,
        'blokeMi': blokeMi,
        'blokeNedeni': blokeNedeni,
      };

  factory GumusKartModel.fromJson(Map<String, dynamic> m) => GumusKartModel(
        id: m['id'] as String,
        etiket: m['etiket'] as String,
        kartNo: m['kartNo'] as String,
        ogrenciMi: (m['ogrenciMi'] as bool?) ?? false,
        ucretsizMi: (m['ucretsizMi'] as bool?) ?? false,
        bakiye: (m['bakiye'] as num).toDouble(),
        blokeMi: (m['blokeMi'] as bool?) ?? false,
        blokeNedeni: m['blokeNedeni'] as String?,
      );
}

enum IslemTuru { yukleme, binis, transfer }

/// Gümüş Kart cüzdan işlem geçmişi satırı.
class CuzdanIslem {
  final String kartId;
  final String baslik;
  final String altBaslik;
  final double tutar; // pozitif: yükleme, negatif: biniş / gönderim
  final IslemTuru tur;
  final DateTime tarih;

  const CuzdanIslem({
    required this.kartId,
    required this.baslik,
    required this.altBaslik,
    required this.tutar,
    this.tur = IslemTuru.binis,
    required this.tarih,
  });

  bool get yuklemeMi => tutar >= 0;
}

enum AlarmTipi { seferYaklasma, inisDuragi }

/// Sefer yaklaşma veya inilecek durak alarmı.
class SeferAlarmi {
  final String id;
  final AlarmTipi tip;
  final String durakId;
  final String? hatId; // seferYaklasma için seçili hat
  final int kacDkOnce; // seferYaklasma: kaç dk önce, inisDuragi: kaç yüz metre
  final bool aktif;

  const SeferAlarmi({
    required this.id,
    required this.tip,
    required this.durakId,
    this.hatId,
    required this.kacDkOnce,
    this.aktif = true,
  });

  SeferAlarmi kopyala({bool? aktif}) => SeferAlarmi(
        id: id,
        tip: tip,
        durakId: durakId,
        hatId: hatId,
        kacDkOnce: kacDkOnce,
        aktif: aktif ?? this.aktif,
      );
}

enum DolumNoktasiTipi { kiosk, kartMerkezi, bayi }

extension DolumNoktasiTipiAciklama on DolumNoktasiTipi {
  String get ad => switch (this) {
        DolumNoktasiTipi.kiosk => '7/24 Kiosk',
        DolumNoktasiTipi.kartMerkezi => 'Kart Merkezi',
        DolumNoktasiTipi.bayi => 'Yetkili Bayi',
      };

  IconData get ikon => switch (this) {
        DolumNoktasiTipi.kiosk => Icons.atm_rounded,
        DolumNoktasiTipi.kartMerkezi => Icons.account_balance_outlined,
        DolumNoktasiTipi.bayi => Icons.storefront_outlined,
      };
}

/// Fiziksel Gümüş Kart dolum bayisi, kiosk veya başvuru merkezi.
class DolumNoktasi {
  final String id;
  final String ad;
  final String adres;
  final DolumNoktasiTipi tip;
  final LatLng konum;
  final String calismaSaatleri;
  final bool yirmiDortSaatAcik;
  final List<String> hizmetler;

  const DolumNoktasi({
    required this.id,
    required this.ad,
    required this.adres,
    required this.tip,
    required this.konum,
    required this.calismaSaatleri,
    this.yirmiDortSaatAcik = false,
    required this.hizmetler,
  });

  bool suAnAcikMi(DateTime simdi) {
    if (yirmiDortSaatAcik) return true;
    if (tip == DolumNoktasiTipi.kartMerkezi) {
      if (simdi.weekday >= 6) return false;
      return simdi.hour >= 8 && simdi.hour < 17;
    }
    return simdi.hour >= 7 && simdi.hour < 22;
  }
}

/// Kullanıcı geri bildirimi.
class GeriBildirimKaydi {
  final String kategori;
  final String hatKodu;
  final String mesaj;
  final DateTime tarih;

  const GeriBildirimKaydi({
    required this.kategori,
    required this.hatKodu,
    required this.mesaj,
    required this.tarih,
  });
}

// -----------------------------------------------------------------------------
// AŞAMA 2: BANKA / KREDİ KARTI VE ÖDEME ŞEMASI MODELLERİ
// -----------------------------------------------------------------------------

enum KartSema { troy, visa, mastercard, diger }

extension KartSemaAciklama on KartSema {
  String get ad => switch (this) {
        KartSema.troy => 'TROY',
        KartSema.visa => 'VISA',
        KartSema.mastercard => 'Mastercard',
        KartSema.diger => 'Kart',
      };
}

/// 16 haneli banka/kredi kartı numarasından kart şemasını (TROY/VISA/Mastercard) algılar.
KartSema kartSemasiAlgila(String hamNo) {
  final rakamlar = hamNo.replaceAll(RegExp(r'[^0-9]'), '');
  if (rakamlar.isEmpty) return KartSema.diger;
  if (rakamlar.startsWith('9792') ||
      rakamlar.startsWith('65') ||
      rakamlar.startsWith('6011')) {
    return KartSema.troy;
  }
  if (rakamlar.startsWith('4')) {
    return KartSema.visa;
  }
  if (rakamlar.length >= 2) {
    final ikiHane = int.tryParse(rakamlar.substring(0, 2));
    if (ikiHane != null && ikiHane >= 51 && ikiHane <= 55) {
      return KartSema.mastercard;
    }
  }
  if (rakamlar.length >= 4) {
    final dortHane = int.tryParse(rakamlar.substring(0, 4));
    if (dortHane != null && dortHane >= 2221 && dortHane <= 2720) {
      return KartSema.mastercard;
    }
  }
  return KartSema.diger;
}

/// Cüzdanda saklanan banka/kredi kartı (yalnızca maskeli son 4 hane tutulur).
class KayitliBankaKarti {
  final String id;
  final String kartSahibi;
  final String sonDortHane;
  final String sonKullanma;
  final KartSema sema;
  final String takmaAd;

  const KayitliBankaKarti({
    required this.id,
    required this.kartSahibi,
    required this.sonDortHane,
    required this.sonKullanma,
    required this.sema,
    required this.takmaAd,
  });

  String get maskeliNo => '•••• •••• •••• $sonDortHane';

  Map<String, dynamic> toJson() => {
        'id': id,
        'kartSahibi': kartSahibi,
        'sonDortHane': sonDortHane,
        'sonKullanma': sonKullanma,
        'sema': sema.name,
        'takmaAd': takmaAd,
      };

  factory KayitliBankaKarti.fromJson(Map<String, dynamic> m) {
    return KayitliBankaKarti(
      id: m['id'] as String,
      kartSahibi: m['kartSahibi'] as String,
      sonDortHane: m['sonDortHane'] as String,
      sonKullanma: m['sonKullanma'] as String,
      sema: KartSema.values.firstWhere(
        (s) => s.name == m['sema'],
        orElse: () => KartSema.diger,
      ),
      takmaAd: m['takmaAd'] as String,
    );
  }
}

// -----------------------------------------------------------------------------
// AŞAMA 3: ŞEHİRLER ARASI TRABZON & BAYBURT MİNİBÜS VE BİLET MODELLERİ
// -----------------------------------------------------------------------------

class SehirlerArasiHat {
  final String id;
  final String nereden;
  final String nereye;
  final String guzergahBaslik;
  final String kalkisNoktasi;
  final String peron;
  final String isletmeci;
  final List<String> araDuraklar;
  final int sureDakika;
  final double tamUcret;
  final double ogrenciUcret;
  final List<String> seferSaatleri;
  final int koltukSayisi;

  const SehirlerArasiHat({
    required this.id,
    required this.nereden,
    required this.nereye,
    required this.guzergahBaslik,
    required this.kalkisNoktasi,
    required this.peron,
    required this.isletmeci,
    required this.araDuraklar,
    required this.sureDakika,
    required this.tamUcret,
    required this.ogrenciUcret,
    required this.seferSaatleri,
    this.koltukSayisi = 16,
  });

  SehirlerArasiHat kopyala({
    String? nereden,
    String? nereye,
    String? guzergahBaslik,
    String? kalkisNoktasi,
    String? peron,
    String? isletmeci,
    List<String>? araDuraklar,
    int? sureDakika,
    double? tamUcret,
    double? ogrenciUcret,
    List<String>? seferSaatleri,
    int? koltukSayisi,
  }) =>
      SehirlerArasiHat(
        id: id,
        nereden: nereden ?? this.nereden,
        nereye: nereye ?? this.nereye,
        guzergahBaslik: guzergahBaslik ?? this.guzergahBaslik,
        kalkisNoktasi: kalkisNoktasi ?? this.kalkisNoktasi,
        peron: peron ?? this.peron,
        isletmeci: isletmeci ?? this.isletmeci,
        araDuraklar: araDuraklar ?? this.araDuraklar,
        sureDakika: sureDakika ?? this.sureDakika,
        tamUcret: tamUcret ?? this.tamUcret,
        ogrenciUcret: ogrenciUcret ?? this.ogrenciUcret,
        seferSaatleri: seferSaatleri ?? this.seferSaatleri,
        koltukSayisi: koltukSayisi ?? this.koltukSayisi,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nereden': nereden,
        'nereye': nereye,
        'guzergahBaslik': guzergahBaslik,
        'kalkisNoktasi': kalkisNoktasi,
        'peron': peron,
        'isletmeci': isletmeci,
        'araDuraklar': araDuraklar,
        'sureDakika': sureDakika,
        'tamUcret': tamUcret,
        'ogrenciUcret': ogrenciUcret,
        'seferSaatleri': seferSaatleri,
        'koltukSayisi': koltukSayisi,
      };

  factory SehirlerArasiHat.fromJson(Map<String, dynamic> m) => SehirlerArasiHat(
        id: m['id'] as String,
        nereden: m['nereden'] as String,
        nereye: m['nereye'] as String,
        guzergahBaslik: m['guzergahBaslik'] as String,
        kalkisNoktasi: m['kalkisNoktasi'] as String,
        peron: m['peron'] as String,
        isletmeci: m['isletmeci'] as String,
        araDuraklar: List<String>.from(m['araDuraklar'] as List),
        sureDakika: (m['sureDakika'] as num).toInt(),
        tamUcret: (m['tamUcret'] as num).toDouble(),
        ogrenciUcret: (m['ogrenciUcret'] as num).toDouble(),
        seferSaatleri: List<String>.from(m['seferSaatleri'] as List),
        koltukSayisi: (m['koltukSayisi'] as num?)?.toInt() ?? 16,
      );
}

enum BiletOdemeYontemi { gumusKart, bankaKarti }

enum BiletDurumu { aktif, iptal }

class SehirlerArasiBilet {
  final String id;
  final String pnr;
  final String hatId;
  final String nereden;
  final String nereye;
  final String kalkisNoktasi;
  final String peron;
  final String isletmeci;
  final String tarihEtiketi;
  final String kalkisSaati;
  final int koltukNo;
  final String yolcuAdi;
  final String yolcuTelefon;
  final bool ogrenciBileti;
  final double ucret;
  final BiletOdemeYontemi odemeYontemi;
  final String odemeDetay;
  final BiletDurumu durum;
  final DateTime satinAlmaTarihi;

  const SehirlerArasiBilet({
    required this.id,
    required this.pnr,
    required this.hatId,
    required this.nereden,
    required this.nereye,
    required this.kalkisNoktasi,
    required this.peron,
    required this.isletmeci,
    required this.tarihEtiketi,
    required this.kalkisSaati,
    required this.koltukNo,
    required this.yolcuAdi,
    required this.yolcuTelefon,
    required this.ogrenciBileti,
    required this.ucret,
    required this.odemeYontemi,
    required this.odemeDetay,
    required this.durum,
    required this.satinAlmaTarihi,
  });

  SehirlerArasiBilet kopyala({BiletDurumu? durum}) => SehirlerArasiBilet(
        id: id,
        pnr: pnr,
        hatId: hatId,
        nereden: nereden,
        nereye: nereye,
        kalkisNoktasi: kalkisNoktasi,
        peron: peron,
        isletmeci: isletmeci,
        tarihEtiketi: tarihEtiketi,
        kalkisSaati: kalkisSaati,
        koltukNo: koltukNo,
        yolcuAdi: yolcuAdi,
        yolcuTelefon: yolcuTelefon,
        ogrenciBileti: ogrenciBileti,
        ucret: ucret,
        odemeYontemi: odemeYontemi,
        odemeDetay: odemeDetay,
        durum: durum ?? this.durum,
        satinAlmaTarihi: satinAlmaTarihi,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'pnr': pnr,
        'hatId': hatId,
        'nereden': nereden,
        'nereye': nereye,
        'kalkisNoktasi': kalkisNoktasi,
        'peron': peron,
        'isletmeci': isletmeci,
        'tarihEtiketi': tarihEtiketi,
        'kalkisSaati': kalkisSaati,
        'koltukNo': koltukNo,
        'yolcuAdi': yolcuAdi,
        'yolcuTelefon': yolcuTelefon,
        'ogrenciBileti': ogrenciBileti,
        'ucret': ucret,
        'odemeYontemi': odemeYontemi.name,
        'odemeDetay': odemeDetay,
        'durum': durum.name,
        'satinAlmaTarihi': satinAlmaTarihi.toIso8601String(),
      };

  factory SehirlerArasiBilet.fromJson(Map<String, dynamic> m) {
    return SehirlerArasiBilet(
      id: m['id'] as String,
      pnr: m['pnr'] as String,
      hatId: m['hatId'] as String,
      nereden: m['nereden'] as String,
      nereye: m['nereye'] as String,
      kalkisNoktasi: m['kalkisNoktasi'] as String,
      peron: m['peron'] as String,
      isletmeci: m['isletmeci'] as String,
      tarihEtiketi: m['tarihEtiketi'] as String,
      kalkisSaati: m['kalkisSaati'] as String,
      koltukNo: (m['koltukNo'] as num).toInt(),
      yolcuAdi: m['yolcuAdi'] as String,
      yolcuTelefon: m['yolcuTelefon'] as String,
      ogrenciBileti: m['ogrenciBileti'] as bool,
      ucret: (m['ucret'] as num).toDouble(),
      odemeYontemi: BiletOdemeYontemi.values.firstWhere(
        (y) => y.name == m['odemeYontemi'],
        orElse: () => BiletOdemeYontemi.gumusKart,
      ),
      odemeDetay: m['odemeDetay'] as String,
      durum: BiletDurumu.values.firstWhere(
        (d) => d.name == m['durum'],
        orElse: () => BiletDurumu.aktif,
      ),
      satinAlmaTarihi: DateTime.parse(m['satinAlmaTarihi'] as String),
    );
  }
}

// -----------------------------------------------------------------------------
// HESAP, YOLCU TİPİ (65+ SADE MOD) VE OTURUM MODELLERİ
// -----------------------------------------------------------------------------

enum YolcuTipi { ogrenci, tam, altmisBesUstu }

extension YolcuTipiAciklama on YolcuTipi {
  String get ad => switch (this) {
        YolcuTipi.ogrenci => 'Öğrenci',
        YolcuTipi.tam => 'Tam',
        YolcuTipi.altmisBesUstu => '65 Yaş+',
      };

  String get kisaTarife => switch (this) {
        YolcuTipi.ogrenci => '₺25,00',
        YolcuTipi.tam => '₺30,00',
        YolcuTipi.altmisBesUstu => 'Ücretsiz',
      };

  bool get ucretsizMi => this == YolcuTipi.altmisBesUstu;
}

enum OturumDurumu { cikisYapildi, misafir, kayitli, yonetici }

/// Yerel demo hesap kaydı (ileride Firebase Auth ile doğrudan eşleşecek yapı).
class YerelHesap {
  final String uid;
  final String ad;
  final String eposta;
  final String telefon;
  final String okul;
  final String sifreHash;
  final String? transferPinHash;
  final YolcuTipi yolcuTipi;
  final bool sadeModAktif;
  final bool kvkkOnayli;
  final bool askidaMi;
  final DateTime kayitTarihi;

  const YerelHesap({
    required this.uid,
    required this.ad,
    required this.eposta,
    required this.telefon,
    this.okul = '',
    required this.sifreHash,
    this.transferPinHash,
    required this.yolcuTipi,
    this.sadeModAktif = false,
    this.kvkkOnayli = true,
    this.askidaMi = false,
    required this.kayitTarihi,
  });

  YerelHesap kopyala({
    String? ad,
    String? telefon,
    String? okul,
    String? sifreHash,
    String? transferPinHash,
    bool pinTemizle = false,
    YolcuTipi? yolcuTipi,
    bool? sadeModAktif,
    bool? askidaMi,
  }) {
    return YerelHesap(
      uid: uid,
      ad: ad ?? this.ad,
      eposta: eposta,
      telefon: telefon ?? this.telefon,
      okul: okul ?? this.okul,
      sifreHash: sifreHash ?? this.sifreHash,
      transferPinHash:
          pinTemizle ? null : (transferPinHash ?? this.transferPinHash),
      yolcuTipi: yolcuTipi ?? this.yolcuTipi,
      sadeModAktif: sadeModAktif ?? this.sadeModAktif,
      kvkkOnayli: kvkkOnayli,
      askidaMi: askidaMi ?? this.askidaMi,
      kayitTarihi: kayitTarihi,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'ad': ad,
        'eposta': eposta,
        'telefon': telefon,
        'okul': okul,
        'sifreHash': sifreHash,
        'transferPinHash': transferPinHash,
        'yolcuTipi': yolcuTipi.name,
        'sadeModAktif': sadeModAktif,
        'kvkkOnayli': kvkkOnayli,
        'askidaMi': askidaMi,
        'kayitTarihi': kayitTarihi.toIso8601String(),
      };

  factory YerelHesap.fromJson(Map<String, dynamic> m) {
    return YerelHesap(
      uid: m['uid'] as String,
      ad: m['ad'] as String,
      eposta: m['eposta'] as String,
      telefon: m['telefon'] as String,
      okul: (m['okul'] as String?) ?? '',
      sifreHash: m['sifreHash'] as String,
      transferPinHash: m['transferPinHash'] as String?,
      yolcuTipi: YolcuTipi.values.firstWhere(
        (t) => t.name == m['yolcuTipi'],
        orElse: () => YolcuTipi.tam,
      ),
      sadeModAktif: (m['sadeModAktif'] as bool?) ?? false,
      kvkkOnayli: (m['kvkkOnayli'] as bool?) ?? true,
      askidaMi: (m['askidaMi'] as bool?) ?? false,
      kayitTarihi: DateTime.parse(m['kayitTarihi'] as String),
    );
  }
}

/// Gerçek sefer tarifesine veya simülasyon önizlemesine göre yolda olan araç.
class CanliSeferAraci {
  final String id;
  final Hat hat;
  final bool donusMu;
  final String kalkisSaati;
  final double ilerleme;
  final String plaka;
  final int hizKms;
  final String doluluk;
  final bool simulasyonMu;

  const CanliSeferAraci({
    required this.id,
    required this.hat,
    required this.donusMu,
    required this.kalkisSaati,
    required this.ilerleme,
    required this.plaka,
    required this.hizKms,
    required this.doluluk,
    this.simulasyonMu = false,
  });
}

// -----------------------------------------------------------------------------
// ÇEVRİMDIŞI KUYRUK VE BELEDİYE YÖNETİCİ PANELİ MODELLERİ (B2 & B1)
// -----------------------------------------------------------------------------

/// İnternet bağlantısı yokken kuyruğa alınan bekleyen işlem kaydı.
class BekleyenIslem {
  final String id;
  final String tur; // 'qrBinis' veya 'geriBildirim'
  final String baslik;
  final String detay;
  final DateTime tarih;
  final double? tutar;

  const BekleyenIslem({
    required this.id,
    required this.tur,
    required this.baslik,
    required this.detay,
    required this.tarih,
    this.tutar,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'tur': tur,
        'baslik': baslik,
        'detay': detay,
        'tarih': tarih.toIso8601String(),
        'tutar': tutar,
      };

  factory BekleyenIslem.fromJson(Map<String, dynamic> m) => BekleyenIslem(
        id: m['id'] as String,
        tur: m['tur'] as String,
        baslik: m['baslik'] as String,
        detay: m['detay'] as String,
        tarih: DateTime.parse(m['tarih'] as String),
        tutar: (m['tutar'] as num?)?.toDouble(),
      );
}

enum BasvuruDurumu { beklemede, onaylandi, reddedildi }

extension BasvuruDurumuAciklama on BasvuruDurumu {
  String get etiket => switch (this) {
        BasvuruDurumu.beklemede => 'Bekliyor',
        BasvuruDurumu.onaylandi => 'Onaylandı',
        BasvuruDurumu.reddedildi => 'Reddedildi',
      };
}

/// Belediye yönetici panelinde onaylanan/reddedilen öğrenci & 65+ başvurusu.
class VizeBasvurusu {
  final String id;
  final String kullaniciUid;
  final String kullaniciAdi;
  final String eposta;
  final YolcuTipi yolcuTipi;
  final String belgeBilgisi;
  final BasvuruDurumu durum;
  final DateTime basvuruTarihi;

  const VizeBasvurusu({
    required this.id,
    required this.kullaniciUid,
    required this.kullaniciAdi,
    required this.eposta,
    required this.yolcuTipi,
    required this.belgeBilgisi,
    required this.durum,
    required this.basvuruTarihi,
  });

  VizeBasvurusu kopyala({BasvuruDurumu? durum}) => VizeBasvurusu(
        id: id,
        kullaniciUid: kullaniciUid,
        kullaniciAdi: kullaniciAdi,
        eposta: eposta,
        yolcuTipi: yolcuTipi,
        belgeBilgisi: belgeBilgisi,
        durum: durum ?? this.durum,
        basvuruTarihi: basvuruTarihi,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kullaniciUid': kullaniciUid,
        'kullaniciAdi': kullaniciAdi,
        'eposta': eposta,
        'yolcuTipi': yolcuTipi.name,
        'belgeBilgisi': belgeBilgisi,
        'durum': durum.name,
        'basvuruTarihi': basvuruTarihi.toIso8601String(),
      };

  factory VizeBasvurusu.fromJson(Map<String, dynamic> m) => VizeBasvurusu(
        id: m['id'] as String,
        kullaniciUid: m['kullaniciUid'] as String,
        kullaniciAdi: m['kullaniciAdi'] as String,
        eposta: m['eposta'] as String,
        yolcuTipi: YolcuTipi.values.firstWhere(
          (t) => t.name == m['yolcuTipi'],
          orElse: () => YolcuTipi.ogrenci,
        ),
        belgeBilgisi: m['belgeBilgisi'] as String,
        durum: BasvuruDurumu.values.firstWhere(
          (d) => d.name == m['durum'],
          orElse: () => BasvuruDurumu.beklemede,
        ),
        basvuruTarihi: DateTime.parse(m['basvuruTarihi'] as String),
      );
}

// -----------------------------------------------------------------------------
// GENİŞLETİLMİŞ YÖNETİCİ PANELİ MODELLERİ (Kart Tipi, Kayıp/Bloke, Kullanıcı Kart)
// -----------------------------------------------------------------------------

/// Belediye yöneticisinin tanımlayabildiği ve ücretlendirebildiği Gümüş Kart tipi.
class KartTipiTanimi {
  final String id;
  final String ad;
  final String aciklama;
  final double binisUcreti;
  final double aktarmaUcreti;
  final bool ucretsizMi;
  final bool vizeGerekliMi;
  final bool sadeModOnerilir;
  final bool aktif;
  final bool sistemTipiMi;
  final Color renk;

  const KartTipiTanimi({
    required this.id,
    required this.ad,
    required this.aciklama,
    required this.binisUcreti,
    required this.aktarmaUcreti,
    this.ucretsizMi = false,
    this.vizeGerekliMi = false,
    this.sadeModOnerilir = false,
    this.aktif = true,
    this.sistemTipiMi = false,
    required this.renk,
  });

  KartTipiTanimi kopyala({
    String? ad,
    String? aciklama,
    double? binisUcreti,
    double? aktarmaUcreti,
    bool? ucretsizMi,
    bool? vizeGerekliMi,
    bool? sadeModOnerilir,
    bool? aktif,
    Color? renk,
  }) =>
      KartTipiTanimi(
        id: id,
        ad: ad ?? this.ad,
        aciklama: aciklama ?? this.aciklama,
        binisUcreti: binisUcreti ?? this.binisUcreti,
        aktarmaUcreti: aktarmaUcreti ?? this.aktarmaUcreti,
        ucretsizMi: ucretsizMi ?? this.ucretsizMi,
        vizeGerekliMi: vizeGerekliMi ?? this.vizeGerekliMi,
        sadeModOnerilir: sadeModOnerilir ?? this.sadeModOnerilir,
        aktif: aktif ?? this.aktif,
        sistemTipiMi: sistemTipiMi,
        renk: renk ?? this.renk,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ad': ad,
        'aciklama': aciklama,
        'binisUcreti': binisUcreti,
        'aktarmaUcreti': aktarmaUcreti,
        'ucretsizMi': ucretsizMi,
        'vizeGerekliMi': vizeGerekliMi,
        'sadeModOnerilir': sadeModOnerilir,
        'aktif': aktif,
        'sistemTipiMi': sistemTipiMi,
        'renk': renk.toARGB32(),
      };

  factory KartTipiTanimi.fromJson(Map<String, dynamic> m) => KartTipiTanimi(
        id: m['id'] as String,
        ad: m['ad'] as String,
        aciklama: (m['aciklama'] as String?) ?? '',
        binisUcreti: (m['binisUcreti'] as num).toDouble(),
        aktarmaUcreti: (m['aktarmaUcreti'] as num).toDouble(),
        ucretsizMi: (m['ucretsizMi'] as bool?) ?? false,
        vizeGerekliMi: (m['vizeGerekliMi'] as bool?) ?? false,
        sadeModOnerilir: (m['sadeModOnerilir'] as bool?) ?? false,
        aktif: (m['aktif'] as bool?) ?? true,
        sistemTipiMi: (m['sistemTipiMi'] as bool?) ?? false,
        renk: Color((m['renk'] as num).toInt()),
      );
}

enum KayipKartDurumu { bekliyor, blokeEdildi, bakiyeAktarildi, reddedildi }

extension KayipKartDurumuAciklama on KayipKartDurumu {
  String get etiket => switch (this) {
        KayipKartDurumu.bekliyor => 'Bekliyor',
        KayipKartDurumu.blokeEdildi => 'Bloke Edildi',
        KayipKartDurumu.bakiyeAktarildi => 'Bakiye Aktarıldı',
        KayipKartDurumu.reddedildi => 'Reddedildi',
      };
}

/// Yönetici panelindeki kayıp / çalıntı / bloke kart talebi.
class KayipKartTalebi {
  final String id;
  final String kullaniciUid;
  final String kullaniciAdi;
  final String kartId;
  final String kartNo;
  final String kartEtiket;
  final String neden;
  final double talepAnindakiBakiye;
  final KayipKartDurumu durum;
  final String? yeniKartNo;
  final DateTime tarih;

  const KayipKartTalebi({
    required this.id,
    required this.kullaniciUid,
    required this.kullaniciAdi,
    required this.kartId,
    required this.kartNo,
    required this.kartEtiket,
    required this.neden,
    required this.talepAnindakiBakiye,
    required this.durum,
    this.yeniKartNo,
    required this.tarih,
  });

  KayipKartTalebi kopyala({
    KayipKartDurumu? durum,
    String? yeniKartNo,
  }) =>
      KayipKartTalebi(
        id: id,
        kullaniciUid: kullaniciUid,
        kullaniciAdi: kullaniciAdi,
        kartId: kartId,
        kartNo: kartNo,
        kartEtiket: kartEtiket,
        neden: neden,
        talepAnindakiBakiye: talepAnindakiBakiye,
        durum: durum ?? this.durum,
        yeniKartNo: yeniKartNo ?? this.yeniKartNo,
        tarih: tarih,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kullaniciUid': kullaniciUid,
        'kullaniciAdi': kullaniciAdi,
        'kartId': kartId,
        'kartNo': kartNo,
        'kartEtiket': kartEtiket,
        'neden': neden,
        'talepAnindakiBakiye': talepAnindakiBakiye,
        'durum': durum.name,
        'yeniKartNo': yeniKartNo,
        'tarih': tarih.toIso8601String(),
      };

  factory KayipKartTalebi.fromJson(Map<String, dynamic> m) => KayipKartTalebi(
        id: m['id'] as String,
        kullaniciUid: m['kullaniciUid'] as String,
        kullaniciAdi: m['kullaniciAdi'] as String,
        kartId: m['kartId'] as String,
        kartNo: m['kartNo'] as String,
        kartEtiket: m['kartEtiket'] as String,
        neden: m['neden'] as String,
        talepAnindakiBakiye: (m['talepAnindakiBakiye'] as num).toDouble(),
        durum: KayipKartDurumu.values.firstWhere(
          (d) => d.name == m['durum'],
          orElse: () => KayipKartDurumu.bekliyor,
        ),
        yeniKartNo: m['yeniKartNo'] as String?,
        tarih: DateTime.parse(m['tarih'] as String),
      );
}

/// Yönetici görünümünde bir kullanıcı hesabı ile ona bağlı kart eşleşmesi.
class YoneticiKartKaydi {
  final YerelHesap hesap;
  final GumusKartModel kart;

  const YoneticiKartKaydi({
    required this.hesap,
    required this.kart,
  });
}
