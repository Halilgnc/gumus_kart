import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Gümüşhane anlık hava durumu ve buzlanma riski bilgisi.
class GumusHavaDurumu {
  final double sicaklik;
  final double hissedilen;
  final int wmoKodu;
  final double ruzgarKmh;
  final bool canliVeri;

  const GumusHavaDurumu({
    required this.sicaklik,
    required this.hissedilen,
    required this.wmoKodu,
    required this.ruzgarKmh,
    this.canliVeri = true,
  });

  String get durumMetni {
    if (wmoKodu == 0) return 'Açık';
    if (wmoKodu >= 1 && wmoKodu <= 3) return 'Parçalı Bulutlu';
    if (wmoKodu == 45 || wmoKodu == 48) return 'Sisli';
    if (const {56, 57, 66, 67}.contains(wmoKodu)) return 'Dondurucu Yağmur';
    if ((wmoKodu >= 51 && wmoKodu <= 65) || (wmoKodu >= 80 && wmoKodu <= 82)) {
      return 'Yağmurlu';
    }
    if ((wmoKodu >= 71 && wmoKodu <= 77) || wmoKodu == 85 || wmoKodu == 86) {
      return 'Kar Yağışlı';
    }
    if (wmoKodu >= 95 && wmoKodu <= 99) return 'Gök Gürültülü';
    return 'Bulutlu';
  }

  IconData get ikon {
    if (wmoKodu == 0) return Icons.wb_sunny_rounded;
    if (wmoKodu >= 1 && wmoKodu <= 3) return Icons.wb_cloudy_outlined;
    if (wmoKodu == 45 || wmoKodu == 48) return Icons.foggy;
    if (const {56, 57, 66, 67, 71, 73, 75, 77, 85, 86}.contains(wmoKodu)) {
      return Icons.ac_unit_rounded;
    }
    if ((wmoKodu >= 51 && wmoKodu <= 65) || (wmoKodu >= 80 && wmoKodu <= 82)) {
      return Icons.grain_rounded;
    }
    if (wmoKodu >= 95 && wmoKodu <= 99) return Icons.thunderstorm_outlined;
    return Icons.cloud_outlined;
  }

  bool get buzlanmaRiski =>
      sicaklik <= 2.5 ||
      const {56, 57, 66, 67, 71, 73, 75, 77, 85, 86}.contains(wmoKodu);

  String get ulasimNotu => buzlanmaRiski
      ? 'Buzlanma & kış uyarısı: Bağlarbaşı ve 2. Etap TOKİ rampalarında 3-5 dk gecikme olabilir.'
      : 'Şehir içi güzergahlarda hava kaynaklı gecikme beklenmiyor.';
}

/// Open-Meteo üzerinden ücretsiz ve anahtarsız Gümüşhane anlık hava durumu servisi.
class HavaServisi {
  static final Uri _endpoint = Uri.parse(
    'https://api.open-meteo.com/v1/forecast'
    '?latitude=40.4601&longitude=39.4808'
    '&current=temperature_2m,apparent_temperature,weather_code,wind_speed_10m'
    '&timezone=Europe%2FIstanbul',
  );

  static const GumusHavaDurumu _varsayilan = GumusHavaDurumu(
    sicaklik: 1.5,
    hissedilen: -1.0,
    wmoKodu: 71,
    ruzgarKmh: 11,
    canliVeri: false,
  );

  static Future<GumusHavaDurumu> gumushaneHavaGetir() async {
    try {
      final yanit =
          await http.get(_endpoint).timeout(const Duration(seconds: 6));
      if (yanit.statusCode != 200) return _varsayilan;

      final json = jsonDecode(yanit.body) as Map<String, dynamic>;
      final current = json['current'] as Map<String, dynamic>?;
      if (current == null) return _varsayilan;

      return GumusHavaDurumu(
        sicaklik: (current['temperature_2m'] as num).toDouble(),
        hissedilen: (current['apparent_temperature'] as num).toDouble(),
        wmoKodu: (current['weather_code'] as num).toInt(),
        ruzgarKmh: (current['wind_speed_10m'] as num).toDouble(),
        canliVeri: true,
      );
    } catch (_) {
      return _varsayilan;
    }
  }
}
