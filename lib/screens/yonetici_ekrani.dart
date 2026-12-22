import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'giris_ekrani.dart';
import 'yonetici/kart_tipi_tarife_sekmesi.dart';
import 'yonetici/kullanici_kart_sekmesi.dart';
import 'yonetici/sefer_yonetimi_sekmesi.dart';
import 'yonetici/yonetici_ortak.dart';

/// Belediye Yönetici Paneli:
/// 0: Özet · 1: Seferler · 2: Kart & Üye · 3: Tarife & Tip · 4: Onay & Duyuru
class YoneticiEkrani extends StatefulWidget {
  const YoneticiEkrani({super.key});

  @override
  State<YoneticiEkrani> createState() => _YoneticiEkraniState();
}

class _YoneticiEkraniState extends State<YoneticiEkrani> {
  int _sekme = 0;
  int _seferAltSekme = 0;
  int _kartUyeAltSekme = 0;
  int _tarifeTipAltSekme = 0;
  int _onayDuyuruAltSekme = 0;

  // Vize başvurusu filtresi
  String _vizeFiltre = 'tumu'; // tumu | beklemede | onaylandi | reddedildi

  // Duyuru formu kontrolcüleri
  final _baslikCtrl = TextEditingController();
  final _icerikCtrl = TextEditingController();
  bool _onemliDuyuru = false;

  @override
  void dispose() {
    _baslikCtrl.dispose();
    _icerikCtrl.dispose();
    super.dispose();
  }

  void _moduleGit(int anaSekme, [int altSekme = 0]) {
    setState(() {
      _sekme = anaSekme;
      switch (anaSekme) {
        case 1:
          _seferAltSekme = altSekme;
        case 2:
          _kartUyeAltSekme = altSekme;
        case 3:
          _tarifeTipAltSekme = altSekme;
        case 4:
          _onayDuyuruAltSekme = altSekme;
      }
    });
  }

