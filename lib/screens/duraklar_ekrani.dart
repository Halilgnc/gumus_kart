import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/konum_servisi.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'alarm_ekrani.dart';
import 'canli_takip_ekrani.dart';

/// Görsel 2'deki "Durak ve saatler" ekranı.
class DuraklarEkrani extends StatefulWidget {
  final String? baslangicDurakId;
  final VoidCallback? onGeriAnaSayfa;

  const DuraklarEkrani({
    super.key,
    this.baslangicDurakId,
    this.onGeriAnaSayfa,
  });

  @override
  State<DuraklarEkrani> createState() => _DuraklarEkraniState();
}

class _DuraklarEkraniState extends State<DuraklarEkrani> {
  String _sorgu = '';
  int _filtre = 0; // 0: Yakınımdakiler, 1: Tüm duraklar, 2: Favoriler
  String _seciliDurakId = 'ataturk';
  String? _seciliHatId;
  bool _tumSaatlerAcik = false;
  late TarifeGunu _seciliGun;
  final TextEditingController _aramaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _seciliGun = TarifeGunuAciklama.bugunden(DateTime.now());
    if (widget.baslangicDurakId != null) {
      _seciliDurakId = widget.baslangicDurakId!;
    }
  }

  @override
  void didUpdateWidget(covariant DuraklarEkrani oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.baslangicDurakId != null &&
        widget.baslangicDurakId != oldWidget.baslangicDurakId) {
      setState(() {
        _seciliDurakId = widget.baslangicDurakId!;
        _seciliHatId = null;
        _tumSaatlerAcik = false;
      });
    }
  }

  @override
  void dispose() {
    _aramaCtrl.dispose();
    super.dispose();
  }

  Future<void> _konumYenile(UlasimProvider provider) async {
    try {
      final konum = await KonumServisi.mevcutKonum();
      provider.konumGuncelle(konum);
      final enYakin = provider.enYakinDuraklar(konum, limit: 1).first.key;
      setState(() {
        _seciliDurakId = enYakin.id;
        _seciliHatId = null;
      });
    } on KonumHatasi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.mesaj)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();

    // Filtreye ve aramaya göre durak listesini oluştur
    List<Durak> filtrelenmis = provider.durakVeyaHatAra(_sorgu);
    if (_filtre == 0) {
      filtrelenmis = List<Durak>.from(filtrelenmis)
        ..sort(
          (a, b) => provider.duragaMesafe(a).compareTo(provider.duragaMesafe(b)),
        );
    } else if (_filtre == 2) {
      filtrelenmis =
          filtrelenmis.where((d) => provider.favoriDurakMi(d.id)).toList();
    }

    final seciliDurak = provider.duraklar.any((d) => d.id == _seciliDurakId)
        ? provider.durakBul(_seciliDurakId)
        : provider.duraklar.first;

    final gecenHatlar = provider.duraktanGecenHatlar(seciliDurak.id);
    final aktifHat = gecenHatlar.any((h) => h.id == _seciliHatId)
        ? gecenHatlar.firstWhere((h) => h.id == _seciliHatId)
        : gecenHatlar.first;

    final digerDuraklar =
        filtrelenmis.where((d) => d.id != seciliDurak.id).toList();

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: Column(
        children: [
          GumusUstBaslik(
            ustYazi: 'YOLCULUĞUNU PLANLA',
            baslik: 'Durak ve saatler',
            sagIkon: Icons.arrow_back_rounded,
            onSagTik:
                widget.onGeriAnaSayfa ?? () => Navigator.maybePop(context),
          ),
          Expanded(
            child: ZamanlayiciYenileyici(
              builder: (context, simdi) {
                final durakMesafe = provider.duragaMesafe(seciliDurak);
                final favoriMi = provider.favoriDurakMi(seciliDurak.id);

                final bugunTipi = TarifeGunuAciklama.bugunden(simdi);
                final gecisler = provider.durakHatGecisSaatleri(
                  aktifHat,
                  seciliDurak.id,
                  simdi: simdi,
                  tarifeGunu: _seciliGun,
                );
                int ilkGelecekIndex = _seciliGun == bugunTipi
                    ? gecisler.indexWhere((t) => t.isAfter(simdi))
                    : 0;
                if (ilkGelecekIndex < 0) ilkGelecekIndex = 0;

              final gosterilecekSaatler = _tumSaatlerAcik
                  ? gecisler
                  : gecisler.skip(ilkGelecekIndex).take(6).toList();

              final siradakiVaris = gecisler[ilkGelecekIndex];
              final kalanDk = ((siradakiVaris.difference(simdi).inSeconds) / 60)
                  .ceil()
                  .clamp(1, 99);

              final sonDurakAdi =
                  provider.durakBul(aktifHat.durakIdleri.last).ad;
              final karanlik = GumusTema.karanlikMi(context);
              final turuncuVurgu =
                  karanlik ? GumusTema.turuncuAcik : GumusTema.turuncuKoyu;

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                children: [
                  // Arama kutusu
                  Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: GumusTema.kartRengi(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: GumusTema.kenarlikRengi(context),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          color: GumusTema.metinIkincilRengi(context),
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _aramaCtrl,
                            onChanged: (v) => setState(() => _sorgu = v),
                            cursorColor: GumusTema.turuncu,
                            style: TextStyle(
                              color: GumusTema.metinAnaRengi(context),
                              fontSize: 14.5,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Durak veya hat ara',
                              hintStyle: TextStyle(
                                color: GumusTema.metinIkincilRengi(context),
                                fontSize: 14.5,
                              ),
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        if (_sorgu.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _aramaCtrl.clear();
                              setState(() => _sorgu = '');
                            },
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3 Filtre Hapı + GPS yenile
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FiltreHapi(
                          etiket: 'Yakınımdakiler',
                          secili: _filtre == 0,
                          onTap: () => setState(() => _filtre = 0),
                        ),
                        const SizedBox(width: 8),
                        _FiltreHapi(
                          etiket: 'Tüm duraklar',
                          secili: _filtre == 1,
                          onTap: () => setState(() => _filtre = 1),
                        ),
                        const SizedBox(width: 8),
                        _FiltreHapi(
                          etiket: 'Favoriler',
                          secili: _filtre == 2,
                          onTap: () => setState(() => _filtre = 2),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          avatar: const Icon(
                            Icons.my_location_rounded,
                            size: 16,
                            color: GumusTema.turuncu,
                          ),
                          label: Text(
                            'GPS',
                            style: TextStyle(
                              color: GumusTema.metinAnaRengi(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          backgroundColor: GumusTema.kartRengi(context),
                          side: BorderSide(
                            color: GumusTema.kenarlikRengi(context),
                          ),
                          shape: const StadiumBorder(),
                          onPressed: () => _konumYenile(provider),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Seçili Durak Ana Kartı (Görsel 2'deki beyaz kart)
                  Container(
                    decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: GumusTema.seftaliRengi(context),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.place_outlined,
                                color: GumusTema.turuncu,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    seciliDurak.ad,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: GumusTema.metinAnaRengi(context),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${seciliDurak.kod} · ${mesafeFormatla(durakMesafe)} uzaklıkta',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color:
                                          GumusTema.metinIkincilRengi(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Bu durak için alarm kur',
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AlarmEkrani(
                                    baslangicDurakId: seciliDurak.id,
                                    baslangicHatId: aktifHat.id,
                                  ),
                                ),
                              ),
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                                color: GumusTema.turuncu,
                                size: 23,
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  provider.favoriDurakDegistir(seciliDurak.id),
                              icon: Icon(
                                favoriMi
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                color: GumusTema.turuncu,
                                size: 26,
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Divider(
                            height: 1,
                            color: GumusTema.ayiriciRengi(context),
                          ),
                        ),

                        // Aktif hat satırı
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CanliTakipEkrani(
                                baslangicHatId: aktifHat.id,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              HatKoduEtiketi(hat: aktifHat),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      aktifHat.ad,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: GumusTema.metinAnaRengi(context),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$sonDurakAdi yönü',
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
                              Text(
                                '$kalanDk dk',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: GumusTema.turuncu,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Duraktan birden fazla hat geçiyorsa hızlı hat seçici
                        if (gecenHatlar.length > 1) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: gecenHatlar.map((h) {
                              final aktifMi = h.id == aktifHat.id;
                              return GestureDetector(
                                onTap: () => setState(() {
                                  _seciliHatId = h.id;
                                  _tumSaatlerAcik = false;
                                }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: aktifMi
                                        ? GumusTema.turuncu
                                        : GumusTema.arkaPlanRengi(context),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: aktifMi
                                          ? GumusTema.turuncu
                                          : GumusTema.kenarlikRengi(context),
                                    ),
                                  ),
                                  child: Text(
                                    '${h.kod} hattı',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: aktifMi
                                          ? Colors.white
                                          : GumusTema.metinIkincilRengi(
                                              context,
                                            ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // "H1 sefer saatleri" + "Bugün · Cuma"
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${aktifHat.kod} sefer saatleri',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      Text(
                        'Bugün · ${turkceGunAdi(simdi)}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: turuncuVurgu,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Sefer Saatleri 3 Sütunlu Izgara Kartı
                  Container(
                    decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: GumusTema.arkaPlanRengi(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: GumusTema.kenarlikRengi(context),
                            ),
                          ),
                          child: Row(
                            children: TarifeGunu.values.map((gun) {
                              final secili = _seciliGun == gun;
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _seciliGun = gun),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: secili
                                          ? GumusTema.turuncu
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      gun.etiket,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: secili
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: secili
                                            ? Colors.white
                                            : GumusTema.metinIkincilRengi(
                                                context,
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${seciliDurak.ad} durağından geçiş',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: GumusTema.metinIkincilRengi(context),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => setState(
                                () => _tumSaatlerAcik = !_tumSaatlerAcik,
                              ),
                              child: Text(
                                _tumSaatlerAcik ? 'Daralt' : 'Tüm saatler',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: turuncuVurgu,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: gosterilecekSaatler.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 2.15,
                          ),
                          itemBuilder: (context, i) {
                            final zaman = gosterilecekSaatler[i];
                            final siradakiMi = zaman == siradakiVaris;
                            final gecmisMi = zaman.isBefore(simdi);
                            return Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: siradakiMi
                                    ? GumusTema.turuncu
                                    : GumusTema.seftaliRengi(context),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                saatNoktali(zaman),
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: siradakiMi
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: siradakiMi
                                      ? Colors.white
                                      : gecmisMi
                                          ? GumusTema.metinSolukRengi(context)
                                          : GumusTema.metinAnaRengi(context),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'İlk ${aktifHat.ilkSaat} · Son ${aktifHat.sonSaat} · '
                          'Yaklaşık ${aktifHat.seferAraligiDakika} dk\'da bir',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Yakındaki diğer duraklar
                  Text(
                    _filtre == 2
                        ? 'Diğer favori duraklar'
                        : 'Yakındaki diğer duraklar',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (digerDuraklar.isEmpty)
                    Container(
                      decoration:
                          GumusTema.kartDekorasyonu(context, yaricap: 20),
                      padding: const EdgeInsets.all(24),
                      alignment: Alignment.center,
                      child: Text(
                        _filtre == 2
                            ? 'Başka favori durağınız bulunmuyor.'
                            : 'Aramanızla eşleşen başka durak bulunamadı.',
                        style: TextStyle(
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration:
                          GumusTema.kartDekorasyonu(context, yaricap: 22),
                      child: Column(
                        children: List.generate(digerDuraklar.length, (i) {
                          final d = digerDuraklar[i];
                          final m = provider.duragaMesafe(d);
                          final hatKodlari = provider
                              .duraktanGecenHatlar(d.id)
                              .map((h) => h.kod)
                              .join(', ');
                          return Column(
                            children: [
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 52,
                                  endIndent: 16,
                                  color: GumusTema.ayiriciRengi(context),
                                ),
                              InkWell(
                                borderRadius: BorderRadius.vertical(
                                  top: i == 0
                                      ? const Radius.circular(22)
                                      : Radius.zero,
                                  bottom: i == digerDuraklar.length - 1
                                      ? const Radius.circular(22)
                                      : Radius.zero,
                                ),
                                onTap: () => setState(() {
                                  _seciliDurakId = d.id;
                                  _seciliHatId = null;
                                  _tumSaatlerAcik = false;
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.place_outlined,
                                        color: GumusTema.metinIkincilRengi(
                                          context,
                                        ),
                                        size: 22,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              d.ad,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: GumusTema.metinAnaRengi(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${mesafeFormatla(m)} · $hatKodlari',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color:
                                                    GumusTema.metinIkincilRengi(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        color: GumusTema.metinIkincilRengi(
                                          context,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        ],
      ),
    );
  }
}

class _FiltreHapi extends StatelessWidget {
  final String etiket;
  final bool secili;
  final VoidCallback onTap;

  const _FiltreHapi({
    required this.etiket,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: secili ? GumusTema.turuncu : GumusTema.kartRengi(context),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color:
                secili ? GumusTema.turuncu : GumusTema.kenarlikRengi(context),
          ),
        ),
        child: Text(
          etiket,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: secili ? Colors.white : GumusTema.metinAnaRengi(context),
          ),
        ),
      ),
    );
  }
}
