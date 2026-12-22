import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../theme/gumus_tema.dart';
import 'ortak.dart';

/// Harita görünüm katmanı modları (Apple / Google Haritalar kalitesinde).
enum HaritaKatmanTipi { standart, uydu, arazi, gece }

extension HaritaKatmanTipiBilgi on HaritaKatmanTipi {
  String get etiket => switch (this) {
        HaritaKatmanTipi.standart => 'Sokak HD',
        HaritaKatmanTipi.uydu => 'Uydu',
        HaritaKatmanTipi.arazi => 'Arazi 3B',
        HaritaKatmanTipi.gece => 'Gece',
      };

  String get kisaEtiket => switch (this) {
        HaritaKatmanTipi.standart => 'Sokak',
        HaritaKatmanTipi.uydu => 'Uydu',
        HaritaKatmanTipi.arazi => 'Arazi',
        HaritaKatmanTipi.gece => 'Gece',
      };

  String get aciklama => switch (this) {
        HaritaKatmanTipi.standart =>
          'Retina HD cadde, mahalle ve toplu taşıma görünümü',
        HaritaKatmanTipi.uydu =>
          'Yüksek çözünürlüklü uydu görüntüsü ve cadde etiketleri',
        HaritaKatmanTipi.arazi =>
          'Harşit Vadisi ve Gümüşhane dağ yükselti konturları',
        HaritaKatmanTipi.gece =>
          'Karanlık mod uyumlu, göz yormayan gece haritası',
      };

  IconData get ikon => switch (this) {
        HaritaKatmanTipi.standart => Icons.map_outlined,
        HaritaKatmanTipi.uydu => Icons.satellite_alt_rounded,
        HaritaKatmanTipi.arazi => Icons.terrain_rounded,
        HaritaKatmanTipi.gece => Icons.nights_stay_outlined,
      };

  /// Harita zemininin koyu tonlu olup olmadığını belirtir (etiket/kontrast için).
  bool get koyuZeminMi =>
      this == HaritaKatmanTipi.uydu || this == HaritaKatmanTipi.gece;

  Color get onizlemeRengi => switch (this) {
        HaritaKatmanTipi.standart => const Color(0xFFF3EFEA),
        HaritaKatmanTipi.uydu => const Color(0xFF1B3A2B),
        HaritaKatmanTipi.arazi => const Color(0xFFDDE5CE),
        HaritaKatmanTipi.gece => const Color(0xFF171923),
      };
}

/// Kullanıcı elle bir katman seçmediyse uygulama temasına göre
/// açık modda `standart`, karanlık modda otomatik `gece` katmanını döndürür.
HaritaKatmanTipi varsayilanHaritaKatmani(
  BuildContext context, {
  HaritaKatmanTipi? kullaniciSecimi,
}) {
  if (kullaniciSecimi != null) return kullaniciSecimi;
  return GumusTema.karanlikMi(context)
      ? HaritaKatmanTipi.gece
      : HaritaKatmanTipi.standart;
}

const String _paketAdi = 'com.gumushane.gumushane_ulasim';

/// Gece modu harita karoları için 180° ton korumalı (nehirler gece mavisi,
/// parklar koyu yeşil, yazılar gümüş-beyaz, zemin koyu arduvaz) renk matrisi.
const ColorFilter _geceHaritaRenkFiltresi = ColorFilter.matrix(<double>[
  0.488, -1.215, -0.122, 0, 237, // R
  -0.362, -0.365, -0.122, 0, 240, // G
  -0.362, -1.215, 0.728, 0, 249, // B
  0, 0, 0, 1, 0, // A
]);

