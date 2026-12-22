import 'package:flutter/material.dart';

import '../models/models.dart';
import '../screens/alarm_ekrani.dart';
import '../theme/gumus_tema.dart';
import 'harita_ortak.dart';
import 'ortak.dart';

/// Canlı takip ekranında seçili otobüs için yolcu odaklı araç detay penceresi.
Future<void> aracDetaySheetAc(
  BuildContext context, {
  required Hat hat,
  required String plaka,
  required String yonAdi,
  required Durak siradakiDurak,
  required int kalanDakika,
  required String doluluk,
  required int hizKms,
  required Durak? enYakinDurak,
  required double? enYakinDurakMetre,
}) async {
  final musaitMi = doluluk == 'Müsait';
  final dolulukRengi = musaitMi ? const Color(0xFF16A34A) : GumusTema.turuncu;

  String mesafeMetni(double? metre) {
    if (metre == null) return '';
    if (metre < 1000) return '${metre.round()} m';
    final km = (metre / 1000).toStringAsFixed(1).replaceAll('.', ',');
    return '$km km';
  }

  final paylasMetni =
      '🚌 ${hat.kod} otobüsü ($plaka) · $yonAdi\n'
      'Sıradaki durak: ${siradakiDurak.ad} (~$kalanDakika dk)\n'
      'Gümüş Kart ile canlı takip';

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
      final koyu = GumusTema.karanlikMi(ctx);

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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

              // Üst bilgi kartı
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: GumusTema.arkaPlanRengi(ctx),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kenarlik),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: hat.renk,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            hat.kod,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            plaka,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: metinAna,
                            ),
                          ),
                        ),
                        Text(
                          '$hizKms km/s',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: metinIkincil,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      yonAdi,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: metinIkincil,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _BilgiHapi(
                          ikon: Icons.place_rounded,
                          metin: 'Sıradaki: ${siradakiDurak.ad}',
                          renk: GumusTema.turuncu,
                          arkaPlan: GumusTema.seftaliRengi(ctx),
                        ),
                        _BilgiHapi(
                          ikon: Icons.schedule_rounded,
                          metin: '~$kalanDakika dk',
                          renk: metinAna,
                          arkaPlan: koyu
                              ? const Color(0xFF27272A)
                              : const Color(0xFFE7E5E4),
                        ),
                        _BilgiHapi(
                          ikon: Icons.people_alt_rounded,
                          metin: doluluk,
                          renk: dolulukRengi,
                          arkaPlan: dolulukRengi.withValues(alpha: 0.14),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              _IslemSatiri(
                ikon: Icons.notifications_active_rounded,
                baslik: 'Bu otobüs için durak alarmı kur',
                altBaslik:
                    '${siradakiDurak.ad} yaklaşırken bildirim al',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AlarmEkrani(
                        baslangicDurakId: siradakiDurak.id,
                        baslangicHatId: hat.id,
                      ),
                    ),
                  );
                },
              ),

              if (enYakinDurak != null) ...[
                const SizedBox(height: 8),
                _IslemSatiri(
                  ikon: Icons.directions_walk_rounded,
                  baslik: 'En yakın durağa yürüyüş tarifi',
                  altBaslik: enYakinDurakMetre != null
                      ? '${enYakinDurak.ad} · ${mesafeMetni(enYakinDurakMetre)}'
                      : enYakinDurak.ad,
                  onTap: () {
                    final uri = appleCihaziMi(ctx)
                        ? appleHaritaUri(
                            enYakinDurak.konum,
                            enYakinDurak.ad,
                            yuruyus: true,
                          )
                        : googleHaritaUri(
                            enYakinDurak.konum,
                            yuruyus: true,
                          );
                    Navigator.pop(ctx);
                    disHaritadaAc(context, uri);
                  },
                ),
              ],

              const SizedBox(height: 8),

              _IslemSatiri(
                ikon: Icons.ios_share_rounded,
                baslik: 'Otobüs bilgisini paylaş',
                altBaslik: 'Hat, yön ve tahmini varışı gönder',
                onTap: () {
                  Navigator.pop(ctx);
                  metinPaylas(
                    context,
                    paylasMetni,
                    konu: 'Gümüş Kart · Canlı Otobüs',
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _BilgiHapi extends StatelessWidget {
  final IconData ikon;
  final String metin;
  final Color renk;
  final Color arkaPlan;

  const _BilgiHapi({
    required this.ikon,
    required this.metin,
    required this.renk,
    required this.arkaPlan,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: arkaPlan,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 13.5, color: renk),
          const SizedBox(width: 4),
          Text(
            metin,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: renk,
            ),
          ),
        ],
      ),
    );
  }
}

class _IslemSatiri extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String altBaslik;
  final VoidCallback onTap;

  const _IslemSatiri({
    required this.ikon,
    required this.baslik,
    required this.altBaslik,
    required this.onTap,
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
              Icons.chevron_right_rounded,
              size: 19,
              color: GumusTema.metinIkincilRengi(context),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
