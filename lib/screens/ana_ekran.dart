import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/hava_servisi.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import '../widgets/qr_binis_sheet.dart';
import 'alarm_ekrani.dart';
import 'canli_takip_ekrani.dart';
import 'cuzdan_ekrani.dart';
import 'dolum_noktalari_ekrani.dart';
import 'duraklar_ekrani.dart';
import 'duyurular_ekrani.dart';
import 'giris_ekrani.dart';
import 'hatlar_ekrani.dart';
import 'profil_ekrani.dart';
import 'sehirler_arasi_ekrani.dart';
import 'yol_tarifi_ekrani.dart';

/// 5 sekmeli ana uygulama iskeleti:
/// [Hatlar] - [Yol tarifi] - [Ana sayfa] - [Cüzdan] - [Profil]
class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  int _seciliSekme = 2;
  String? _seciliHatId;

  void _sekmeDegistir(int index, {String? hatId}) {
    setState(() {
      _seciliSekme = index;
      if (hatId != null) _seciliHatId = hatId;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: IndexedStack(
        index: _seciliSekme,
        children: [
          HatlarEkrani(baslangicHatId: _seciliHatId),
          YolTarifiEkrani(onGeriAnaSayfa: () => _sekmeDegistir(2)),
          AnaSayfaSekmesi(onSekmeGit: _sekmeDegistir),
          CuzdanEkrani(onGeriAnaSayfa: () => _sekmeDegistir(2)),
          const ProfilEkrani(sekmeModu: true),
        ],
      ),
      bottomNavigationBar: _GumusAltMenu(
        seciliIndex: _seciliSekme,
        onSecildi: _sekmeDegistir,
      ),
    );
  }
}

/// İnce üst çizgili, açık/koyu temaya uyumlu 5'li alt navigasyon menüsü.
class _GumusAltMenu extends StatelessWidget {
  final int seciliIndex;
  final ValueChanged<int> onSecildi;

  const _GumusAltMenu({
    required this.seciliIndex,
    required this.onSecildi,
  });