/// Seçili [HaritaKatmanTipi] için yüksek çözünürlüklü `TileLayer` listesini
/// ve harita veri kaynağı atfını döndürür.
List<Widget> haritaKatmanlariOlustur(
  HaritaKatmanTipi tip, {
  bool atifGoster = true,
  Alignment atifHizasi = Alignment.bottomRight,
}) {
  final katmanlar = switch (tip) {
    HaritaKatmanTipi.standart => <Widget>[
        TileLayer(
          key: const ValueKey('gumus_tile_standart'),
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          maxNativeZoom: 19,
          userAgentPackageName: _paketAdi,
        ),
      ],
    HaritaKatmanTipi.uydu => <Widget>[
        TileLayer(
          key: const ValueKey('gumus_tile_uydu_imagery'),
          urlTemplate:
              'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
          maxNativeZoom: 18,
          userAgentPackageName: _paketAdi,
        ),
        TileLayer(
          key: const ValueKey('gumus_tile_uydu_ulasim'),
          urlTemplate:
              'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}',
          maxNativeZoom: 18,
          userAgentPackageName: _paketAdi,
        ),
        TileLayer(
          key: const ValueKey('gumus_tile_uydu_etiket'),
          urlTemplate:
              'https://services.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
          maxNativeZoom: 18,
          userAgentPackageName: _paketAdi,
        ),
      ],
    HaritaKatmanTipi.arazi => <Widget>[
        TileLayer(
          key: const ValueKey('gumus_tile_arazi'),
          urlTemplate:
              'https://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}',
          maxNativeZoom: 18,
          userAgentPackageName: _paketAdi,
        ),
      ],
    HaritaKatmanTipi.gece => <Widget>[
        ColorFiltered(
          key: const ValueKey('gumus_tile_gece_filtre'),
          colorFilter: _geceHaritaRenkFiltresi,
          child: TileLayer(
            key: const ValueKey('gumus_tile_gece'),
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            maxNativeZoom: 19,
            userAgentPackageName: _paketAdi,
          ),
        ),
      ],
  };

  if (atifGoster) {
    katmanlar.add(haritaAtfi(tip: tip, hiza: atifHizasi));
  }
  return katmanlar;
}

/// Harita veri sağlayıcı atıf katmanı (`© OpenStreetMap · Esri`).
Widget haritaAtfi({
  HaritaKatmanTipi tip = HaritaKatmanTipi.standart,
  Alignment hiza = Alignment.bottomRight,
}) {
  final koyu = tip.koyuZeminMi;
  return SimpleAttributionLayer(
    alignment: hiza,
    backgroundColor: koyu
        ? const Color(0xAA0F172A)
        : const Color(0xCCFFFFFF),
    foregroundColor: koyu
        ? const Color(0xFFE2E8F0)
        : const Color(0xFF475569),
    builder: (context) => const Text(
      '© OpenStreetMap · Esri',
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
    ),
  );
}

// Geriye dönük uyumluluk yardımcıları
TileLayer osmKatmani() => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      maxNativeZoom: 19,
      userAgentPackageName: _paketAdi,
    );

Widget osmAtfi() => haritaAtfi();

/// Durak adını harita üstü hap etiketi için kısaltır.
String _kisaDurakAdi(String ad) {
  final parantez = ad.indexOf('(');
  final temiz = (parantez > 0 ? ad.substring(0, parantez) : ad).trim();
  return temiz.replaceAll(' Durağı', '').replaceAll(' Mahallesi', ' Mah.');
}

