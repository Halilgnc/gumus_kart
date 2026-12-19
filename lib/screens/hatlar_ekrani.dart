import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'canli_takip_ekrani.dart';
import 'duraklar_ekrani.dart';
import 'sehirler_arasi_ekrani.dart';

/// 2. Alt Sekme: "Hatlar" — Gümüşhane otobüs/dolmuş hatları, favori sabitleme,
/// Gidiş ⇄ Dönüş yön değiştirme, Hafta İçi / Cumartesi / Pazar saatleri ve özel mahalle servisleri.
class HatlarEkrani extends StatefulWidget {
  final String? baslangicHatId;

  const HatlarEkrani({super.key, this.baslangicHatId});

  @override
  State<HatlarEkrani> createState() => _HatlarEkraniState();
}

class _HatlarEkraniState extends State<HatlarEkrani> {
  String _sorgu = '';
  int _filtre = 0; // 0: Tümü, 1: Dolmuş, 2: Belediye Otobüsü, 3: Favoriler
  String _seciliHatId = 'h1';
  bool _donusYonu = false;
  late TarifeGunu _seciliGun;
  bool _tumDuraklarAcik = false;
  final TextEditingController _aramaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _seciliGun = TarifeGunuAciklama.bugunden(DateTime.now());
    if (widget.baslangicHatId != null) {
      _seciliHatId = widget.baslangicHatId!;
    }
  }

  @override
  void didUpdateWidget(covariant HatlarEkrani oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.baslangicHatId != null &&
        widget.baslangicHatId != oldWidget.baslangicHatId) {
      setState(() {
        _seciliHatId = widget.baslangicHatId!;
        _donusYonu = false;
        _tumDuraklarAcik = false;
      });
    }
  }

  @override
  void dispose() {
    _aramaCtrl.dispose();
    super.dispose();
  }

  DateTime _saatToDateTime(String saat, DateTime baz) {
    final p = saat.split(':');
    return DateTime(
      baz.year,
      baz.month,
      baz.day,
      int.parse(p[0]),
      int.parse(p[1]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final turuncuVurgu =
        karanlik ? GumusTema.turuncuAcik : GumusTema.turuncuKoyu;

    final HatTipi? tipFiltresi = switch (_filtre) {
      1 => HatTipi.dolmus,
      2 => HatTipi.otobus,
      _ => null,
    };
    final sadeceFavoriler = _filtre == 3;

    final gorunenHatlar = provider.filtreliVeSiraliHatlar(
      sorgu: _sorgu,
      tipFiltresi: tipFiltresi,
      sadeceFavoriler: sadeceFavoriler,
    );

    final aktifHat = gorunenHatlar.any((h) => h.id == _seciliHatId)
        ? gorunenHatlar.firstWhere((h) => h.id == _seciliHatId)
        : (gorunenHatlar.isNotEmpty
            ? gorunenHatlar.first
            : provider.hatBul(_seciliHatId));

    final durakIdleri = aktifHat.yoneGoreDurakIdleri(donus: _donusYonu);
    final duraklar = durakIdleri.map(provider.durakBul).toList();
    final baslangicDurak = duraklar.first;
    final bitisDurak = duraklar.last;
    final gosterilenDuraklar =
        _tumDuraklarAcik ? duraklar : duraklar.take(5).toList();

    return Column(
      children: [
        GumusUstBaslik(
          ustYazi: 'GÜZERGAH & SAATLER',
          baslik: 'Hatlar',
          sagIkon: Icons.map_outlined,
          onSagTik: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CanliTakipEkrani(baslangicHatId: aktifHat.id),
            ),
          ),
        ),
        Expanded(
          child: ZamanlayiciYenileyici(
            builder: (context, simdi) {
              final bugunTipi = TarifeGunuAciklama.bugunden(simdi);
              final saatler = aktifHat.saatlerGetir(
                gun: _seciliGun,
                donus: _donusYonu,
              );
              final ilkSaat = saatler.first.replaceAll(':', '.');
              final sonSaat = saatler.last.replaceAll(':', '.');

              final zamanlar =
                  saatler.map((s) => _saatToDateTime(s, simdi)).toList();
              final siradakiIndex = _seciliGun == bugunTipi
                  ? zamanlar.indexWhere((t) => t.isAfter(simdi))
                  : -1;

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                children: [
                  // Şehirler Arası Trabzon & Bayburt Minibüs Kısayolu
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: GumusTema.seftaliKartRengi(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: GumusTema.seftaliKenarRengi(context),
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SehirlerArasiEkrani(),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.commute_rounded,
                                color: GumusTema.turuncu,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Trabzon & Bayburt Minibüsleri',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: GumusTema.metinAnaRengi(context),
                                      ),
                                    ),
                                    Text(
                                      'Sefer saatleri ve koltuk seçimli bilet al',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: GumusTema.metinIkincilRengi(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: turuncuVurgu,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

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
                              hintText: 'Hat kodu, güzergah veya durak ara',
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

                  // Filtre hapları (Tümü / Dolmuş / Belediye Otobüsü / Favoriler)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _HatFiltreHapi(
                          etiket: 'Tümü',
                          secili: _filtre == 0,
                          onTap: () => setState(() => _filtre = 0),
                        ),
                        const SizedBox(width: 8),
                        _HatFiltreHapi(
                          etiket: 'Dolmuş',
                          secili: _filtre == 1,
                          onTap: () => setState(() => _filtre = 1),
                        ),
                        const SizedBox(width: 8),
                        _HatFiltreHapi(
                          etiket: 'Belediye Otobüsü',
                          secili: _filtre == 2,
                          onTap: () => setState(() => _filtre = 2),
                        ),
                        const SizedBox(width: 8),
                        _HatFiltreHapi(
                          etiket: '★ Favoriler',
                          secili: _filtre == 3,
                          onTap: () => setState(() => _filtre = 3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Hat Listesi (Favoriler en üstte sabitlenir)
                  if (gorunenHatlar.isEmpty)
                    Container(
                      decoration:
                          GumusTema.kartDekorasyonu(context, yaricap: 20),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            sadeceFavoriler
                                ? Icons.star_border_rounded
                                : Icons.directions_bus_outlined,
                            size: 38,
                            color: GumusTema.metinSolukRengi(context),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            sadeceFavoriler
                                ? 'Henüz favori hattınız yok.\nBeğendiğiniz hattın yıldızına dokunarak en üste sabitleyebilirsiniz.'
                                : 'Aramanıza uygun hat bulunamadı.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...gorunenHatlar.map((hat) {
                      final seciliMi = hat.id == aktifHat.id;
                      final favoriMi = provider.favoriHatMi(hat.id);
                      final hatSaatleri = hat.saatlerGetir(gun: bugunTipi);
                      final hatZamanlar = hatSaatleri
                          .map((s) => _saatToDateTime(s, simdi))
                          .toList();
                      final siradaki = hatZamanlar.firstWhere(
                        (t) => t.isAfter(simdi),
                        orElse: () => hatZamanlar.first,
                      );
                      final sonrakiMetin = hatZamanlar.any((t) => t.isAfter(simdi))
                          ? 'Sonraki ${saatNoktali(siradaki)}'
                          : 'İlk ${saatNoktali(hatZamanlar.first)}';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => setState(() {
                            _seciliHatId = hat.id;
                            _tumDuraklarAcik = false;
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            decoration: BoxDecoration(
                              color: GumusTema.kartRengi(context),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: seciliMi
                                    ? GumusTema.turuncu
                                    : GumusTema.kenarlikRengi(context),
                                width: seciliMi ? 1.7 : 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF1C1917).withValues(
                                    alpha: karanlik ? 0.25 : 0.025,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                HatKoduEtiketi(
                                  hat: hat,
                                  doluTuruncu: seciliMi,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              hat.ad,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: GumusTema.metinAnaRengi(
                                                  context,
                                                ),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (favoriMi) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: GumusTema.seftaliRengi(
                                                  context,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                'Sabit',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: turuncuVurgu,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${hat.tip.ad} · Öğr ${tlFormatla(hat.ogrenciUcret)} / Tam ${tlFormatla(hat.tamUcret)}',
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
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      sonrakiMetin,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: seciliMi
                                            ? turuncuVurgu
                                            : GumusTema.metinIkincilRengi(
                                                context,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    GestureDetector(
                                      onTap: () =>
                                          provider.favoriHatDegistir(hat.id),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          favoriMi
                                              ? Icons.star_rounded
                                              : Icons.star_border_rounded,
                                          color: favoriMi
                                              ? GumusTema.turuncu
                                              : GumusTema.metinSolukRengi(
                                                  context,
                                                ),
                                          size: 23,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                  const SizedBox(height: 16),

                  // Seçili Hat Detay Başlığı
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${aktifHat.kod} sefer ve güzergah',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                CanliTakipEkrani(baslangicHatId: aktifHat.id),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Canlı harita',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: turuncuVurgu,
                              ),
                            ),
                            const SizedBox(width: 3),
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
                  const SizedBox(height: 12),

                  // 1. Gidiş ⇄ Dönüş Yön Değiştirici Kartı (Madde 5)
                  Container(
                    decoration:
                        GumusTema.kartDekorasyonu(context, yaricap: 22),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _donusYonu ? 'DÖNÜŞ YÖNÜ' : 'GİDİŞ YÖNÜ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.7,
                                      color: turuncuVurgu,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${baslangicDurak.ad} → ${bitisDurak.ad}',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: GumusTema.metinAnaRengi(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    GumusTema.seftaliRengi(context),
                                foregroundColor: turuncuVurgu,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () => setState(
                                () => _donusYonu = !_donusYonu,
                              ),
                              icon: const Icon(
                                Icons.swap_horiz_rounded,
                                size: 20,
                              ),
                              label: const Text(
                                'Yön Değiştir',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // 2. Tarife Günü Seçici: Hafta İçi / Cumartesi / Pazar (Madde 6)
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: GumusTema.arkaPlanRengi(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: GumusTema.kenarlikRengi(context),
                            ),
                          ),
                          child: Row(
                            children: TarifeGunu.values.map((gun) {
                              final secili = _seciliGun == gun;
                              final bugunMu = gun == bugunTipi;
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _seciliGun = gun),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: secili
                                          ? GumusTema.turuncu
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      bugunMu
                                          ? '${gun.etiket} •'
                                          : gun.etiket,
                                      style: TextStyle(
                                        fontSize: 12.5,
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
                        const SizedBox(height: 14),

                        Text(
                          '${baslangicDurak.ad} kalkış saatleri (${saatler.length} sefer)',
                          style: TextStyle(
                            fontSize: 13,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 4 sütunlu kalkış saatleri ızgarası
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: saatler.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 2.1,
                          ),
                          itemBuilder: (context, i) {
                            final siradakiMi = i == siradakiIndex;
                            final gecmisMi = _seciliGun == bugunTipi &&
                                zamanlar[i].isBefore(simdi);
                            return Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: siradakiMi
                                    ? GumusTema.turuncu
                                    : GumusTema.seftaliRengi(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                saatler[i].replaceAll(':', '.'),
                                style: TextStyle(
                                  fontSize: 14,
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
                          'İlk $ilkSaat · Son $sonSaat · '
                          'Toplam hat süresi ~${aktifHat.toplamSureDakika} dk',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Güzergah Durakları Zaman Çizelgesi
                  Container(
                    decoration:
                        GumusTema.kartDekorasyonu(context, yaricap: 22),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Güzergah durakları (${duraklar.length})',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                            if (duraklar.length > 5)
                              GestureDetector(
                                onTap: () => setState(
                                  () => _tumDuraklarAcik = !_tumDuraklarAcik,
                                ),
                                child: Text(
                                  _tumDuraklarAcik
                                      ? 'Daralt'
                                      : 'Tümünü göster',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: turuncuVurgu,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(gosterilenDuraklar.length, (i) {
                          final durak = gosterilenDuraklar[i];
                          final ilk = i == 0;
                          final son =
                              durak.id == duraklar.last.id;
                          final ofsetDk = aktifHat.durakOfsetiDakika(
                            durak.id,
                            donus: _donusYonu,
                          );

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DuraklarEkrani(
                                  baslangicDurakId: durak.id,
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: ilk || son
                                          ? GumusTema.turuncu
                                          : GumusTema.seftaliRengi(context),
                                      border: Border.all(
                                        color: GumusTema.turuncu,
                                        width: 2.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      durak.ad,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: ilk || son
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: GumusTema.metinAnaRengi(context),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    ofsetDk == 0 ? 'Kalkış' : '+$ofsetDk dk',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: GumusTema.metinIkincilRengi(
                                        context,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: GumusTema.metinSolukRengi(context),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Belediye Özel Gün Mahalle Servisleri (Canca, Çamlıköy, Süleymaniye)
                  Text(
                    'Belirli gün mahalle servisleri',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration:
                        GumusTema.kartDekorasyonu(context, yaricap: 22),
                    child: Column(
                      children: List.generate(
                        provider.mahalleServisleri.length,
                        (i) {
                          final s = provider.mahalleServisleri[i];
                          final saatMetni = s.kalkisSaatleri
                              .map((k) => k.replaceAll(':', '.'))
                              .join(' · ');
                          return Column(
                            children: [
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                  color: GumusTema.ayiriciRengi(context),
                                ),
                              Padding(
                                padding: const EdgeInsets.all(15),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: GumusTema.seftaliRengi(context),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.event_repeat_rounded,
                                        color: GumusTema.turuncu,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.mahalle,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: GumusTema.metinAnaRengi(
                                                context,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${s.gunler} · ${s.kalkisYeri}',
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
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: GumusTema.seftaliRengi(context),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        saatMetni,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: turuncuVurgu,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HatFiltreHapi extends StatelessWidget {
  final String etiket;
  final bool secili;
  final VoidCallback onTap;

  const _HatFiltreHapi({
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: secili ? GumusTema.turuncu : GumusTema.kartRengi(context),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: secili
                ? GumusTema.turuncu
                : GumusTema.kenarlikRengi(context),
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
