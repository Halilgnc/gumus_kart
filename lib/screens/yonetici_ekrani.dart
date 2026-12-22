import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'giris_ekrani.dart';

/// Belediye Yönetici Paneli (B1): Özet, Başvuru Onay, Duyuru/Buzlanma ve Tarife Yönetimi.
class YoneticiEkrani extends StatefulWidget {
  const YoneticiEkrani({super.key});

  @override
  State<YoneticiEkrani> createState() => _YoneticiEkraniState();
}

class _YoneticiEkraniState extends State<YoneticiEkrani> {
  int _sekme = 0;

  // Duyuru formu kontrolcüleri
  final _baslikCtrl = TextEditingController();
  final _icerikCtrl = TextEditingController();
  bool _onemliDuyuru = false;

  // Tarife formu kontrolcüleri
  late final TextEditingController _tamCtrl;
  late final TextEditingController _ogrCtrl;
  late final TextEditingController _kisaCtrl;
  late final TextEditingController _tamAktarmaCtrl;
  late final TextEditingController _ogrAktarmaCtrl;

  @override
  void initState() {
    super.initState();
    final p = context.read<UlasimProvider>();
    _tamCtrl = TextEditingController(text: p.tamUcret.toStringAsFixed(2));
    _ogrCtrl = TextEditingController(text: p.ogrenciUcret.toStringAsFixed(2));
    _kisaCtrl =
        TextEditingController(text: p.kisaMesafeUcret.toStringAsFixed(2));
    _tamAktarmaCtrl =
        TextEditingController(text: p.tamAktarmaUcret.toStringAsFixed(2));
    _ogrAktarmaCtrl =
        TextEditingController(text: p.ogrenciAktarmaUcret.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _baslikCtrl.dispose();
    _icerikCtrl.dispose();
    _tamCtrl.dispose();
    _ogrCtrl.dispose();
    _kisaCtrl.dispose();
    _tamAktarmaCtrl.dispose();
    _ogrAktarmaCtrl.dispose();
    super.dispose();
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

  void _tarifeKaydet(UlasimProvider provider) {
    double? oku(TextEditingController c) =>
        double.tryParse(c.text.trim().replaceAll(',', '.'));

    final tam = oku(_tamCtrl);
    final ogr = oku(_ogrCtrl);
    final kisa = oku(_kisaCtrl);
    final tamA = oku(_tamAktarmaCtrl);
    final ogrA = oku(_ogrAktarmaCtrl);

    if (tam == null ||
        ogr == null ||
        kisa == null ||
        tamA == null ||
        ogrA == null ||
        tam <= 0 ||
        ogr <= 0 ||
        kisa <= 0 ||
        tamA < 0 ||
        ogrA < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen geçerli ücret değerleri girin.')),
      );
      return;
    }

    provider.tarifeGuncelle(
      tam: tam,
      ogrenci: ogr,
      kisaMesafe: kisa,
      tamAktarma: tamA,
      ogrenciAktarma: ogrA,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tarife güncellendi. QR biniş ve yol tarifine yansıdı.'),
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
              'Vize Başvuruları',
              'Duyuru Yönetimi',
              'Tarife Yönetimi',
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
                _basvurularSekmesi(context, provider),
                _duyurularSekmesi(context, provider),
                _tarifelerSekmesi(context, provider),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _YoneticiAltMenu(
        seciliIndex: _sekme,
        bekleyenSayisi: provider.bekleyenBasvuruSayisi,
        onSecildi: (i) => setState(() => _sekme = i),
      ),
    );
  }

  Widget _ozetSekmesi(BuildContext context, UlasimProvider provider) {
    final tahminiHasilat = provider.aylikToplamHarcama + 18420.0;
    final toplamBinis = provider.aylikBinisSayisi + 742;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.38,
          children: [
            _KpiKarti(
              baslik: 'Kayıtlı Hesap',
              deger: '${provider.hesaplar.length}',
              altYazi: '${provider.kartlar.length} aktif kart',
              ikon: Icons.people_outline_rounded,
              renk: GumusTema.turuncu,
            ),
            _KpiKarti(
              baslik: 'Toplam Biniş',
              deger: '$toplamBinis',
              altYazi: 'Bu ay şehir içi',
              ikon: Icons.directions_bus_rounded,
              renk: const Color(0xFF0284C7),
            ),
            _KpiKarti(
              baslik: 'Tahmini Hasılat',
              deger: tlFormatla(tahminiHasilat),
              altYazi: 'Aktif tarife bazlı',
              ikon: Icons.payments_outlined,
              renk: GumusTema.basari,
            ),
            _KpiKarti(
              baslik: 'Bekleyen Vize',
              deger: '${provider.bekleyenBasvuruSayisi}',
              altYazi: '${provider.duyurular.length} aktif duyuru',
              ikon: Icons.verified_user_outlined,
              renk: const Color(0xFFD97706),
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
              Text(
                'Yürürlükteki Tarife',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 10),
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

  Widget _basvurularSekmesi(BuildContext context, UlasimProvider provider) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      itemCount: provider.vizeBasvurulari.length,
      itemBuilder: (_, i) {
        final b = provider.vizeBasvurulari[i];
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: renk.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      b.durum.etiket,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: renk,
                      ),
                    ),
                  ),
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
                              content: Text('${b.kullaniciAdi} başvurusu reddedildi.'),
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
                              content: Text('${b.kullaniciAdi} başvurusu onaylandı.'),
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
      },
    );
  }

  Widget _duyurularSekmesi(BuildContext context, UlasimProvider provider) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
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

  Widget _tarifelerSekmesi(BuildContext context, UlasimProvider provider) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Container(
          decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Şehir İçi Ücret Tarifesi (₺)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Değişiklikler anında QR Biniş, Cüzdan ve Yol Tarifi ekranlarına yansır.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
              const SizedBox(height: 14),
              _TarifeAlan('Tam Biniş Ücreti (₺)', _tamCtrl),
              const SizedBox(height: 10),
              _TarifeAlan('Öğrenci Biniş Ücreti (₺)', _ogrCtrl),
              const SizedBox(height: 10),
              _TarifeAlan('Kısa Mesafe Ücreti (₺)', _kisaCtrl),
              const SizedBox(height: 10),
              _TarifeAlan('60 dk Aktarma — Tam (₺)', _tamAktarmaCtrl),
              const SizedBox(height: 10),
              _TarifeAlan('60 dk Aktarma — Öğrenci (₺)', _ogrAktarmaCtrl),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: GumusTema.turuncu,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => _tarifeKaydet(provider),
                  icon: const Icon(Icons.save_rounded, size: 19),
                  label: const Text(
                    'Tarifeyi Kaydet & Yayınla',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _YoneticiAltMenu extends StatelessWidget {
  final int seciliIndex;
  final int bekleyenSayisi;
  final ValueChanged<int> onSecildi;

  const _YoneticiAltMenu({
    required this.seciliIndex,
    required this.bekleyenSayisi,
    required this.onSecildi,
  });

  @override
  Widget build(BuildContext context) {
    final ogeler = [
      (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Özet'),
      (Icons.verified_user_outlined, Icons.verified_user_rounded, 'Başvurular'),
      (Icons.campaign_outlined, Icons.campaign_rounded, 'Duyurular'),
      (Icons.payments_outlined, Icons.payments_rounded, 'Tarifeler'),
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
          height: 64,
          child: Row(
            children: List.generate(ogeler.length, (i) {
              final secili = i == seciliIndex;
              final renk = secili ? GumusTema.turuncu : pasifRenk;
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
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                secili ? ogeler[i].$2 : ogeler[i].$1,
                                color: renk,
                                size: 22,
                              ),
                              if (i == 1 && bekleyenSayisi > 0)
                                Positioned(
                                  right: -7,
                                  top: -4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: GumusTema.turuncu,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$bekleyenSayisi',
                                      style: const TextStyle(
                                        fontSize: 9.5,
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

class _KpiKarti extends StatelessWidget {
  final String baslik;
  final String deger;
  final String altYazi;
  final IconData ikon;
  final Color renk;

  const _KpiKarti({
    required this.baslik,
    required this.deger,
    required this.altYazi,
    required this.ikon,
    required this.renk,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                baslik,
                style: TextStyle(
                  fontSize: 12.2,
                  fontWeight: FontWeight.w600,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
              Icon(ikon, color: renk, size: 19),
            ],
          ),
          Text(
            deger,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: GumusTema.metinAnaRengi(context),
            ),
          ),
          Text(
            altYazi,
            style: TextStyle(
              fontSize: 11,
              color: GumusTema.metinSolukRengi(context),
            ),
          ),
        ],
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

class _TarifeAlan extends StatelessWidget {
  final String etiket;
  final TextEditingController controller;

  const _TarifeAlan(this.etiket, this.controller);

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: etiket,
        prefixIcon: const Icon(
          Icons.currency_lira_rounded,
          color: GumusTema.turuncu,
          size: 19,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
