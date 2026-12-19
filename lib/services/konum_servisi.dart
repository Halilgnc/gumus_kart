import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Telefonun GPS konumunu almak için küçük bir yardımcı sınıf.
class KonumServisi {
  /// Konumu döndürür. İzin yoksa ya da GPS kapalıysa açıklayıcı bir
  /// hata mesajıyla [KonumHatasi] fırlatır.
  static Future<LatLng> mevcutKonum() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw KonumHatasi('Konum servisi kapalı. Lütfen GPS\'i açın.');
    }

    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied) {
      throw KonumHatasi('Konum izni verilmedi.');
    }
    if (izin == LocationPermission.deniedForever) {
      throw KonumHatasi(
          'Konum izni kalıcı olarak reddedildi. Ayarlardan izin verebilirsiniz.');
    }

    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    return LatLng(p.latitude, p.longitude);
  }
}

class KonumHatasi implements Exception {
  final String mesaj;
  KonumHatasi(this.mesaj);

  @override
  String toString() => mesaj;
}
