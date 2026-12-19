import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../widgets/ortak.dart';

/// Telefonun yerel bildirim çubuğuna düşük bakiye uyarıları gönderir.
class BildirimServisi {
  static const MethodChannel _kanal =
      MethodChannel('com.gumushane.gumushane_ulasim/bildirim');

  /// Birim testlerinde bildirim tetiklenmesini yakalamak için opsiyonel kanca.
  @visibleForTesting
  static void Function(String baslik, String mesaj)? testDinleyici;

  static Future<void> izinIste() async {
    if (kIsWeb) return;
    try {
      await _kanal.invokeMethod<void>('izinIste');
    } on MissingPluginException {
      // Test veya desteklenmeyen platformlarda sessizce yok say.
    } on PlatformException {
      // İzin isteği başarısız olursa uygulamayı durdurma.
    }
  }

  static Future<void> dusukBakiyeBildirimiGonder({
    required String kartAdi,
    required double bakiye,
    required double tekBinisUcreti,
  }) async {
    const baslik = 'Gümüş Kart · Düşük Bakiye Uyarısı';
    final mesaj =
        '$kartAdi kartınızda ${tlFormatla(bakiye)} kaldı (1 biniş: ${tlFormatla(tekBinisUcreti)}). Yolda kalmamak için bakiye yükleyin.';

    testDinleyici?.call(baslik, mesaj);
    if (kIsWeb) return;

    try {
      await _kanal.invokeMethod<bool>('bildirimGoster', {
        'id': 2901,
        'baslik': baslik,
        'mesaj': mesaj,
      });
    } on MissingPluginException {
      // Widget test ortamında MethodChannel yok.
    } on PlatformException {
      // Bildirim izni reddedilmişse sessizce geç.
    }
  }
}
