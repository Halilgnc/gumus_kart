import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../data/ornek_veri.dart';
import '../models/models.dart';
import '../services/konum_servisi.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/harita_ortak.dart';
import '../widgets/ortak.dart';

/// Fiziksel Gümüş Kart dolum bayileri, 7/24 kiosklar ve kart merkezleri.
/// Gerçekçi sokak/uydu/gece harita önizlemesi ve tam karanlık mod uyumu içerir.
class DolumNoktalariEkrani extends StatefulWidget {
  const DolumNoktalariEkrani({super.key});

  @override
  State<DolumNoktalariEkrani> createState() => _DolumNoktalariEkraniState();
}

class _DolumNoktalariEkraniState extends State<DolumNoktalariEkrani> {
  final MapController _harita = MapController();
  DolumNoktasiTipi? _filtre;
  String? _seciliId;
  HaritaKatmanTipi? _kullaniciKatmani;

  Future<void> _konumaOdakla(UlasimProvider provider) async {
    try {
      final konum = await KonumServisi.mevcutKonum();
      provider.konumGuncelle(konum);
      if (!mounted) return;
      _harita.move(konum, 15.5);
    } on KonumHatasi catch (_) {
      if (!mounted) return;
      _harita.move(provider.kullaniciKonumu, 14.8);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final aktifKatman = varsayilanHaritaKatmani(
      context,
      kullaniciSecimi: _kullaniciKatmani,
    );
    final noktalar = provider.siraliDolumNoktalari(tipFiltresi: _filtre);
    final simdi = DateTime.now();

    final seciliNokta = _seciliId != null &&
            noktalar.any((n) => n.id == _seciliId)
        ? noktalar.firstWhere((n) => n.id == _seciliId)
        : null;

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: Column(
        children: [
          GumusUstBaslik(
            ustYazi: 'KİOSK & BAYİLER',
            baslik: 'Dolum noktaları',
            sagIkon: Icons.arrow_back_rounded,
            onSagTik: () => Navigator.pop(context),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                // Gerçekçi Harita Önizleme Kartı + Katman Seçici (Sokak / Uydu / Gece)
                Container(
                  height: 235,
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _harita,
                        options: MapOptions(
                          initialCenter: gumushaneMerkez,
                          initialZoom: 14.5,
                          backgroundColor: aktifKatman.koyuZeminMi
                              ? const Color(0xFF0F172A)
                              : const Color(0xFFF1EFEA),
                        ),
                        children: [
                          ...haritaKatmanlariOlustur(
                            aktifKatman,
                            atifGoster: false,
                          ),
                          MarkerLayer(
                            markers: [
                              kullaniciKonumIsaretcisi(
                                provider.kullaniciKonumu,
                                nabiz: 0.45,
                                onTap: () => _konumaOdakla(provider),
                              ),
                              ...noktalar.map((n) {
                                final secili = n.id == _seciliId;
                                return Marker(
                                  point: n.konum,
                                  width: secili ? 46 : 36,
                                  height: secili ? 46 : 36,
                                  alignment: Alignment.center,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() => _seciliId = n.id);
                                      _harita.move(n.konum, 16.0);
                                    },
                                    child: Tooltip(
                                      message: n.ad,
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        decoration: BoxDecoration(
                                          color: secili
                                              ? GumusTema.turuncu
                                              : Colors.white,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: secili
                                                ? Colors.white
                                                : GumusTema.turuncu,
                                            width: secili ? 3.0 : 2.5,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.25),
                                              blurRadius: secili ? 10 : 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          n.tip.ikon,
                                          size: secili ? 22 : 18,
                                          color: secili
                                              ? Colors.white
                                              : GumusTema.turuncu,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                          haritaAtfi(tip: aktifKatman),
                        ],
                      ),

                      // Sağ üst köşe kompakt katman seçici (Sokak / Uydu / Gece)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: HaritaHizliKatmanSecici(
                          aktif: aktifKatman,
                          secenekler: const [
                            HaritaKatmanTipi.standart,
                            HaritaKatmanTipi.uydu,
                            HaritaKatmanTipi.gece,
                          ],
                          onSecildi: (yeni) =>
                              setState(() => _kullaniciKatmani = yeni),
                        ),
                      ),

                      // Sol üst GPS odaklama butonu
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Material(
                          color: GumusTema.kartRengi(context)
                              .withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _konumaOdakla(provider),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: GumusTema.kenarlikRengi(context),
                                ),
                              ),
                              child: const Icon(
                                Icons.my_location_rounded,
                                size: 18,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Seçili dolum noktası mini bilgi bandı
                      if (seciliNokta != null)
                        Positioned(
                          left: 10,
                          bottom: 10,
                          right: 120,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: GumusTema.kartRengi(context)
                                  .withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: GumusTema.turuncu.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              seciliNokta.ad,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Tür filtre hapları
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _TurCipi(
                        etiket: 'Tümü',
                        secili: _filtre == null,
                        onTap: () => setState(() => _filtre = null),
                      ),
                      const SizedBox(width: 8),
                      _TurCipi(
                        etiket: '7/24 Kiosk',
                        secili: _filtre == DolumNoktasiTipi.kiosk,
                        onTap: () =>
                            setState(() => _filtre = DolumNoktasiTipi.kiosk),
                      ),
                      const SizedBox(width: 8),
                      _TurCipi(
                        etiket: 'Kart Merkezi (Vize)',
                        secili: _filtre == DolumNoktasiTipi.kartMerkezi,
                        onTap: () => setState(
                          () => _filtre = DolumNoktasiTipi.kartMerkezi,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _TurCipi(
                        etiket: 'Yetkili Bayi',
                        secili: _filtre == DolumNoktasiTipi.bayi,
                        onTap: () =>
                            setState(() => _filtre = DolumNoktasiTipi.bayi),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                Text(
                  'Yakınınızdaki noktalar (${noktalar.length})',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                const SizedBox(height: 12),

                ...noktalar.map((nokta) {
                  final mesafe = provider.dolumNoktasinaMesafe(nokta);
                  final yurumeDk = (mesafe / 70).ceil().clamp(1, 99);
                  final acikMi = nokta.suAnAcikMi(simdi);
                  final seciliMi = nokta.id == _seciliId;

                  final acikArkaPlan = karanlik
                      ? GumusTema.basari.withValues(alpha: 0.20)
                      : const Color(0xFFDCFCE7);
                  final kapaliArkaPlan = karanlik
                      ? const Color(0xFFDC2626).withValues(alpha: 0.22)
                      : const Color(0xFFFEE2E2);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        setState(() => _seciliId = nokta.id);
                        _harita.move(nokta.konum, 16);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: GumusTema.kartRengi(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: seciliMi
                                ? GumusTema.turuncu
                                : GumusTema.kenarlikRengi(context),
                            width: seciliMi ? 1.6 : 1,
                          ),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: GumusTema.seftaliRengi(context),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(
                                    nokta.tip.ikon,
                                    color: GumusTema.turuncu,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nokta.ad,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              GumusTema.metinAnaRengi(context),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        nokta.adres,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: GumusTema.metinIkincilRengi(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        acikMi ? acikArkaPlan : kapaliArkaPlan,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    acikMi ? 'Açık' : 'Kapalı',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: acikMi
                                          ? GumusTema.basari
                                          : const Color(0xFFEF4444),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(
                                  Icons.directions_walk_rounded,
                                  size: 16,
                                  color: GumusTema.turuncu,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${mesafeFormatla(mesafe)} · $yurumeDk dk',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: GumusTema.metinAnaRengi(context),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 15,
                                  color: GumusTema.metinIkincilRengi(context),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    nokta.calismaSaatleri,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color:
                                          GumusTema.metinIkincilRengi(context),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => disHaritaPaylasimAc(
                                    context,
                                    baslik: nokta.ad,
                                    altBaslik: nokta.adres,
                                    konum: nokta.konum,
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.directions_rounded,
                                          size: 15,
                                          color: GumusTema.turuncu,
                                        ),
                                        SizedBox(width: 3),
                                        Text(
                                          'Yol Tarifi',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: GumusTema.turuncu,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: nokta.hizmetler
                                  .map(
                                    (h) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: GumusTema.arkaPlanRengi(context),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color:
                                              GumusTema.kenarlikRengi(context),
                                        ),
                                      ),
                                      child: Text(
                                        h,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: GumusTema.metinIkincilRengi(
                                            context,
                                          ),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TurCipi extends StatelessWidget {
  final String etiket;
  final bool secili;
  final VoidCallback onTap;

  const _TurCipi({
    required this.etiket,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: secili ? GumusTema.turuncu : GumusTema.kartRengi(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color:
                secili ? GumusTema.turuncu : GumusTema.kenarlikRengi(context),
          ),
        ),
        child: Text(
          etiket,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: secili ? Colors.white : GumusTema.metinAnaRengi(context),
          ),
        ),
      ),
    );
  }
}
