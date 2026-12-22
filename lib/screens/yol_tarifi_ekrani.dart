import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/konum_servisi.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'canli_takip_ekrani.dart';

/// 3. Sekme: "Yol tarifi" ("Nasıl giderim?") ekranı.
class YolTarifiEkrani extends StatefulWidget {
  final VoidCallback? onGeriAnaSayfa;

  const YolTarifiEkrani({super.key, this.onGeriAnaSayfa});

  @override
  State<YolTarifiEkrani> createState() => _YolTarifiEkraniState();
}

class _YolTarifiEkraniState extends State<YolTarifiEkrani> {
  String _neredenId = 'ataturk';
  String _nereyeId = 'universite';

  void _yerDegistir() {
    setState(() {
      final gecici = _neredenId;
      _neredenId = _nereyeId;
      _nereyeId = gecici;
    });
  }

  String _mesafeYazi(double metre) {
    if (metre < 1000) return '${metre.round()} m';
    return '${(metre / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  String _saatFormat(DateTime t) {
    final s = t.hour.toString().padLeft(2, '0');
    final d = t.minute.toString().padLeft(2, '0');
    return '$s:$d';
  }

  Future<void> _enYakinDuraktanBasla(BuildContext context) async {
    final provider = context.read<UlasimProvider>();
    try {
      final konum = await KonumServisi.mevcutKonum();
      provider.konumGuncelle(konum);
    } on KonumHatasi catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('${e.mesaj} Merkez referans konumu kullanıldı.'),
          ),
        );
      }
    }
    final enYakin = provider.enYakinDuraklar(
      provider.kullaniciKonumu,
      limit: 1,
    );
    if (!mounted || enYakin.isEmpty) return;
    setState(() => _neredenId = enYakin.first.key.id);
  }

  Future<void> _durakSecModal(
    BuildContext context, {
    required String baslik,
    required String mevcutId,
    required ValueChanged<String> onSecildi,
  }) async {
    final provider = context.read<UlasimProvider>();
    final secilen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: GumusTema.kenarlikRengi(ctx),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  baslik,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
              ),
              Divider(height: 1, color: GumusTema.ayiriciRengi(ctx)),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: provider.duraklar.length,
                  itemBuilder: (_, i) {
                    final d = provider.duraklar[i];
                    final secili = d.id == mevcutId;
                    return ListTile(
                      leading: Icon(
                        Icons.place_outlined,
                        color: secili
                            ? GumusTema.turuncu
                            : GumusTema.metinIkincilRengi(ctx),
                      ),
                      title: Text(
                        d.ad,
                        style: TextStyle(
                          fontWeight:
                              secili ? FontWeight.w700 : FontWeight.w500,
                          color: GumusTema.metinAnaRengi(ctx),
                        ),
                      ),
                      subtitle: Text(
                        d.kod,
                        style: TextStyle(
                          color: GumusTema.metinIkincilRengi(ctx),
                        ),
                      ),
                      trailing: secili
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: GumusTema.turuncu,
                            )
                          : null,
                      onTap: () => Navigator.pop(ctx, d.id),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
    if (secilen != null) {
      onSecildi(secilen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final nereden = provider.durakBul(_neredenId);
    final nereye = provider.durakBul(_nereyeId);
    final rotalar = provider.rotaBul(_neredenId, _nereyeId);
    final ucretsizKart =
        provider.sadeModAktif || (provider.aktifKartOrNull?.ucretsizMi ?? false);
    final baslangicMesafe = provider.duragaMesafe(nereden);
    final yurumeDk = (baslangicMesafe / 75).ceil().clamp(1, 60);
    final karanlik = GumusTema.karanlikMi(context);
    final turuncuVurgu =
        karanlik ? GumusTema.turuncuAcik : GumusTema.turuncuKoyu;

    const hizliHedefler = [
      ('universite', 'Bağlarbaşı Üni.'),
      ('hastane', 'Yeni Hastane'),
      ('toki2', '2. Etap TOKİ'),
      ('otogar', 'Otogar'),
      ('haciemin', 'Hacıemin'),
      ('tekke', 'Tekke'),
    ];

    return Column(
      children: [
        GumusUstBaslik(
          ustYazi: 'ROTA OLUŞTUR',
          baslik: 'Yol tarifi',
          sagIkon: Icons.arrow_back_rounded,
          onSagTik: widget.onGeriAnaSayfa,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              // Başlangıç & Varış Kartı
              Container(
                decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: GumusTema.turuncu,
                              width: 3,
                            ),
                          ),
                        ),
                        Container(
                          width: 2,
                          height: 36,
                          color: GumusTema.seftaliKenarRengi(context),
                        ),
                        const Icon(
                          Icons.place_rounded,
                          size: 18,
                          color: GumusTema.turuncu,
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        children: [
                          _NoktaSatiri(
                            etiket: 'NEREDEN',
                            durakAdi: nereden.ad,
                            onTap: () => _durakSecModal(
                              context,
                              baslik: 'Başlangıç durağı seçin',
                              mevcutId: _neredenId,
                              onSecildi: (id) =>
                                  setState(() => _neredenId = id),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Divider(
                              height: 1,
                              color: GumusTema.ayiriciRengi(context),
                            ),
                          ),
                          _NoktaSatiri(
                            etiket: 'NEREYE',
                            durakAdi: nereye.ad,
                            onTap: () => _durakSecModal(
                              context,
                              baslik: 'Varış durağı seçin',
                              mevcutId: _nereyeId,
                              onSecildi: (id) => setState(() => _nereyeId = id),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GumusBasmaEfekti(
                      basiliOlcek: 0.92,
                      child: Material(
                        color: GumusTema.seftaliRengi(context),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _yerDegistir,
                          child: const SizedBox(
                            width: 42,
                            height: 42,
                            child: Icon(
                              Icons.swap_vert_rounded,
                              color: GumusTema.turuncu,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Yürüme mesafesi & "En yakın durağım" şeridi
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: GumusTema.kartRengi(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: GumusTema.kenarlikRengi(context)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.directions_walk_rounded,
                      size: 17,
                      color: turuncuVurgu,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Başlangıç durağına ~$yurumeDk dk yürüyüş (${_mesafeYazi(baslangicMesafe)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w500,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GumusBasmaEfekti(
                      basiliOlcek: 0.94,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _enYakinDuraktanBasla(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: GumusTema.seftaliRengi(context),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.my_location_rounded,
                                size: 13.5,
                                color: turuncuVurgu,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'En yakın durağım',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: turuncuVurgu,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Hızlı varış noktaları
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: hizliHedefler.map((hedef) {
                    final secili = _nereyeId == hedef.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GumusBasmaEfekti(
                        basiliOlcek: 0.94,
                        onTap: () => setState(() => _nereyeId = hedef.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: secili
                                ? GumusTema.turuncu
                                : GumusTema.kartRengi(context),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: secili
                                  ? GumusTema.turuncu
                                  : GumusTema.kenarlikRengi(context),
                            ),
                          ),
                          child: Text(
                            hedef.$2,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: secili
                                  ? Colors.white
                                  : (karanlik
                                      ? GumusTema.metinAnaRengi(context)
                                      : GumusTema.metinIkincilRengi(context)),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Önerilen rotalar',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  Text(
                    ucretsizKart
                        ? '65+ Ücretsiz'
                        : (provider.ogrenciKarti
                            ? 'Öğrenci tarifesi'
                            : 'Tam tarife'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: turuncuVurgu,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (_neredenId == _nereyeId)
                Container(
                  decoration: GumusTema.kartDekorasyonu(context),
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Başlangıç ve varış için farklı duraklar seçin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: GumusTema.metinIkincilRengi(context),
                    ),
                  ),
                )
              else if (rotalar.isEmpty)
                Container(
                  decoration: GumusTema.kartDekorasyonu(context),
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Bu iki durak arasında uygun bir sefer bulunamadı.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: GumusTema.metinIkincilRengi(context),
                    ),
                  ),
                )
              else
                ...List.generate(rotalar.length, (index) {
                  final rota = rotalar[index];
                  final enHizli = index == 0;
                  final ucret = rota.toplamUcret(
                    ogrenci: provider.ogrenciKarti,
                    ucretsiz: ucretsizKart,
                    tamUcret: provider.tamUcret,
                    ogrenciUcret: provider.ogrenciUcret,
                    tamAktarmaUcret: provider.tamAktarmaUcret,
                    ogrenciAktarmaUcret: provider.ogrenciAktarmaUcret,
                  );
                  final sonrakiKalkis =
                      provider.adimIcinSonrakiKalkis(rota.adimlar.first);
                  final kalkisMetni = sonrakiKalkis != null
                      ? 'İlk araç ~${(sonrakiKalkis.difference(DateTime.now()).inSeconds / 60).ceil().clamp(1, 999)} dk sonra · ${_saatFormat(sonrakiKalkis)}'
                      : 'Sonraki sefer yarın ${rota.adimlar.first.hat.ilkSaat}';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Container(
                      decoration:
                          GumusTema.kartDekorasyonu(context, yaricap: 22),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: enHizli
                                      ? GumusTema.turuncu
                                      : GumusTema.seftaliRengi(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  enHizli
                                      ? 'En hızlı'
                                      : (rota.aktarmali
                                          ? '1 Aktarma'
                                          : 'Alternatif'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        enHizli ? Colors.white : turuncuVurgu,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                rota.aktarmali ? 'Aktarmalı' : 'Aktarmasız',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: GumusTema.metinIkincilRengi(context),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${rota.toplamSureDakika} dk',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: GumusTema.turuncu,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14.5,
                                color: sonrakiKalkis != null
                                    ? GumusTema.basari
                                    : GumusTema.metinSolukRengi(context),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                kalkisMetni,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: sonrakiKalkis != null
                                      ? GumusTema.basari
                                      : GumusTema.metinIkincilRengi(context),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Divider(
                              height: 1,
                              color: GumusTema.ayiriciRengi(context),
                            ),
                          ),
                          for (var i = 0; i < rota.adimlar.length; i++) ...[
                            if (i > 0)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.transfer_within_a_station_rounded,
                                      size: 18,
                                      color:
                                          GumusTema.metinIkincilRengi(context),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${rota.adimlar[i].binis.ad} durağında aktarma (~5 dk)',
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
                            Row(
                              children: [
                                HatKoduEtiketi(hat: rota.adimlar[i].hat),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${rota.adimlar[i].binis.ad} → ${rota.adimlar[i].inis.ad}',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              GumusTema.metinAnaRengi(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${rota.adimlar[i].hat.ad} · ${rota.adimlar[i].durakSayisi} durak (${rota.adimlar[i].sureDakika} dk)',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: GumusTema.metinIkincilRengi(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: GumusTema.seftaliRengi(context),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.credit_card_rounded,
                                  size: 18,
                                  color: turuncuVurgu,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  ucretsizKart
                                      ? 'Gümüş Kart: ₺0,00 (Ücretsiz)'
                                      : 'Gümüş Kart: ${tlFormatla(ucret)}${rota.aktarmali ? ' (Aktarma indirimli)' : ''}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: GumusTema.metinAnaRengi(context),
                                  ),
                                ),
                                const Spacer(),
                                GestureDetector(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CanliTakipEkrani(
                                        baslangicHatId:
                                            rota.adimlar.first.hat.id,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        'Haritada izle',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: turuncuVurgu,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 15,
                                        color: turuncuVurgu,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

class _NoktaSatiri extends StatelessWidget {
  final String etiket;
  final String durakAdi;
  final VoidCallback onTap;

  const _NoktaSatiri({
    required this.etiket,
    required this.durakAdi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etiket,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: GumusTema.metinSolukRengi(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  durakAdi,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            color: GumusTema.metinIkincilRengi(context),
          ),
        ],
      ),
    );
  }
}