/// Gerçekçi toplu taşıma durak pini + opsiyonel durak adı hap etiketi.
/// Pin merkezi her zaman tam `durak.konum` koordinatına hizalanır.
Marker durakIsaretcisi(
  Durak durak, {
  Color renk = GumusTema.turuncu,
  bool secili = false,
  bool etiketGoster = false,
  bool koyuHarita = false,
  VoidCallback? onTap,
}) {
  final etiketVar = etiketGoster || secili;
  final rozetBoyut = secili ? 34.0 : 26.0;

  return Marker(
    point: durak.konum,
    width: etiketVar ? 136 : 42,
    height: etiketVar ? 76 : 42,
    alignment: Alignment.center,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Seçili durak vurgu halkası
          if (secili)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: renk.withValues(alpha: 0.22),
                border: Border.all(
                  color: renk.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
            ),

          // Tam merkezde durak rozeti
          Container(
            width: rozetBoyut,
            height: rozetBoyut,
            decoration: BoxDecoration(
              color: secili ? renk : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: secili ? Colors.white : renk,
                width: secili ? 2.8 : 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  blurRadius: secili ? 10 : 6,
                  color: Colors.black.withValues(alpha: 0.28),
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.directions_bus_filled_rounded,
              size: rozetBoyut * 0.52,
              color: secili ? Colors.white : renk,
            ),
          ),

          // Alt kısımda kompakt durak adı hapı
          if (etiketVar)
            Positioned(
              top: 38 + (secili ? 4 : 0),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 132),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: secili
                      ? renk
                      : (koyuHarita
                          ? const Color(0xE61E293B)
                          : const Color(0xF2FFFFFF)),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: secili
                        ? Colors.white.withValues(alpha: 0.85)
                        : (koyuHarita
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0)),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 5,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                child: Text(
                  _kisaDurakAdi(durak.ad),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: secili
                        ? Colors.white
                        : (koyuHarita
                            ? const Color(0xFFF8FAFC)
                            : const Color(0xFF1E293B)),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Apple / Google Haritalar tarzı nabızlı mavi "Konumum" GPS noktası.
Marker kullaniciKonumIsaretcisi(
  LatLng konum, {
  double nabiz = 0.5, // 0.0 .. 1.0
  VoidCallback? onTap,
}) {
  final disCap = 28.0 + (nabiz * 16.0);
  final disOpaklik = (0.30 * (1.0 - nabiz * 0.65)).clamp(0.08, 0.32);

  return Marker(
    point: konum,
    width: 48,
    height: 48,
    alignment: Alignment.center,
    child: GestureDetector(
      onTap: onTap,
      child: Tooltip(
        message: 'Mevcut konumunuz',
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: disCap,
              height: disCap,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2563EB).withValues(alpha: disOpaklik),
              ),
            ),
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.8),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.45),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Sağ kenarda yüzen harita kontrol çubuğu:
/// Katman seçici + Yakınlaştır (`+`/`-`) + Konumuma Odakla + Rotayı Sığdır.
class HaritaKontrolCubugu extends StatelessWidget {
  final HaritaKatmanTipi aktifKatman;
  final ValueChanged<HaritaKatmanTipi> onKatmanDegisti;
  final VoidCallback onYakinlastir;
  final VoidCallback onUzaklastir;
  final VoidCallback onKonumumaOdakla;
  final VoidCallback? onRotayiSigdir;

  const HaritaKontrolCubugu({
    super.key,
    required this.aktifKatman,
    required this.onKatmanDegisti,
    required this.onYakinlastir,
    required this.onUzaklastir,
    required this.onKonumumaOdakla,
    this.onRotayiSigdir,
  });

  @override
  Widget build(BuildContext context) {
    final kartRenk = GumusTema.kartRengi(context).withValues(alpha: 0.94);
    final kenarRenk = GumusTema.kenarlikRengi(context);
    final ikonRenk = GumusTema.metinAnaRengi(context);

    BoxDecoration kutuDekor() => BoxDecoration(
          color: kartRenk,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kenarRenk),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Harita katman seçici butonu
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => haritaKatmanSeciciAc(
              context,
              aktif: aktifKatman,
              onSecildi: onKatmanDegisti,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: kutuDekor(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    aktifKatman.ikon,
                    size: 20,
                    color: GumusTema.turuncu,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    aktifKatman.kisaEtiket,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: ikonRenk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // + / - Yakınlaştırma grubu
        Container(
          width: 42,
          decoration: kutuDekor(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _KontrolIkonButon(
                ikon: Icons.add_rounded,
                ipucu: 'Yakınlaştır',
                renk: ikonRenk,
                ustYuvarlak: true,
                onTap: onYakinlastir,
              ),
              Divider(height: 1, thickness: 1, color: kenarRenk),
              _KontrolIkonButon(
                ikon: Icons.remove_rounded,
                ipucu: 'Uzaklaştır',
                renk: ikonRenk,
                altYuvarlak: true,
                onTap: onUzaklastir,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Konumuma odakla GPS butonu
        Container(
          width: 42,
          decoration: kutuDekor(),
          child: _KontrolIkonButon(
            ikon: Icons.my_location_rounded,
            ipucu: 'Konumuma odakla',
            renk: const Color(0xFF2563EB),
            ustYuvarlak: true,
            altYuvarlak: onRotayiSigdir == null,
            onTap: onKonumumaOdakla,
          ),
        ),

        if (onRotayiSigdir != null) ...[
          const SizedBox(height: 8),
          Container(
            width: 42,
            decoration: kutuDekor(),
            child: _KontrolIkonButon(
              ikon: Icons.route_rounded,
              ipucu: 'Tüm güzergahı sığdır',
              renk: GumusTema.turuncu,
              ustYuvarlak: true,
              altYuvarlak: true,
              onTap: onRotayiSigdir!,
            ),
          ),
        ],
      ],
    );
  }
}

class _KontrolIkonButon extends StatelessWidget {
  final IconData ikon;
  final String ipucu;
  final Color renk;
  final bool ustYuvarlak;
  final bool altYuvarlak;
  final VoidCallback onTap;

  const _KontrolIkonButon({
    required this.ikon,
    required this.ipucu,
    required this.renk,
    this.ustYuvarlak = false,
    this.altYuvarlak = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: ipucu,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.vertical(
            top: ustYuvarlak ? const Radius.circular(14) : Radius.zero,
            bottom: altYuvarlak ? const Radius.circular(14) : Radius.zero,
          ),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 40,
            child: Icon(ikon, size: 20, color: renk),
          ),
        ),
      ),
    );
  }
}

/// Kompakt harita kartlarının köşesinde kullanılan hızlı katman seçici hap.
class HaritaHizliKatmanSecici extends StatelessWidget {
  final HaritaKatmanTipi aktif;
  final ValueChanged<HaritaKatmanTipi> onSecildi;
  final List<HaritaKatmanTipi> secenekler;

  const HaritaHizliKatmanSecici({
    super.key,
    required this.aktif,
    required this.onSecildi,
    this.secenekler = const [
      HaritaKatmanTipi.standart,
      HaritaKatmanTipi.uydu,
      HaritaKatmanTipi.arazi,
      HaritaKatmanTipi.gece,
    ],
  });

  @override
  Widget build(BuildContext context) {
    final kartRenk = GumusTema.kartRengi(context).withValues(alpha: 0.92);
    final kenarRenk = GumusTema.kenarlikRengi(context);
    final metinRenk = GumusTema.metinAnaRengi(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: kartRenk,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kenarRenk),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: secenekler.map((tip) {
          final secili = tip == aktif;
          return GestureDetector(
            onTap: () => onSecildi(tip),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: secili ? GumusTema.turuncu : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    tip.ikon,
                    size: 13.5,
                    color: secili ? Colors.white : GumusTema.turuncu,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    tip.kisaEtiket,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: secili ? Colors.white : metinRenk,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Apple / Google Haritalar stilinde 4 modlu harita görünümü seçim penceresi.
Future<void> haritaKatmanSeciciAc(
  BuildContext context, {
  required HaritaKatmanTipi aktif,
  required ValueChanged<HaritaKatmanTipi> onSecildi,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: GumusTema.kartRengi(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final metinAna = GumusTema.metinAnaRengi(ctx);
      final metinIkincil = GumusTema.metinIkincilRengi(ctx);
      final kenarlik = GumusTema.kenarlikRengi(ctx);

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: kenarlik,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.layers_rounded,
                    color: GumusTema.turuncu,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Harita Görünümü',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: metinAna,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Gümüşhane ulaşım ağını sokak, hibrit uydu, arazi veya gece modunda inceleyin.',
                style: TextStyle(fontSize: 12.5, color: metinIkincil),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.75,
                children: HaritaKatmanTipi.values.map((tip) {
                  final secili = tip == aktif;
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      onSecildi(tip);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: secili
                            ? GumusTema.seftaliRengi(ctx)
                            : GumusTema.arkaPlanRengi(ctx),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: secili ? GumusTema.turuncu : kenarlik,
                          width: secili ? 1.8 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: tip.onizlemeRengi,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: Colors.black.withValues(alpha: 0.12),
                                  ),
                                ),
                                child: Icon(
                                  tip.ikon,
                                  size: 17,
                                  color: tip.koyuZeminMi
                                      ? Colors.white
                                      : GumusTema.turuncu,
                                ),
                              ),
                              const Spacer(),
                              if (secili)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: GumusTema.turuncu,
                                  size: 20,
                                ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tip.etiket,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: metinAna,
                                ),
                              ),
                              Text(
                                tip.aciklama,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: metinIkincil,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Cihazın Apple (iOS / macOS) olup olmadığını döndürür.
bool appleCihaziMi(BuildContext c) {
  final platform = Theme.of(c).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// Google Haritalar URL'si üretir ([yuruyus] true ise yürüyüş yol tarifi).
Uri googleHaritaUri(LatLng k, {bool yuruyus = false}) {
  final lat = k.latitude.toStringAsFixed(6);
  final lng = k.longitude.toStringAsFixed(6);
  if (yuruyus) {
    return Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=walking',
    );
  }
  return Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
}

/// Apple Haritalar URL'si üretir ([yuruyus] true ise yürüyüş yol tarifi).
Uri appleHaritaUri(LatLng k, String etiket, {bool yuruyus = false}) {
  final lat = k.latitude.toStringAsFixed(6);
  final lng = k.longitude.toStringAsFixed(6);
  if (yuruyus) {
    return Uri.parse('https://maps.apple.com/?daddr=$lat,$lng&dirflg=w');
  }
  final etiketKodlu = Uri.encodeComponent(etiket);
  return Uri.parse('https://maps.apple.com/?ll=$lat,$lng&q=$etiketKodlu');
}

/// Verilen bağlantıyı önce dış harita uygulamasında açmayı dener; yüklü değilse
/// uygulama içi veya varsayılan tarayıcıya düşer; hiçbiri açılamazsa panoya kopyalar.
Future<void> disHaritadaAc(BuildContext context, Uri uri) async {
  const modlar = [
    LaunchMode.externalApplication,
    LaunchMode.inAppBrowserView,
    LaunchMode.platformDefault,
  ];
  for (final mod in modlar) {
    try {
      final acildi = await launchUrl(uri, mode: mod);
      if (acildi) return;
    } catch (_) {
      // Sonraki açma yöntemini dene.
    }
  }
  await Clipboard.setData(ClipboardData(text: uri.toString()));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Harita açılamadı, bağlantı panoya kopyalandı'),
    ),
  );
}

/// Sistem paylaşım menüsünü açar; desteklenmiyorsa metni panoya kopyalar.
Future<void> metinPaylas(
  BuildContext context,
  String metin, {
  String? konu,
}) async {
  try {
    final sonuc = await SharePlus.instance.share(
      ShareParams(text: metin, subject: konu),
    );
    if (sonuc.status == ShareResultStatus.unavailable) {
      throw Exception('unavailable');
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: metin));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Paylaşım metni panoya kopyalandı'),
      ),
    );
  }
}

/// Dış harita uygulamalarında (Google Haritalar / Apple Haritalar) konumu
/// doğrudan açma, yürüyüş tarifi alma ve paylaşma penceresi.
Future<void> disHaritaPaylasimAc(
  BuildContext context, {
  required String baslik,
  String? altBaslik,
  required LatLng konum,
}) async {
  final lat = konum.latitude.toStringAsFixed(5);
  final lng = konum.longitude.toStringAsFixed(5);
  final koordinatMetni = '$lat, $lng';
  final googleUri = googleHaritaUri(konum);
  final appleUri = appleHaritaUri(konum, baslik);
  final appleMi = appleCihaziMi(context);
  final yuruyusUri = appleMi
      ? appleHaritaUri(konum, baslik, yuruyus: true)
      : googleHaritaUri(konum, yuruyus: true);
  final paylasMetni = altBaslik != null && altBaslik.trim().isNotEmpty
      ? '📍 $baslik\n$altBaslik\nGoogle Haritalar: $googleUri'
      : '📍 $baslik\nGoogle Haritalar: $googleUri';

  Future<void> kopyala(BuildContext sheetCtx) async {
    await Clipboard.setData(ClipboardData(text: koordinatMetni));
    if (!context.mounted) return;
    Navigator.pop(sheetCtx);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('GPS koordinatı panoya kopyalandı: $koordinatMetni'),
      ),
    );
  }

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: GumusTema.kartRengi(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final metinAna = GumusTema.metinAnaRengi(ctx);
      final metinIkincil = GumusTema.metinIkincilRengi(ctx);
      final kenarlik = GumusTema.kenarlikRengi(ctx);

      final googleSatiri = _PaylasSatiri(
        ikon: Icons.map_rounded,
        baslik: "Google Haritalar'da aç",
        altBaslik: "Konumu Google Maps'te gösterir",
        onTap: () {
          Navigator.pop(ctx);
          disHaritadaAc(context, googleUri);
        },
      );
      final appleSatiri = _PaylasSatiri(
        ikon: Icons.explore_rounded,
        baslik: "Apple Haritalar'da aç",
        altBaslik: 'iPhone / iPad Apple Haritalar',
        onTap: () {
          Navigator.pop(ctx);
          disHaritadaAc(context, appleUri);
        },
      );

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: kenarlik,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                baslik,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: metinAna,
                ),
              ),
              if (altBaslik != null) ...[
                const SizedBox(height: 2),
                Text(
                  altBaslik,
                  style: TextStyle(fontSize: 12.5, color: metinIkincil),
                ),
              ],
              const SizedBox(height: 14),
              if (appleMi) ...[
                appleSatiri,
                const SizedBox(height: 8),
                googleSatiri,
              ] else ...[
                googleSatiri,
                const SizedBox(height: 8),
                appleSatiri,
              ],
              const SizedBox(height: 8),
              _PaylasSatiri(
                ikon: Icons.directions_walk_rounded,
                baslik: 'Yürüyerek yol tarifi al',
                altBaslik: 'Bulunduğun yerden buraya yürüyüş rotası',
                onTap: () {
                  Navigator.pop(ctx);
                  disHaritadaAc(context, yuruyusUri);
                },
              ),
              const SizedBox(height: 8),
              _PaylasSatiri(
                ikon: Icons.share_rounded,
                baslik: 'Konumu paylaş',
                altBaslik: 'WhatsApp, SMS veya diğer uygulamalarla gönder',
                sagIkon: Icons.ios_share_rounded,
                onTap: () {
                  Navigator.pop(ctx);
                  metinPaylas(context, paylasMetni, konu: baslik);
                },
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton.icon(
                  onPressed: () => kopyala(ctx),
                  icon: Icon(
                    Icons.copy_rounded,
                    size: 15,
                    color: metinIkincil,
                  ),
                  label: Text(
                    'Koordinatı kopyala ($koordinatMetni)',
                    style: TextStyle(
                      fontSize: 12,
                      color: metinIkincil,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PaylasSatiri extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String altBaslik;
  final VoidCallback onTap;
  final IconData sagIkon;

  const _PaylasSatiri({
    required this.ikon,
    required this.baslik,
    required this.altBaslik,
    required this.onTap,
    this.sagIkon = Icons.open_in_new_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return GumusBasmaEfekti(
      basiliOlcek: 0.97,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: GumusTema.arkaPlanRengi(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: GumusTema.kenarlikRengi(context)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: GumusTema.seftaliRengi(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(ikon, color: GumusTema.turuncu, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baslik,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  Text(
                    altBaslik,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: GumusTema.metinIkincilRengi(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              sagIkon,
              size: 17,
              color: GumusTema.metinIkincilRengi(context),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
