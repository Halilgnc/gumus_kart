part of '../ulasim_provider.dart';

// Çevrimdışı mod, bağlantı kontrolü ve bekleyen işlem kuyruğu yönetimi (B2).
extension CevrimdisiYonetimiExtension on UlasimProvider {
  /// Gerçek internet erişimini kontrol eder; bağlantı geri gelirse kuyruğu senkronize eder.
  Future<bool> baglantiKontrolEt() async {
    final varMi = await BaglantiServisi.internetVarMi();
    final onceki = _gercekCevrimdisi;
    _gercekCevrimdisi = !varMi;
    if (varMi && !_cevrimdisiSimulasyon && _bekleyenIslemler.isNotEmpty) {
      bekleyenIslemleriSenkronizeEt();
    } else if (onceki != _gercekCevrimdisi) {
      _bildir();
    }
    return varMi;
  }

  /// Sunum ve test için çevrimdışı modu elle açıp kapatır.
  /// Kapatıldığında çevrimiçiyse bekleyen işlemleri senkronize eder ve sayıyı döndürür.
  Future<int> cevrimdisiSimulasyonDegistir(bool aktif) async {
    _cevrimdisiSimulasyon = aktif;
    var senkronSayisi = 0;
    if (!aktif && !cevrimdisiMi && _bekleyenIslemler.isNotEmpty) {
      senkronSayisi = bekleyenIslemleriSenkronizeEt();
    } else {
      _bildir();
    }
    await _kaydet();
    if (!aktif) {
      unawaited(havaDurumuYenile());
    }
    return senkronSayisi;
  }

  /// Kuyruktaki bekleyen çevrimdışı işlemleri senkronize edip temizler.
  int bekleyenIslemleriSenkronizeEt() {
    if (cevrimdisiMi || _bekleyenIslemler.isEmpty) return 0;
    final sayi = _bekleyenIslemler.length;
    _bekleyenIslemler.clear();
    _bildir();
    _kaydet();
    return sayi;
  }
}
