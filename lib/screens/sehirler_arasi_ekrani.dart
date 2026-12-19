import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'bilet_al_ekrani.dart';
import 'giris_ekrani.dart';

/// Şehirler Arası (Gümüşhane ↔ Trabzon & Bayburt) Minibüs Saatleri ve Biletlerim ekranı.
class SehirlerArasiEkrani extends StatefulWidget {
  final int baslangicSekme; // 0: Seferler, 1: Biletlerim
  final bool bayburtSecili;

  const SehirlerArasiEkrani({
    super.key,
    this.baslangicSekme = 0,
    this.bayburtSecili = false,
  });

  @override
  State<SehirlerArasiEkrani> createState() => _SehirlerArasiEkraniState();
}

class _SehirlerArasiEkraniState extends State<SehirlerArasiEkrani> {
  late int _sekme;
  late bool _bayburtMu;
  bool _donusMu = false;
  int _seciliGunOfset = 0;

  @override
  void initState() {
    super.initState();
    _sekme = widget.baslangicSekme;
    _bayburtMu = widget.bayburtSecili;
  }

  String _tarihIso(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  String _tarihGorunen(DateTime t, int ofset) {
    final tarih = '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}';
    if (ofset == 0) return 'Bugün · $tarih';
    if (ofset == 1) return 'Yarın · $tarih';
    return '${turkceGunAdi(t)} · $tarih';
  }

  String _varisSaati(String kalkis, int sureDk) {
    final p = kalkis.split(':');
    final toplam = int.parse(p[0]) * 60 + int.parse(p[1]) + sureDk;
    final h = ((toplam ~/ 60) % 24).toString().padLeft(2, '0');
    final m = (toplam % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _qrBiletDialog(BuildContext context, SehirlerArasiBilet bilet) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'QR Biniş Kartı',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: GumusTema.metinAnaRengi(ctx),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${bilet.nereden} → ${bilet.nereye}',
              style: TextStyle(
                fontSize: 13.5,
                color: GumusTema.metinIkincilRengi(ctx),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 182,
              height: 182,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: GumusTema.seftaliKenarRengi(ctx)),
              ),
              child: CustomPaint(painter: PnrQrCizici(pnr: bilet.pnr)),
            ),
            const SizedBox(height: 14),
            Text(
              'PNR: ${bilet.pnr} · Koltuk ${bilet.koltukNo}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: GumusTema.turuncu,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${bilet.tarihEtiketi} · ${bilet.kalkisSaati} · ${bilet.peron}',
              style: TextStyle(
                fontSize: 13,
                color: GumusTema.metinAnaRengi(ctx),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              bilet.yolcuAdi,
              style: TextStyle(
                fontSize: 12.5,
                color: GumusTema.metinIkincilRengi(ctx),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: GumusTema.turuncu,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Kapat'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _iptalOnayDialog(
    BuildContext context,
    UlasimProvider provider,
    SehirlerArasiBilet bilet,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Bileti İptal Et',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(ctx),
          ),
        ),
        content: Text(
          '${bilet.pnr} (${bilet.nereden} → ${bilet.nereye} · Koltuk ${bilet.koltukNo}) biletini iptal etmek istiyor musunuz?\n\n'
          '${bilet.odemeYontemi == BiletOdemeYontemi.gumusKart ? '${tlFormatla(bilet.ucret)} Gümüş Kart bakiyenize anında iade edilecektir.' : 'Banka/kredi kartınıza iade süreci başlatılacaktır.'}',
          style: TextStyle(color: GumusTema.metinIkincilRengi(ctx)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              provider.biletIptalEt(bilet.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${bilet.pnr} numaralı bilet iptal edildi.'),
                ),
              );
            },
            child: const Text('İptal Et'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final hatId = _bayburtMu
        ? (_donusMu ? 'byb_donus' : 'byb_gidis')
        : (_donusMu ? 'trb_donus' : 'trb_gidis');
    final hat = provider.sehirlerArasiHatBul(hatId);
    final simdi = DateTime.now();
    final seciliTarih = simdi.add(Duration(days: _seciliGunOfset));
    final tarihIso = _tarihIso(seciliTarih);
    final tarihGorunen = _tarihGorunen(seciliTarih, _seciliGunOfset);

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      appBar: AppBar(
        backgroundColor: GumusTema.kartRengi(context),
        surfaceTintColor: Colors.transparent,
        foregroundColor: GumusTema.metinAnaRengi(context),
        title: const Text(
          'Şehirler Arası Minibüs',
          style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: GumusTema.kenarlikRengi(context)),
        ),
      ),
      body: Column(
        children: [
          // Üst Sekme Seçici (Seferler | Biletlerim)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: GumusTema.kartRengi(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: GumusTema.kenarlikRengi(context)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _UstSekmeHap(
                      etiket: 'Seferler & Bilet Al',
                      secili: _sekme == 0,
                      onTap: () => setState(() => _sekme = 0),
                    ),
                  ),
                  Expanded(
                    child: _UstSekmeHap(
                      etiket: 'Biletlerim (${provider.aktifBiletler.length})',
                      secili: _sekme == 1,
                      onTap: () => setState(() => _sekme = 1),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: _sekme == 0
                ? _seferlerListesi(
                    context,
                    provider,
                    hat,
                    simdi,
                    tarihIso,
                    tarihGorunen,
                  )
                : _biletlerimListesi(context, provider),
          ),
        ],
      ),
    );
  }

  Widget _seferlerListesi(
    BuildContext context,
    UlasimProvider provider,
    SehirlerArasiHat hat,
    DateTime simdi,
    String tarihIso,
    String tarihGorunen,
  ) {
    final turuncuVurgu = GumusTema.karanlikMi(context)
        ? GumusTema.turuncuAcik
        : GumusTema.turuncuKoyu;
    final seciliTarih = simdi.add(Duration(days: _seciliGunOfset));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        // Güzergah Seçimi (Trabzon / Bayburt) + Yön Değiştir
        Row(
          children: [
            Expanded(
              child: _SehirSecimKarti(
                sehir: 'Trabzon',
                altYazi: 'Zigana Tüneli · 75 dk',
                secili: !_bayburtMu,
                onTap: () => setState(() => _bayburtMu = false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SehirSecimKarti(
                sehir: 'Bayburt',
                altYazi: 'Vauk Geçidi · 65 dk',
                secili: _bayburtMu,
                onTap: () => setState(() => _bayburtMu = true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Yön Kartı (Gidiş ⇄ Dönüş)
        Container(
          decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              const Icon(Icons.route_rounded, color: GumusTema.turuncu, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${hat.nereden}  →  ${hat.nereye}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _donusMu = !_donusMu),
                icon: const Icon(Icons.swap_horiz_rounded, size: 19),
                label: Text(
                  'Yön Değiştir',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: turuncuVurgu,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 7 Günlük Tarih Seçici
        SizedBox(
          height: 54,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final g = simdi.add(Duration(days: i));
              final secili = _seciliGunOfset == i;
              final ust = i == 0
                  ? 'Bugün'
                  : (i == 1 ? 'Yarın' : turkceGunAdi(g).substring(0, 3));
              final alt =
                  '${g.day.toString().padLeft(2, '0')}.${g.month.toString().padLeft(2, '0')}';

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _seciliGunOfset = i),
                child: Container(
                  width: 74,
                  decoration: BoxDecoration(
                    color: secili
                        ? GumusTema.turuncu
                        : GumusTema.kartRengi(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: secili
                          ? GumusTema.turuncu
                          : GumusTema.kenarlikRengi(context),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ust,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: secili
                              ? Colors.white
                              : GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      Text(
                        alt,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: secili
                              ? Colors.white.withValues(alpha: 0.9)
                              : GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // Hat Bilgi & Duraklar Kartı
        Container(
          decoration: BoxDecoration(
            color: GumusTema.seftaliRengi(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: GumusTema.seftaliKenarRengi(context)),
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hat.isletmeci,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.metinAnaRengi(context),
                      ),
                    ),
                  ),
                  Text(
                    'Öğr ${tlFormatla(hat.ogrenciUcret)} / Tam ${tlFormatla(hat.tamUcret)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: turuncuVurgu,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Kalkış: ${hat.kalkisNoktasi} · ${hat.peron}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Duraklar: ${hat.araDuraklar.join(' · ')}',
                style: TextStyle(
                  fontSize: 12,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        Text(
          '$tarihGorunen Seferleri (${hat.seferSaatleri.length})',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(context),
          ),
        ),
        const SizedBox(height: 10),

        ...hat.seferSaatleri.map((saat) {
          final p = saat.split(':');
          final seferZamani = DateTime(
            seciliTarih.year,
            seciliTarih.month,
            seciliTarih.day,
            int.parse(p[0]),
            int.parse(p[1]),
          );
          final gecti = _seciliGunOfset == 0 && seferZamani.isBefore(simdi);
          final doluSayisi =
              provider.doluKoltuklar(hat.id, tarihIso, saat).length;
          final bosSayisi = hat.koltukSayisi - doluSayisi;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${saat.replaceAll(':', '.')} → ${_varisSaati(saat, hat.sureDakika).replaceAll(':', '.')}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: gecti
                              ? GumusTema.metinSolukRengi(context)
                              : GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        gecti
                            ? 'Sefer hareket etti'
                            : '$bosSayisi boş koltuk · ${hat.peron}',
                        style: TextStyle(
                          fontSize: 12,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        tlFormatla(
                          provider.ogrenciKarti ? hat.ogrenciUcret : hat.tamUcret,
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: gecti
                              ? GumusTema.metinSolukRengi(context)
                              : turuncuVurgu,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 32,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: gecti
                                ? GumusTema.ayiriciRengi(context)
                                : GumusTema.turuncu,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: gecti || bosSayisi <= 0
                              ? null
                              : () async {
                                  if (provider.misafirMi) {
                                    _misafirUyariDialog(context);
                                    return;
                                  }
                                  final alindi = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BiletAlEkrani(
                                        hat: hat,
                                        tarihIso: tarihIso,
                                        tarihGorunen: tarihGorunen,
                                        kalkisSaati: saat,
                                      ),
                                    ),
                                  );
                                  if (alindi == true && mounted) {
                                    setState(() => _sekme = 1);
                                  }
                                },
                          child: Text(
                            gecti ? 'Kalktı' : 'Koltuk Seç',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _misafirUyariDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Ücretsiz Hesap Gerekli',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(ctx),
          ),
        ),
        content: Text(
          'Koltuk seçerek PNR ve QR bilet oluşturabilmek için giriş yapmanız veya ücretsiz kayıt olmanız gerekiyor.',
          style: TextStyle(color: GumusTema.metinIkincilRengi(ctx)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: GumusTema.turuncu,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GirisEkrani(kayitSekmesiAcik: true),
                ),
              );
            },
            child: const Text('Giriş Yap / Kayıt Ol'),
          ),
        ],
      ),
    );
  }

  Widget _biletlerimListesi(BuildContext context, UlasimProvider provider) {
    if (provider.misafirMi) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: GumusTema.seftaliRengi(context),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_person_outlined,
                  color: GumusTema.turuncu,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Biletleriniz Hesabınızda Saklanır',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Misafir modunda sefer saatlerini görebilirsiniz; bilet almak ve PNR kodlarınızı görmek için giriş yapın.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: GumusTema.turuncu,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GirisEkrani()),
                ),
                child: const Text('Giriş Yap / Kayıt Ol'),
              ),
            ],
          ),
        ),
      );
    }
    if (provider.biletler.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: GumusTema.seftaliRengi(context),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  color: GumusTema.turuncu,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Henüz satın alınmış biletiniz yok',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Trabzon ve Bayburt minibüs seferlerinden koltuğunuzu seçip anında bilet alabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: GumusTema.turuncu,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => setState(() => _sekme = 0),
                child: const Text('Seferlere Göz At'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      itemCount: provider.biletler.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final b = provider.biletler[i];
        final aktif = b.durum == BiletDurumu.aktif;

        return Container(
          decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
          padding: const EdgeInsets.all(16),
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
                      color: GumusTema.seftaliRengi(context),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'PNR: ${b.pnr}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: GumusTema.turuncu,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (aktif ? GumusTema.basari : const Color(0xFFDC2626))
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      aktif ? 'Aktif Bilet' : 'İptal Edildi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:
                            aktif ? GumusTema.basari : const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${b.nereden} → ${b.nereye}',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${b.tarihEtiketi} · Saat ${b.kalkisSaati.replaceAll(':', '.')} · Koltuk ${b.koltukNo} · ${b.peron}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${b.yolcuAdi} · ${b.odemeDetay} · ${tlFormatla(b.ucret)}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
              if (aktif) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: GumusTema.turuncu,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _qrBiletDialog(context, b),
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text('QR Bilet'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: BorderSide(
                          color:
                              const Color(0xFFDC2626).withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _iptalOnayDialog(context, provider, b),
                      child: const Text('İptal Et'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _UstSekmeHap extends StatelessWidget {
  final String etiket;
  final bool secili;
  final VoidCallback onTap;

  const _UstSekmeHap({
    required this.etiket,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: secili ? GumusTema.turuncu : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          etiket,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: secili ? Colors.white : GumusTema.metinIkincilRengi(context),
          ),
        ),
      ),
    );
  }
}

class _SehirSecimKarti extends StatelessWidget {
  final String sehir;
  final String altYazi;
  final bool secili;
  final VoidCallback onTap;

  const _SehirSecimKarti({
    required this.sehir,
    required this.altYazi,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: secili
              ? GumusTema.seftaliRengi(context)
              : GumusTema.kartRengi(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                secili ? GumusTema.turuncu : GumusTema.kenarlikRengi(context),
            width: secili ? 1.7 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.airport_shuttle_outlined,
                  size: 18,
                  color: secili
                      ? GumusTema.turuncu
                      : GumusTema.metinIkincilRengi(context),
                ),
                const SizedBox(width: 6),
                Text(
                  sehir,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              altYazi,
              style: TextStyle(
                fontSize: 12,
                color: GumusTema.metinIkincilRengi(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