  @override
  Widget build(BuildContext context) {
    const ogeler = [
      (
        Icons.directions_bus_outlined,
        Icons.directions_bus_rounded,
        'Hatlar',
      ),
      (Icons.route_outlined, Icons.route_rounded, 'Yol tarifi'),
      (Icons.home_outlined, Icons.home_rounded, 'Ana sayfa'),
      (
        Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet_rounded,
        'Cüzdan',
      ),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
    ];

    final pasifRenk = GumusTema.metinIkincilRengi(context);

    return Container(
      decoration: BoxDecoration(
        color: GumusTema.kartRengi(context),
        border: Border(
          top: BorderSide(color: GumusTema.kenarlikRengi(context), width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 74,
          child: Row(
            children: List.generate(ogeler.length, (i) {
              final secili = i == seciliIndex;
              final ortaAnaSayfa = i == 2;
              final renk = secili ? GumusTema.turuncu : pasifRenk;

              if (ortaAnaSayfa) {
                return Expanded(
                  child: GumusBasmaEfekti(
                    basiliOlcek: 0.93,
                    opaklikEfekti: false,
                    child: InkWell(
                      onTap: () => onSecildi(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOutCubic,
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFF7A33), Color(0xFFFF5E1A)],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: secili ? 0.35 : 0.16,
                                ),
                                width: 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF661A).withValues(
                                    alpha: secili ? 0.45 : 0.28,
                                  ),
                                  blurRadius: secili ? 14 : 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.home_rounded,
                              color: Colors.white,
                              size: 27,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ogeler[i].$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  secili ? FontWeight.w700 : FontWeight.w500,
                              color: renk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Expanded(
                child: GumusBasmaEfekti(
                  basiliOlcek: 0.94,
                  opaklikEfekti: false,
                  child: InkWell(
                    onTap: () => onSecildi(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: secili
                                ? GumusTema.seftaliRengi(context)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            secili ? ogeler[i].$2 : ogeler[i].$1,
                            color: renk,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ogeler[i].$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                secili ? FontWeight.w700 : FontWeight.w500,
                            color: renk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// "Ana sayfa" sekmesi.
class AnaSayfaSekmesi extends StatefulWidget {
  final void Function(int sekme, {String? hatId}) onSekmeGit;

  const AnaSayfaSekmesi({super.key, required this.onSekmeGit});

  @override
  State<AnaSayfaSekmesi> createState() => _AnaSayfaSekmesiState();
}

class _AnaSayfaSekmesiState extends State<AnaSayfaSekmesi> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<UlasimProvider>();
      if (provider.havaDurumu == null && !provider.havaYukleniyor) {
        provider.havaDurumuYenile();
      }
    });
  }

  void _durakAc(BuildContext context, String durakId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DuraklarEkrani(baslangicDurakId: durakId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final vurguTuruncu = karanlik ? GumusTema.turuncu : GumusTema.turuncuKoyu;
    final enYakin =
        provider.enYakinDuraklar(provider.kullaniciKonumu, limit: 1).first;
    final yakinDurak = enYakin.key;
    final mesafe = enYakin.value;
    final yurumeDk = (mesafe / 70).ceil().clamp(1, 99);

    return Column(
      children: [
        GumusUstBaslik(
          ustYazi: 'GÜMÜŞ KART',
          baslik: 'Ana sayfa',
          solLogoGoster: true,
          sagIkon: Icons.notifications_none_rounded,
          bildirimNoktasi: true,
          onSagTik: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DuyurularEkrani()),
          ),
          ekstraSagWidget: _UstYuvarlakButon(
            ikon: karanlik
                ? Icons.light_mode_rounded
                : Icons.dark_mode_outlined,
            ipucu: karanlik ? 'Açık temaya geç' : 'Karanlık temaya geç',
            onTap: () => provider.karanlikModDegistir(!karanlik),
          ),
        ),
        const CevrimdisiDurumSeridi(),
        Expanded(
          child: ZamanlayiciYenileyici(
            builder: (context, simdi) {
              final seferler = provider.yaklasanSeferler(
                yakinDurak.id,
                simdi: simdi,
                limit: 1,
                yarinDahil: true,
              );
              final siradaki = seferler.first;
              final kalanDk = siradaki.kalanDakika(simdi).clamp(1, 59);
              final ilkDuyuru = provider.duyurular.first;
              final aktarmaDk = provider.aktarmaKalanDakika(simdi: simdi);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                children: [
                  // Karşılama başlığı (dokununca Profil sekmesine geçer)
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => widget.onSekmeGit(4),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${karsilamaMetni(simdi)}, ${provider.misafirMi ? 'Misafir' : provider.kullaniciAdi}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                    color: GumusTema.metinAnaRengi(context),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: GumusTema.metinSolukRengi(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Şehirdeki yolculuğun buradan başlar.',
                            style: TextStyle(
                              fontSize: 14,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 60 dk Aktarma Hakkı Canlı Geri Sayım Şeridi (B3)
                  if (aktarmaDk > 0) ...[
                    GumusBasmaEfekti(
                      basiliOlcek: 0.97,
                      child: Material(
                        color: GumusTema.basari.withValues(
                          alpha: karanlik ? 0.20 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => qrBinisSheetGoster(context),
                          child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: GumusTema.basari.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.swap_horiz_rounded,
                                color: GumusTema.basari,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Aktarma hakkın aktif · $aktarmaDk dk kaldı'
                                  '${provider.sonBinisHatKodu != null ? ' (${provider.sonBinisHatKodu} sonrası)' : ''}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: GumusTema.basari,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.qr_code_2_rounded,
                                color: GumusTema.basari,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Gümüşhane Anlık Hava Durumu & Buzlanma Uyarısı Kartı (Madde 10)
                  _HavaDurumuKarti(
                    hava: provider.havaDurumu,
                    yukleniyor: provider.havaYukleniyor,
                    onYenile: provider.havaDurumuYenile,
                  ),
                  const SizedBox(height: 16),

                  // Turuncu Öne Çıkan Yakındaki Durak & Sefer Kartı
                  Container(
                    decoration: BoxDecoration(
                      gradient: GumusTema.turuncuGecis,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: GumusTema.turuncu.withValues(
                            alpha: karanlik ? 0.22 : 0.28,
                          ),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Üst satır: Hatlar sekmesine gider
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => widget.onSekmeGit(
                                0,
                                hatId: siradaki.hat.id,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.directions_bus_outlined,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${siradaki.hat.kod} · ${siradaki.hat.ad}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.north_east_rounded,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Orta satır: Duraklar ekranını açar
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _durakAc(context, yakinDurak.id),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'YAKININDAKİ DURAK',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.78),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          yakinDurak.ad,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${mesafeFormatla(mesafe)} · $yurumeDk dk yürüme',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.88),
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$kalanDk',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 48,
                                          fontWeight: FontWeight.w700,
                                          height: 1.0,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'dk sonra',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.90),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            Container(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                            const SizedBox(height: 14),

                            // Alt satır: Dolmuşu haritada takip et →
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CanliTakipEkrani(
                                    baslangicHatId: siradaki.hat.id,
                                  ),
                                ),
                              ),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 2),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Dolmuşu haritada takip et',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 26),

                  // Yolculuk araçların (Alt menüyle tekrarsız temiz 2x2 Izgara)
                  Text(
                    'Yolculuk araçların',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _AracKarti(
                          ikon: Icons.place_outlined,
                          baslik: 'Duraklar',
                          onTap: () => _durakAc(context, yakinDurak.id),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _AracKarti(
                          ikon: Icons.directions_bus_outlined,
                          baslik: 'Canlı takip',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CanliTakipEkrani(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _AracKarti(
                          ikon: Icons.alarm_rounded,
                          baslik: provider.aktifAlarmlar.isEmpty
                              ? 'Durak alarmı'
                              : 'Durak alarmı (${provider.aktifAlarmlar.length})',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AlarmEkrani(
                                baslangicDurakId: yakinDurak.id,
                                baslangicHatId: siradaki.hat.id,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _AracKarti(
                          ikon: Icons.storefront_outlined,
                          baslik: 'Dolum noktaları',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const DolumNoktalariEkrani(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Şehirler Arası Trabzon & Bayburt Minibüs Kartı
                  GumusBasmaEfekti(
                    basiliOlcek: 0.97,
                    child: Container(
                      decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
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
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: GumusTema.seftaliRengi(context),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.commute_rounded,
                                    color: GumusTema.turuncu,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Şehirler Arası · Trabzon & Bayburt',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: GumusTema.metinAnaRengi(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        provider.aktifBiletler.isEmpty
                                            ? 'Zigana & Vauk minibüs saatleri · Koltuklu bilet'
                                            : '${provider.aktifBiletler.length} aktif biletin var · Seferler & Biletlerim',
                                        style: TextStyle(
                                          fontSize: 12.2,
                                          color: GumusTema.metinIkincilRengi(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 15,
                                  color: GumusTema.metinIkincilRengi(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Mevcut bakiyen / düşük bakiye uyarı şeftali kartı
                  Container(
                    decoration: BoxDecoration(
                      color: provider.dusukBakiyeMi
                          ? const Color(0xFFDC2626).withValues(alpha: 0.08)
                          : GumusTema.seftaliKartRengi(context),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: provider.dusukBakiyeMi
                            ? const Color(0xFFDC2626).withValues(alpha: 0.35)
                            : GumusTema.seftaliKenarRengi(context),
                        width: 1,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          if (provider.misafirMi) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const GirisEkrani(),
                              ),
                            );
                          } else {
                            widget.onSekmeGit(3);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                provider.dusukBakiyeMi
                                    ? Icons.warning_amber_rounded
                                    : Icons.account_balance_wallet_outlined,
                                color: provider.dusukBakiyeMi
                                    ? const Color(0xFFDC2626)
                                    : GumusTema.turuncu,
                                size: 24,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      provider.misafirMi
                                          ? 'Misafir modundasın'
                                          : (provider.kartVarMi
                                              ? 'Mevcut bakiyen'
                                              : 'Dijital Gümüş Kart'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: GumusTema.metinIkincilRengi(
                                          context,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      provider.misafirMi
                                          ? 'Kart & bakiye için giriş yap'
                                          : (provider.kartVarMi
                                              ? tlFormatla(provider.bakiye)
                                              : 'Kayıtlı kart yok'),
                                      style: TextStyle(
                                        fontSize: !provider.misafirMi &&
                                                provider.kartVarMi
                                            ? 22
                                            : 16.5,
                                        fontWeight: FontWeight.w700,
                                        color: GumusTema.metinAnaRengi(context),
                                      ),
                                    ),
                                    if (!provider.misafirMi &&
                                        provider.dusukBakiyeMi) ...[
                                      const SizedBox(height: 3),
                                      const Text(
                                        'Düşük bakiye · 1 binişin altında',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFDC2626),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    provider.misafirMi
                                        ? 'Giriş yap'
                                        : (!provider.kartVarMi
                                            ? 'Kart tanıt'
                                            : (provider.dusukBakiyeMi
                                                ? 'Hemen yükle'
                                                : 'Bakiye yükle')),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: !provider.misafirMi &&
                                              provider.dusukBakiyeMi
                                          ? const Color(0xFFDC2626)
                                          : vurguTuruncu,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: provider.dusukBakiyeMi
                                        ? const Color(0xFFDC2626)
                                        : vurguTuruncu,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Duyurular başlığı + Tümünü gör
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Duyurular',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DuyurularEkrani(),
                          ),
                        ),
                        child: Text(
                          'Tümünü gör',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: vurguTuruncu,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Duyuru kartı
                  Container(
                    decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DuyurularEkrani(),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: GumusTema.seftaliRengi(context),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.campaign_outlined,
                                  color: vurguTuruncu,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ilkDuyuru.baslik,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: GumusTema.metinAnaRengi(context),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      ilkDuyuru.icerik,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: GumusTema.metinIkincilRengi(
                                          context,
                                        ),
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      ilkDuyuru.tarihEtiketi,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: GumusTema.metinSolukRengi(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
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

/// Gümüşhane anlık hava durumu ve buzlanma uyarısı kartı.
class _HavaDurumuKarti extends StatelessWidget {
  final GumusHavaDurumu? hava;
  final bool yukleniyor;
  final VoidCallback onYenile;

  const _HavaDurumuKarti({
    required this.hava,
    required this.yukleniyor,
    required this.onYenile,
  });

  @override
  Widget build(BuildContext context) {
    final karanlik = GumusTema.karanlikMi(context);
    final buz = hava?.buzlanmaRiski ?? false;
    final vurguRenk = buz
        ? const Color(0xFF0284C7)
        : GumusTema.turuncu;

    return Container(
      decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: buz
                  ? const Color(0xFF0284C7).withValues(
                      alpha: karanlik ? 0.22 : 0.12,
                    )
                  : GumusTema.seftaliRengi(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: yukleniyor && hava == null
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: vurguRenk,
                    ),
                  )
                : Icon(
                    hava?.ikon ?? Icons.wb_cloudy_outlined,
                    color: vurguRenk,
                    size: 21,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hava == null
                      ? 'Gümüşhane hava durumu yükleniyor...'
                      : 'Gümüşhane · ${hava!.sicaklik.round()}°C · ${hava!.durumMetni}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hava == null
                      ? 'Anlık sıcaklık ve yol durumu kontrol ediliyor'
                      : (!hava!.canliVeri && hava!.olcumZamani != null
                          ? 'Önbellek · Son ölçüm ${hava!.olcumZamani!.hour.toString().padLeft(2, '0')}:${hava!.olcumZamani!.minute.toString().padLeft(2, '0')} · ${hava!.ulasimNotu}'
                          : hava!.ulasimNotu),
                  style: TextStyle(
                    fontSize: 12,
                    color: buz
                        ? const Color(0xFF0284C7)
                        : GumusTema.metinIkincilRengi(context),
                    fontWeight: buz ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hava durumunu yenile',
            visualDensity: VisualDensity.compact,
            onPressed: yukleniyor ? null : onYenile,
            icon: Icon(
              Icons.refresh_rounded,
              size: 19,
              color: GumusTema.metinSolukRengi(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _UstYuvarlakButon extends StatelessWidget {
  final IconData ikon;
  final String ipucu;
  final VoidCallback onTap;

  const _UstYuvarlakButon({
    required this.ikon,
    required this.ipucu,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: ipucu,
      child: GumusBasmaEfekti(
        basiliOlcek: 0.92,
        child: Material(
          color: GumusTema.seftaliRengi(context),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(ikon, color: GumusTema.turuncu, size: 19),
            ),
          ),
        ),
      ),
    );
  }
}

class _AracKarti extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final VoidCallback onTap;

  const _AracKarti({
    required this.ikon,
    required this.baslik,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GumusBasmaEfekti(
      basiliOlcek: 0.95,
      child: Container(
        decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(ikon, color: GumusTema.turuncu, size: 24),
                  const SizedBox(height: 14),
                  Text(
                    baslik,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
