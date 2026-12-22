import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Tek yönlü tuzlu 64-bit (iki 32-bit şeritli, Web/JS ve Android uyumlu) özet.
String guvenliOzet(String ham, {String tuz = 'gumuskart29'}) {
  final veri = '$tuz::$ham::$tuz';
  var h1 = 0x1505a3b7;
  var h2 = 0x5bd1e995;
  for (final kod in veri.codeUnits) {
    h1 = ((h1 * 33) ^ kod) & 0xffffffff;
    h2 = ((h2 * 65599) + kod + 17) & 0xffffffff;
  }
  return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
}

/// Telefon hafızasında çalışan çoklu hesap deposu (ileride Firebase Auth ile değiştirilebilir).
class YerelHesapServisi {
  static const String _hesaplarKey = 'kayitliHesaplar';
  static const String demoUid = 'demo_elif';
  static const String demoEposta = 'elif@gumushane.edu.tr';
  static const String demoSifre = '123456';

  static YerelHesap demoHesapOlustur() => YerelHesap(
        uid: demoUid,
        ad: 'Elif',
        eposta: demoEposta,
        telefon: '+90 535 029 29 29',
        okul: 'Gümüşhane Üniversitesi · Mühendislik Fak.',
        sifreHash: guvenliOzet(demoSifre),
        yolcuTipi: YolcuTipi.ogrenci,
        sadeModAktif: false,
        kvkkOnayli: true,
        kayitTarihi: DateTime(2026, 12, 1),
      );

  static List<YerelHesap> ekDemoHesaplar() => [
        YerelHesap(
          uid: 'usr_demo_65',
          ad: 'Mehmet Demir',
          eposta: 'mehmet.demir@ornek.com',
          telefon: '+90 532 029 65 65',
          sifreHash: guvenliOzet(demoSifre),
          yolcuTipi: YolcuTipi.altmisBesUstu,
          sadeModAktif: true,
          kvkkOnayli: true,
          kayitTarihi: DateTime(2026, 11, 20),
        ),
        YerelHesap(
          uid: 'usr_demo_ogr2',
          ad: 'Zeynep Kaya',
          eposta: 'zeynep.kaya@gumushane.edu.tr',
          telefon: '+90 534 029 48 21',
          okul: 'Gümüşhane Üniversitesi · Sağlık Bilimleri Fak.',
          sifreHash: guvenliOzet(demoSifre),
          yolcuTipi: YolcuTipi.ogrenci,
          sadeModAktif: false,
          kvkkOnayli: true,
          kayitTarihi: DateTime(2026, 11, 28),
        ),
      ];

  static Future<List<YerelHesap>> hesaplariYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_hesaplarKey);
    if (jsonList == null) {
      final ilkListe = [demoHesapOlustur(), ...ekDemoHesaplar()];
      await hesaplariKaydet(ilkListe);
      return ilkListe;
    }
    return jsonList
        .map(
          (s) => YerelHesap.fromJson(jsonDecode(s) as Map<String, dynamic>),
        )
        .toList();
  }

  static Future<void> hesaplariKaydet(List<YerelHesap> hesaplar) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _hesaplarKey,
      hesaplar.map((h) => jsonEncode(h.toJson())).toList(),
    );
  }
}
