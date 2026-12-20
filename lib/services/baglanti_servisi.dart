import 'package:http/http.dart' as http;

/// Uygulamanın gerçek internet erişimini hafif bir HTTP isteğiyle kontrol eder.
/// Ek paket gerektirmediği için Android, iOS ve Web/Wasm'da sorunsuz çalışır.
class BaglantiServisi {
  static final Uri _kontrolEndpoint = Uri.parse(
    'https://api.open-meteo.com/v1/forecast'
    '?latitude=40.4601&longitude=39.4808&current=temperature_2m',
  );

  static Future<bool> internetVarMi() async {
    try {
      final yanit = await http
          .get(_kontrolEndpoint)
          .timeout(const Duration(seconds: 4));
      return yanit.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
