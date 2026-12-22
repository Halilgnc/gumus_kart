import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/ulasim_provider.dart';
import '../../theme/gumus_tema.dart';
import '../../widgets/ortak.dart';
import 'yonetici_ortak.dart';

/// Yönetici Paneli — Tarife & Tip Sekmesi:
/// 0: Kart Tipleri · 1: Tarifeler
class KartTipiTarifeSekmesi extends StatefulWidget {
  final int altSekme;
  final ValueChanged<int> onAltSekmeDegisti;

  const KartTipiTarifeSekmesi({
    super.key,
    required this.altSekme,
    required this.onAltSekmeDegisti,
  });

  @override
  State<KartTipiTarifeSekmesi> createState() => _KartTipiTarifeSekmesiState();
}

class _KartTipiTarifeSekmesiState extends State<KartTipiTarifeSekmesi> {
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
    _tamCtrl.dispose();
    _ogrCtrl.dispose();
    _kisaCtrl.dispose();
    _tamAktarmaCtrl.dispose();
    _ogrAktarmaCtrl.dispose();
    super.dispose();
  }

  void _tarifeAlanlariniSenkronla(UlasimProvider p) {
    _tamCtrl.text = p.tamUcret.toStringAsFixed(2);
    _ogrCtrl.text = p.ogrenciUcret.toStringAsFixed(2);
    _kisaCtrl.text = p.kisaMesafeUcret.toStringAsFixed(2);
    _tamAktarmaCtrl.text = p.tamAktarmaUcret.toStringAsFixed(2);
    _ogrAktarmaCtrl.text = p.ogrenciAktarmaUcret.toStringAsFixed(2);
  }

  void _mesaj(String metin) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(metin)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    return Column(
      children: [
        YoneticiAltSekmeBar(
          basliklar: const ['Kart Tipleri', 'Tarifeler'],
          seciliIndex: widget.altSekme,
          onDegisti: (i) {
            if (i == 1) _tarifeAlanlariniSenkronla(provider);
            widget.onAltSekmeDegisti(i);
          },
        ),
        Expanded(
          child: widget.altSekme == 0
              ? _kartTipleriBolumu(context, provider)
              : _tarifelerBolumu(context, provider),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 0: KART TİPLERİ
  // ---------------------------------------------------------------------------

  Widget _kartTipleriBolumu(BuildContext context, UlasimProvider provider) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Kart Tipleri (${provider.kartTipleri.length})',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: GumusTema.turuncu,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _kartTipiFormSheetAc(context, provider),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Yeni Tip'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...provider.kartTipleri.map(
          (tip) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 14,
                      height: 36,
                      decoration: BoxDecoration(
                        color: tip.renk,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tip.ad,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          if (tip.aciklama.isNotEmpty)
                            Text(
                              tip.aciklama,
                              style: TextStyle(
                                fontSize: 12,
                                color: GumusTema.metinIkincilRengi(context),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      activeTrackColor: GumusTema.turuncu,
                      value: tip.aktif,
                      onChanged: (v) => provider.kartTipiGuncelle(
                        id: tip.id,
                        ad: tip.ad,
                        aciklama: tip.aciklama,
                        binisUcreti: tip.binisUcreti,
                        aktarmaUcreti: tip.aktarmaUcreti,
                        ucretsizMi: tip.ucretsizMi,
                        vizeGerekliMi: tip.vizeGerekliMi,
                        sadeModOnerilir: tip.sadeModOnerilir,
                        aktif: v,
                        renk: tip.renk,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    YoneticiDurumRozeti(
                      metin: tip.ucretsizMi
                          ? 'Ücretsiz Biniş'
                          : 'Biniş ${tlFormatla(tip.binisUcreti)}',
                      renk: tip.renk,
                    ),
                    if (!tip.ucretsizMi)
                      YoneticiDurumRozeti(
                        metin: 'Aktarma ${tlFormatla(tip.aktarmaUcreti)}',
                        renk: const Color(0xFF0284C7),
                      ),
                    if (tip.vizeGerekliMi)
                      const YoneticiDurumRozeti(
                        metin: 'Vize Gerekli',
                        renk: Color(0xFFD97706),
                      ),
                    if (tip.sadeModOnerilir)
                      const YoneticiDurumRozeti(
                        metin: 'Sade Mod Önerilir',
                        renk: GumusTema.basari,
                      ),
                    if (tip.sistemTipiMi)
                      YoneticiDurumRozeti(
                        metin: 'Sistem Tipi',
                        renk: GumusTema.metinIkincilRengi(context),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => _kartTipiFormSheetAc(
                          context,
                          provider,
                          duzenlenecek: tip,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Düzenle'),
                      ),
                    ),
                    if (!tip.sistemTipiMi) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Kart tipini sil',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFDC2626),
                        ),
                        onPressed: () {
                          final hata = provider.kartTipiSil(tip.id);
                          _mesaj(hata ?? '${tip.ad} silindi.');
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _kartTipiFormSheetAc(
    BuildContext context,
    UlasimProvider provider, {
    KartTipiTanimi? duzenlenecek,
  }) async {
    final adCtrl = TextEditingController(text: duzenlenecek?.ad ?? '');
    final aciklamaCtrl =
        TextEditingController(text: duzenlenecek?.aciklama ?? '');
    final binisCtrl = TextEditingController(
      text: (duzenlenecek?.binisUcreti ?? 20.0).toStringAsFixed(2),
    );
    final aktarmaCtrl = TextEditingController(
      text: (duzenlenecek?.aktarmaUcreti ?? 10.0).toStringAsFixed(2),
    );
    var ucretsiz = duzenlenecek?.ucretsizMi ?? false;
    var vizeGerekli = duzenlenecek?.vizeGerekliMi ?? false;
    var sadeMod = duzenlenecek?.sadeModOnerilir ?? false;
    var aktif = duzenlenecek?.aktif ?? true;
    var renk = duzenlenecek?.renk ?? yoneticiRenkPaleti.first;

    await yoneticiSheetAc<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                YoneticiSheetBaslik(
                  baslik: duzenlenecek == null
                      ? 'Yeni Kart Tipi'
                      : '${duzenlenecek.ad} Düzenle',
                  altBaslik: duzenlenecek != null &&
                          (duzenlenecek.id == 'tam' ||
                              duzenlenecek.id == 'ogrenci')
                      ? 'Ücret değişikliği şehir içi tarifeye otomatik yansır'
                      : 'Kart tipi ücret ve kural ayarları',
                ),
                TextField(
                  controller: adCtrl,
                  decoration: InputDecoration(
                    labelText: 'Kart Tipi Adı',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: aciklamaCtrl,
                  decoration: InputDecoration(
                    labelText: 'Açıklama',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: GumusTema.turuncu,
                  value: ucretsiz,
                  onChanged: (v) => setModalState(() => ucretsiz = v),
                  title: const Text('Ücretsiz Biniş'),
                ),
                if (!ucretsiz)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: binisCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Biniş Ücreti (₺)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: aktarmaCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Aktarma Ücreti (₺)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: GumusTema.turuncu,
                  value: vizeGerekli,
                  onChanged: (v) => setModalState(() => vizeGerekli = v),
                  title: const Text('Yıllık Vize / Belge Gerekli'),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: GumusTema.turuncu,
                  value: sadeMod,
                  onChanged: (v) => setModalState(() => sadeMod = v),
                  title: const Text('65+ Sade Arayüz Öner'),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: yoneticiRenkPaleti.map((c) {
                    final secili = renk.toARGB32() == c.toARGB32();
                    return InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => setModalState(() => renk = c),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: secili
                              ? Border.all(
                                  color: GumusTema.metinAnaRengi(ctx),
                                  width: 2.5,
                                )
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: GumusTema.turuncu,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      final binis = double.tryParse(
                            binisCtrl.text.trim().replaceAll(',', '.'),
                          ) ??
                          0.0;
                      final aktarma = double.tryParse(
                            aktarmaCtrl.text.trim().replaceAll(',', '.'),
                          ) ??
                          0.0;
                      if (adCtrl.text.trim().isEmpty || (!ucretsiz && binis < 0)) {
                        _mesaj('Lütfen geçerli kart tipi bilgisi girin.');
                        return;
                      }
                      if (duzenlenecek == null) {
                        provider.kartTipiEkle(
                          ad: adCtrl.text,
                          aciklama: aciklamaCtrl.text,
                          binisUcreti: binis,
                          aktarmaUcreti: aktarma,
                          ucretsizMi: ucretsiz,
                          vizeGerekliMi: vizeGerekli,
                          sadeModOnerilir: sadeMod,
                          renk: renk,
                        );
                        _mesaj('Yeni kart tipi eklendi.');
                      } else {
                        provider.kartTipiGuncelle(
                          id: duzenlenecek.id,
                          ad: adCtrl.text,
                          aciklama: aciklamaCtrl.text,
                          binisUcreti: binis,
                          aktarmaUcreti: aktarma,
                          ucretsizMi: ucretsiz,
                          vizeGerekliMi: vizeGerekli,
                          sadeModOnerilir: sadeMod,
                          aktif: aktif,
                          renk: renk,
                        );
                        _tarifeAlanlariniSenkronla(provider);
                        _mesaj('Kart tipi güncellendi.');
                      }
                      Navigator.pop(ctx);
                    },
                    child: Text(
                      duzenlenecek == null ? 'Tipi Kaydet' : 'Güncelle',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    adCtrl.dispose();
    aciklamaCtrl.dispose();
    binisCtrl.dispose();
    aktarmaCtrl.dispose();
  }

  // ---------------------------------------------------------------------------
  // 1: TARİFELER
  // ---------------------------------------------------------------------------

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
      _mesaj('Lütfen geçerli ücret değerleri girin.');
      return;
    }

    provider.tarifeGuncelle(
      tam: tam,
      ogrenci: ogr,
      kisaMesafe: kisa,
      tamAktarma: tamA,
      ogrenciAktarma: ogrA,
    );
    _mesaj('Tarife güncellendi ve Kart Tipleri ile senkronize edildi.');
  }

  Widget _tarifelerBolumu(BuildContext context, UlasimProvider provider) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                'Değişiklikler QR Biniş, Yol Tarifi ve Kart Tiplerine anında yansır.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
              const SizedBox(height: 14),
              _tarifeAlan('Tam Biniş Ücreti (₺)', _tamCtrl),
              const SizedBox(height: 10),
              _tarifeAlan('Öğrenci Biniş Ücreti (₺)', _ogrCtrl),
              const SizedBox(height: 10),
              _tarifeAlan('Kısa Mesafe Ücreti (₺)', _kisaCtrl),
              const SizedBox(height: 10),
              _tarifeAlan('60 dk Aktarma — Tam (₺)', _tamAktarmaCtrl),
              const SizedBox(height: 10),
              _tarifeAlan('60 dk Aktarma — Öğrenci (₺)', _ogrAktarmaCtrl),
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

  Widget _tarifeAlan(String etiket, TextEditingController controller) {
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