  Future<void> _cikisYap(UlasimProvider provider) async {
    await provider.cikisYap();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const GirisEkrani()),
      (_) => false,
    );
  }

  void _buzlanmaSablonuDoldur() {
    setState(() {
      _baslikCtrl.text = 'Kış & Buzlanma Uyarısı';
      _icerikCtrl.text =
          'Yoğun kar ve buzlanma nedeniyle Bağlarbaşı Kampüsü ve 2. Etap TOKİ rampalarında seferlerde 5-10 dk gecikme yaşanabilir.';
      _onemliDuyuru = true;
    });
  }

  void _duyuruKaydet(UlasimProvider provider) {
    final baslik = _baslikCtrl.text.trim();
    final icerik = _icerikCtrl.text.trim();
    if (baslik.isEmpty || icerik.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Başlık ve duyuru metnini girin.')),
      );
      return;
    }
    provider.duyuruYayinla(
      baslik: baslik,
      icerik: icerik,
      onemli: _onemliDuyuru,
    );
    _baslikCtrl.clear();
    _icerikCtrl.clear();
    setState(() => _onemliDuyuru = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Duyuru yayınlandı ve yolcu ekranlarına düştü.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: Column(
        children: [
          GumusUstBaslik(
            ustYazi: 'BELEDİYE YÖNETİM PANELİ',
            baslik: const [
              'Yönetici Özeti',
              'Hat, Durak & Sefer',
              'Kullanıcı & Kartlar',
              'Kart Tipi & Tarife',
              'Onay & Duyurular',
            ][_sekme],
            sagIkon: Icons.logout_rounded,
            onSagTik: () => _cikisYap(provider),
            ekstraSagWidget: IconButton(
              tooltip: karanlik ? 'Açık tema' : 'Karanlık tema',
              onPressed: () => provider.karanlikModDegistir(!karanlik),
              icon: Icon(
                karanlik ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
                color: GumusTema.metinAnaRengi(context),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _sekme,
              children: [
                _ozetSekmesi(context, provider),
                SeferYonetimiSekmesi(
                  altSekme: _seferAltSekme,
                  onAltSekmeDegisti: (i) => setState(() => _seferAltSekme = i),
                ),
                KullaniciKartSekmesi(
                  altSekme: _kartUyeAltSekme,
                  onAltSekmeDegisti: (i) =>
                      setState(() => _kartUyeAltSekme = i),
                ),
                KartTipiTarifeSekmesi(
                  altSekme: _tarifeTipAltSekme,
                  onAltSekmeDegisti: (i) =>
                      setState(() => _tarifeTipAltSekme = i),
                ),
                _onayVeDuyuruSekmesi(context, provider),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _YoneticiAltMenu(
        seciliIndex: _sekme,
        bekleyenKayipSayisi: provider.bekleyenKayipKartSayisi,
        bekleyenVizeSayisi: provider.bekleyenBasvuruSayisi,
        onSecildi: (i) => setState(() => _sekme = i),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SEKME 0: YÖNETİCİ ÖZETİ + 6 HIZLI ERİŞİM MODÜLÜ
  // ---------------------------------------------------------------------------

  Widget _ozetSekmesi(BuildContext context, UlasimProvider provider) {
    final tahminiHasilat = provider.aylikToplamHarcama + 18420.0;
    final toplamBinis = provider.aylikBinisSayisi + 742;
    final toplamKart = provider.tumKartKayitlari.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.42,
          children: [
            YoneticiKpiKarti(
              baslik: 'Kayıtlı Hesap',
              deger: '${provider.hesaplar.length}',
              altYazi: '$toplamKart kart · ${provider.blokeKartSayisi} bloke',
              ikon: Icons.people_outline_rounded,
              renk: GumusTema.turuncu,
            ),
            YoneticiKpiKarti(
              baslik: 'Aktif Hat & Durak',
              deger: '${provider.hatlar.length} / ${provider.duraklar.length}',
              altYazi: '${provider.sehirlerArasiHatlar.length} bölgesel hat',
              ikon: Icons.directions_bus_rounded,
              renk: const Color(0xFF0284C7),
            ),
            YoneticiKpiKarti(
              baslik: 'Tahmini Hasılat',
              deger: tlFormatla(tahminiHasilat),
              altYazi: '$toplamBinis aylık biniş',
              ikon: Icons.payments_outlined,
              renk: GumusTema.basari,
            ),
            YoneticiKpiKarti(
              baslik: 'Bekleyen İşlem',
              deger:
                  '${provider.bekleyenBasvuruSayisi + provider.bekleyenKayipKartSayisi}',
              altYazi:
                  '${provider.bekleyenBasvuruSayisi} vize · ${provider.bekleyenKayipKartSayisi} kayıp',
              ikon: Icons.pending_actions_rounded,
              renk: const Color(0xFFD97706),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Yönetim Modülleri',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(context),
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            YoneticiHizliModulKarti(
              baslik: 'Hat & Seferler',
              altYazi: '${provider.hatlar.length} şehir içi hat',
              ikon: Icons.route_rounded,
              renk: GumusTema.turuncu,
              onTap: () => _moduleGit(1, 0),
            ),
            YoneticiHizliModulKarti(
              baslik: 'Durak Yönetimi',
              altYazi: '${provider.duraklar.length} tanımlı durak',
              ikon: Icons.place_outlined,
              renk: const Color(0xFF0F766E),
              onTap: () => _moduleGit(1, 1),
            ),
            YoneticiHizliModulKarti(
              baslik: 'Şehirler Arası',
              altYazi: '${provider.sehirlerArasiHatlar.length} bölgesel hat',
              ikon: Icons.directions_bus_filled_rounded,
              renk: const Color(0xFF0284C7),
              onTap: () => _moduleGit(1, 2),
            ),
            YoneticiHizliModulKarti(
              baslik: 'Kullanıcı & Kart',
              altYazi: '${provider.hesaplar.length} üye · $toplamKart kart',
              ikon: Icons.manage_accounts_outlined,
              renk: const Color(0xFF7C3AED),
              onTap: () => _moduleGit(2, 0),
            ),
            YoneticiHizliModulKarti(
              baslik: 'Bloke & Kayıp',
              altYazi: '${provider.blokeKartSayisi} bloke kart',
              ikon: Icons.block_rounded,
              renk: const Color(0xFFDC2626),
              rozet: provider.bekleyenKayipKartSayisi,
              onTap: () => _moduleGit(2, 1),
            ),
            YoneticiHizliModulKarti(
              baslik: 'Kart Tipleri',
              altYazi: '${provider.kartTipleri.length} kart tipi tanımlı',
              ikon: Icons.style_outlined,
              renk: const Color(0xFFD97706),
              onTap: () => _moduleGit(3, 0),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Yürürlükteki Tarife',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.metinAnaRengi(context),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _moduleGit(3, 1),
                    child: const Text('Düzenle'),
                  ),
                ],
              ),
              _TarifeOzetSatir('Tam Biniş', tlFormatla(provider.tamUcret)),
              _TarifeOzetSatir(
                'Öğrenci Biniş',
                tlFormatla(provider.ogrenciUcret),
              ),
              _TarifeOzetSatir(
                'Kısa Mesafe (≤3 durak)',
                tlFormatla(provider.kisaMesafeUcret),
              ),
              _TarifeOzetSatir(
                '60 dk Aktarma (Tam / Öğr.)',
                '${tlFormatla(provider.tamAktarmaUcret)} / ${tlFormatla(provider.ogrenciAktarmaUcret)}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Vatandaş Destek Bildirimleri (${provider.geriBildirimler.length})',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(context),
          ),
        ),
        const SizedBox(height: 10),
        if (provider.geriBildirimler.isEmpty)
          Container(
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
            padding: const EdgeInsets.all(18),
            child: Text(
              'Henüz yeni talep veya kayıp eşya bildirimi bulunmuyor.',
              style: TextStyle(color: GumusTema.metinIkincilRengi(context)),
            ),
          )
        else
          ...provider.geriBildirimler.map(
            (g) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${g.kategori} · ${g.hatKodu}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: GumusTema.turuncu,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    g.mesaj,
                    style: TextStyle(color: GumusTema.metinAnaRengi(context)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SEKME 4: ONAY & DUYURULAR (Vize Başvuruları + Duyuru Yönetimi)
  // ---------------------------------------------------------------------------

  Widget _onayVeDuyuruSekmesi(BuildContext context, UlasimProvider provider) {
    return Column(
      children: [
        YoneticiAltSekmeBar(
          basliklar: const ['Vize Başvuruları', 'Duyurular'],
          seciliIndex: _onayDuyuruAltSekme,
          onDegisti: (i) => setState(() => _onayDuyuruAltSekme = i),
          rozetler: {0: provider.bekleyenBasvuruSayisi},
        ),
        Expanded(
          child: _onayDuyuruAltSekme == 0
              ? _basvurularSekmesi(context, provider)
              : _duyurularSekmesi(context, provider),
        ),
      ],
    );
  }

  Widget _basvurularSekmesi(BuildContext context, UlasimProvider provider) {
    final filtreli = provider.vizeBasvurulari.where((b) {
      return switch (_vizeFiltre) {
        'beklemede' => b.durum == BasvuruDurumu.beklemede,
        'onaylandi' => b.durum == BasvuruDurumu.onaylandi,
        'reddedildi' => b.durum == BasvuruDurumu.reddedildi,
        _ => true,
      };
    }).toList();

    final filtreler = const [
      ('tumu', 'Tümü'),
      ('beklemede', 'Bekliyor'),
      ('onaylandi', 'Onaylandı'),
      ('reddedildi', 'Reddedildi'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filtreler
                .map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _vizeFiltre == f.$1,
                      selectedColor: GumusTema.seftaliRengi(context),
                      onSelected: (_) => setState(() => _vizeFiltre = f.$1),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (filtreli.isEmpty)
          Container(
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
            padding: const EdgeInsets.all(18),
            child: Text(
              'Bu filtrede vize başvurusu bulunmuyor.',
              style: TextStyle(color: GumusTema.metinIkincilRengi(context)),
            ),
          )
        else
          ...filtreli.map((b) {
            final renk = switch (b.durum) {
              BasvuruDurumu.beklemede => const Color(0xFFD97706),
              BasvuruDurumu.onaylandi => GumusTema.basari,
              BasvuruDurumu.reddedildi => const Color(0xFFDC2626),
            };
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          b.kullaniciAdi,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: GumusTema.metinAnaRengi(context),
                          ),
                        ),
                      ),
                      YoneticiDurumRozeti(metin: b.durum.etiket, renk: renk),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${b.yolcuTipi.ad} · ${b.eposta}',
                    style: TextStyle(
                      fontSize: 13,
                      color: GumusTema.metinIkincilRengi(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    b.belgeBilgisi,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  if (b.durum == BasvuruDurumu.beklemede) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFDC2626)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              provider.vizeBasvurusuKarar(b.id, onayla: false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${b.kullaniciAdi} başvurusu reddedildi.',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.close_rounded, size: 17),
                            label: const Text('Reddet'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: GumusTema.basari,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              provider.vizeBasvurusuKarar(b.id, onayla: true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${b.kullaniciAdi} başvurusu onaylandı.',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.check_rounded, size: 17),
                            label: const Text('Onayla'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _duyurularSekmesi(BuildContext context, UlasimProvider provider) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Container(
          decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Yeni Duyuru Yayınla',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.metinAnaRengi(context),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _buzlanmaSablonuDoldur,
                    icon: const Icon(Icons.ac_unit_rounded, size: 16),
                    label: const Text('Buzlanma Şablonu'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _baslikCtrl,
                decoration: InputDecoration(
                  labelText: 'Duyuru Başlığı',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _icerikCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Duyuru Metni',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: GumusTema.turuncu,
                value: _onemliDuyuru,
                onChanged: (v) => setState(() => _onemliDuyuru = v),
                title: Text(
                  'Acil / Önemli Uyarı olarak işaretle',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: GumusTema.turuncu,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _duyuruKaydet(provider),
                  icon: const Icon(Icons.campaign_rounded, size: 19),
                  label: const Text(
                    'Yolculara Yayınla',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Yayındaki Duyurular (${provider.duyurular.length})',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(context),
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(provider.duyurular.length, (i) {
          final d = provider.duyurular[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  d.onemli
                      ? Icons.warning_amber_rounded
                      : Icons.notifications_none_rounded,
                  color: d.onemli
                      ? GumusTema.turuncu
                      : GumusTema.metinIkincilRengi(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.baslik,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        d.icerik,
                        style: TextStyle(
                          fontSize: 12.8,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.tarihEtiketi,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: GumusTema.metinSolukRengi(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Duyuruyu sil',
                  onPressed: () => provider.duyuruSil(i),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFDC2626),
                    size: 20,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _YoneticiAltMenu extends StatelessWidget {
  final int seciliIndex;
  final int bekleyenKayipSayisi;
  final int bekleyenVizeSayisi;
  final ValueChanged<int> onSecildi;

  const _YoneticiAltMenu({
    required this.seciliIndex,
    required this.bekleyenKayipSayisi,
    required this.bekleyenVizeSayisi,
    required this.onSecildi,
  });

  @override
  Widget build(BuildContext context) {
    final ogeler = [
      (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Özet', 0),
      (Icons.directions_bus_outlined, Icons.directions_bus_rounded, 'Seferler', 0),
      (Icons.manage_accounts_outlined, Icons.manage_accounts_rounded, 'Kart & Üye', bekleyenKayipSayisi),
      (Icons.payments_outlined, Icons.payments_rounded, 'Tarife & Tip', 0),
      (Icons.verified_user_outlined, Icons.verified_user_rounded, 'Onay & Duyuru', bekleyenVizeSayisi),
    ];
    final pasifRenk = GumusTema.metinIkincilRengi(context);

    return Container(
      decoration: BoxDecoration(
        color: GumusTema.kartRengi(context),
        border: Border(
          top: BorderSide(color: GumusTema.kenarlikRengi(context)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: List.generate(ogeler.length, (i) {
              final secili = i == seciliIndex;
              final renk = secili ? GumusTema.turuncu : pasifRenk;
              final rozet = ogeler[i].$4;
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
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: secili
                                ? GumusTema.seftaliRengi(context)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                secili ? ogeler[i].$2 : ogeler[i].$1,
                                color: renk,
                                size: 21,
                              ),
                              if (rozet > 0)
                                Positioned(
                                  right: -7,
                                  top: -4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.5,
                                      vertical: 1,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: GumusTema.turuncu,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$rozet',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ogeler[i].$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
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

class _TarifeOzetSatir extends StatelessWidget {
  final String ad;
  final String fiyat;

  const _TarifeOzetSatir(this.ad, this.fiyat);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            ad,
            style: TextStyle(
              fontSize: 13.5,
              color: GumusTema.metinIkincilRengi(context),
            ),
          ),
          Text(
            fiyat,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: GumusTema.metinAnaRengi(context),
            ),
          ),
        ],
      ),
    );
  }
}
