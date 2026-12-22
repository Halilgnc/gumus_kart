import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/ulasim_provider.dart';
import '../../theme/gumus_tema.dart';
import '../../widgets/ortak.dart';
import 'yonetici_ortak.dart';

/// Yönetici Paneli — Seferler Sekmesi:
/// 0: Hatlar & Seferler · 1: Duraklar · 2: Şehirler Arası
class SeferYonetimiSekmesi extends StatefulWidget {
  final int altSekme;
  final ValueChanged<int> onAltSekmeDegisti;

  const SeferYonetimiSekmesi({
    super.key,
    required this.altSekme,
    required this.onAltSekmeDegisti,
  });

  @override
  State<SeferYonetimiSekmesi> createState() => _SeferYonetimiSekmesiState();
}

class _SeferYonetimiSekmesiState extends State<SeferYonetimiSekmesi> {
  final _durakAramaCtrl = TextEditingController();
  String _durakSorgu = '';

  @override
  void dispose() {
    _durakAramaCtrl.dispose();
    super.dispose();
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
          basliklar: const ['Hatlar & Seferler', 'Duraklar', 'Şehirler Arası'],
          seciliIndex: widget.altSekme,
          onDegisti: widget.onAltSekmeDegisti,
        ),
        Expanded(
          child: switch (widget.altSekme) {
            0 => _hatlarBolumu(context, provider),
            1 => _duraklarBolumu(context, provider),
            _ => _sehirlerArasiBolumu(context, provider),
          },
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 0: HATLAR & SEFER SAATLERİ
  // ---------------------------------------------------------------------------

  Widget _hatlarBolumu(BuildContext context, UlasimProvider provider) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Şehir İçi Hatlar (${provider.hatlar.length})',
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
              onPressed: () => _hatFormSheetAc(context, provider),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Yeni Hat'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...provider.hatlar.map(
          (hat) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
            padding: const EdgeInsets.all(14),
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
                        color: hat.renk,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        hat.kod,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hat.ad,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${hat.tip.ad} · ${hat.durakIdleri.length} durak · '
                            '${hat.ilkSaat}–${hat.sonSaat} (${hat.seferSaatleri.length} sefer)',
                            style: TextStyle(
                              fontSize: 11.8,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ],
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
                      metin: 'Tam ${tlFormatla(hat.tamUcret)}',
                      renk: GumusTema.turuncu,
                    ),
                    YoneticiDurumRozeti(
                      metin: 'Öğr. ${tlFormatla(hat.ogrenciUcret)}',
                      renk: const Color(0xFF0284C7),
                    ),
                    YoneticiDurumRozeti(
                      metin: '${hat.seferAraligiDakika} dk aralık',
                      renk: GumusTema.basari,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () =>
                            _hatFormSheetAc(context, provider, duzenlenecek: hat),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Düzenle'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: GumusTema.seftaliRengi(context),
                          foregroundColor: GumusTema.turuncu,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () =>
                            _seferSaatleriSheetAc(context, hat.id),
                        icon: const Icon(Icons.schedule_rounded, size: 16),
                        label: const Text('Seferler'),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Hattı sil',
                      onPressed: () => _hatSilOnay(context, provider, hat),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _hatSilOnay(
    BuildContext context,
    UlasimProvider provider,
    Hat hat,
  ) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${hat.kod} Hattını Sil'),
        content: Text('${hat.ad} hattı ve ilişkili alarmlar silinecek. Onaylıyor musunuz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (onay != true) return;
    final hata = provider.hatSil(hat.id);
    _mesaj(hata ?? '${hat.kod} hattı silindi.');
  }

  Future<void> _hatFormSheetAc(
    BuildContext context,
    UlasimProvider provider, {
    Hat? duzenlenecek,
  }) async {
    final kodCtrl = TextEditingController(text: duzenlenecek?.kod ?? '');
    final adCtrl = TextEditingController(text: duzenlenecek?.ad ?? '');
    final durakDkCtrl = TextEditingController(
      text: '${duzenlenecek?.duraklarArasiDakika ?? 3}',
    );
    final aralikCtrl = TextEditingController(
      text: '${duzenlenecek?.seferAraligiDakika ?? 20}',
    );
    final tamCtrl = TextEditingController(
      text: (duzenlenecek?.tamUcret ?? provider.tamUcret).toStringAsFixed(2),
    );
    final ogrCtrl = TextEditingController(
      text: (duzenlenecek?.ogrenciUcret ?? provider.ogrenciUcret)
          .toStringAsFixed(2),
    );
    var tip = duzenlenecek?.tip ?? HatTipi.otobus;
    var renk = duzenlenecek?.renk ?? yoneticiRenkPaleti.first;
    final seciliDuraklar = List<String>.of(
      duzenlenecek?.durakIdleri ??
          provider.duraklar.take(2).map((d) => d.id),
    );
    String? eklenecekDurakId;

    await yoneticiSheetAc<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final musaitDuraklar = provider.duraklar
              .where((d) => !seciliDuraklar.contains(d.id))
              .toList();
          if (musaitDuraklar.isNotEmpty &&
              (eklenecekDurakId == null ||
                  !musaitDuraklar.any((d) => d.id == eklenecekDurakId))) {
            eklenecekDurakId = musaitDuraklar.first.id;
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  YoneticiSheetBaslik(
                    baslik: duzenlenecek == null ? 'Yeni Hat Ekle' : '${duzenlenecek.kod} Hattını Düzenle',
                    altBaslik: 'Hat bilgileri, ücretler ve güzergah durak sırası',
                  ),
                  Row(
                    children: [
                      SizedBox(
                        width: 100,
                        child: TextField(
                          controller: kodCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: 'Kod',
                            hintText: 'B3',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: adCtrl,
                          decoration: InputDecoration(
                            labelText: 'Hat Adı',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: HatTipi.values
                        .map(
                          (t) => ChoiceChip(
                            label: Text(t.ad),
                            selected: tip == t,
                            selectedColor: GumusTema.seftaliRengi(ctx),
                            onSelected: (_) => setModalState(() => tip = t),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: durakDkCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Durak arası (dk)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: aralikCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Sefer aralığı (dk)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: tamCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Tam (₺)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: ogrCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Öğrenci (₺)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Hat Rengi',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinAnaRengi(ctx),
                    ),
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
                          width: 30,
                          height: 30,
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
                          child: secili
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 16,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Güzergah Durak Sırası (${seciliDuraklar.length})',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinAnaRengi(ctx),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (musaitDuraklar.isNotEmpty)
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: eklenecekDurakId,
                            items: musaitDuraklar
                                .map(
                                  (d) => DropdownMenuItem(
                                    value: d.id,
                                    child: Text(
                                      d.ad,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setModalState(() => eklenecekDurakId = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: eklenecekDurakId == null
                              ? null
                              : () => setModalState(
                                    () => seciliDuraklar.add(eklenecekDurakId!),
                                  ),
                          child: const Text('Ekle'),
                        ),
                      ],
                    ),
                  const SizedBox(height: 6),
                  ...List.generate(seciliDuraklar.length, (idx) {
                    final d = provider.duraklar.firstWhere(
                      (e) => e.id == seciliDuraklar[idx],
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: GumusTema.ayiriciRengi(ctx),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '${idx + 1}.',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: GumusTema.turuncu,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              d.ad,
                              style: const TextStyle(fontSize: 12.8),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                            onPressed: idx == 0
                                ? null
                                : () => setModalState(() {
                                      final t = seciliDuraklar.removeAt(idx);
                                      seciliDuraklar.insert(idx - 1, t);
                                    }),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                            onPressed: idx == seciliDuraklar.length - 1
                                ? null
                                : () => setModalState(() {
                                      final t = seciliDuraklar.removeAt(idx);
                                      seciliDuraklar.insert(idx + 1, t);
                                    }),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFFDC2626),
                            ),
                            onPressed: seciliDuraklar.length <= 2
                                ? null
                                : () => setModalState(
                                      () => seciliDuraklar.removeAt(idx),
                                    ),
                          ),
                        ],
                      ),
                    );
                  }),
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
                        final durakDk = int.tryParse(durakDkCtrl.text.trim()) ?? 0;
                        final aralik = int.tryParse(aralikCtrl.text.trim()) ?? 0;
                        final tam = double.tryParse(
                              tamCtrl.text.trim().replaceAll(',', '.'),
                            ) ??
                            0;
                        final ogr = double.tryParse(
                              ogrCtrl.text.trim().replaceAll(',', '.'),
                            ) ??
                            0;
                        if (kodCtrl.text.trim().isEmpty ||
                            adCtrl.text.trim().isEmpty ||
                            seciliDuraklar.length < 2 ||
                            durakDk <= 0 ||
                            aralik <= 0 ||
                            tam <= 0) {
                          _mesaj('Lütfen tüm alanları ve en az 2 durak girin.');
                          return;
                        }
                        if (duzenlenecek == null) {
                          provider.hatEkle(
                            kod: kodCtrl.text,
                            ad: adCtrl.text,
                            tip: tip,
                            renk: renk,
                            durakIdleri: seciliDuraklar,
                            duraklarArasiDakika: durakDk,
                            seferAraligiDakika: aralik,
                            tamUcret: tam,
                            ogrenciUcret: ogr,
                          );
                          _mesaj('${kodCtrl.text.trim().toUpperCase()} hattı eklendi.');
                        } else {
                          provider.hatGuncelle(
                            id: duzenlenecek.id,
                            kod: kodCtrl.text,
                            ad: adCtrl.text,
                            tip: tip,
                            renk: renk,
                            durakIdleri: seciliDuraklar,
                            duraklarArasiDakika: durakDk,
                            seferAraligiDakika: aralik,
                            tamUcret: tam,
                            ogrenciUcret: ogr,
                          );
                          _mesaj('${kodCtrl.text.trim().toUpperCase()} hattı güncellendi.');
                        }
                        Navigator.pop(ctx);
                      },
                      child: Text(
                        duzenlenecek == null ? 'Hattı Kaydet' : 'Değişiklikleri Kaydet',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    kodCtrl.dispose();
    adCtrl.dispose();
    durakDkCtrl.dispose();
    aralikCtrl.dispose();
    tamCtrl.dispose();
    ogrCtrl.dispose();
  }

  Future<void> _seferSaatleriSheetAc(BuildContext context, String hatId) async {
    final yeniSaatCtrl = TextEditingController();
    final basCtrl = TextEditingController(text: '07:00');
    final bitCtrl = TextEditingController(text: '21:00');
    final araCtrl = TextEditingController(text: '30');
    var gun = TarifeGunu.haftaIci;
    var donus = false;

    await yoneticiSheetAc<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final p = ctx.watch<UlasimProvider>();
          final hat = p.hatBul(hatId);
          final saatler = hat.saatlerGetir(gun: gun, donus: donus);

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  YoneticiSheetBaslik(
                    baslik: '${hat.kod} Sefer Saatleri',
                    altBaslik: '${hat.ad} · ${saatler.length} aktif kalkış saati',
                  ),
                  Wrap(
                    spacing: 8,
                    children: TarifeGunu.values
                        .map(
                          (g) => ChoiceChip(
                            label: Text(g.etiket),
                            selected: gun == g,
                            selectedColor: GumusTema.seftaliRengi(ctx),
                            onSelected: (_) => setModalState(() => gun = g),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Gidiş'),
                        selected: !donus,
                        selectedColor: GumusTema.seftaliRengi(ctx),
                        onSelected: (_) => setModalState(() => donus = false),
                      ),
                      ChoiceChip(
                        label: const Text('Dönüş'),
                        selected: donus,
                        selectedColor: GumusTema.seftaliRengi(ctx),
                        onSelected: (_) => setModalState(() => donus = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: yeniSaatCtrl,
                          keyboardType: TextInputType.datetime,
                          decoration: InputDecoration(
                            labelText: 'Yeni Saat (SS:DD)',
                            hintText: '09:15',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: GumusTema.turuncu,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          final ok = p.hatSeferSaatiEkle(
                            hatId: hatId,
                            gun: gun,
                            donus: donus,
                            saat: yeniSaatCtrl.text,
                          );
                          if (ok) {
                            yeniSaatCtrl.clear();
                            _mesaj('Sefer saati eklendi.');
                          } else {
                            _mesaj('Geçerli (SS:DD) ve tekrar etmeyen saat girin.');
                          }
                        },
                        child: const Text('Ekle'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: GumusTema.ayiriciRengi(ctx),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Toplu Saat Üret (mevcut listeyi yeniler)',
                          style: TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w700,
                            color: GumusTema.metinAnaRengi(ctx),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: basCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'İlk',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: bitCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Son',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: araCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Dk',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              final hata = p.hatSeferSaatleriTopluUret(
                                hatId: hatId,
                                gun: gun,
                                donus: donus,
                                baslangic: basCtrl.text,
                                bitis: bitCtrl.text,
                                aralikDakika:
                                    int.tryParse(araCtrl.text.trim()) ?? 0,
                              );
                              _mesaj(hata ?? 'Sefer saatleri toplu olarak yenilendi.');
                            },
                            icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                            label: const Text('Toplu Üret'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: saatler
                        .map(
                          (s) => InputChip(
                            label: Text(
                              s,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onDeleted: () {
                              final hata = p.hatSeferSaatiSil(
                                hatId: hatId,
                                gun: gun,
                                donus: donus,
                                saat: s,
                              );
                              if (hata != null) _mesaj(hata);
                            },
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    yeniSaatCtrl.dispose();
    basCtrl.dispose();
    bitCtrl.dispose();
    araCtrl.dispose();
  }

  // ---------------------------------------------------------------------------
  // 1: DURAKLAR
  // ---------------------------------------------------------------------------

  Widget _duraklarBolumu(BuildContext context, UlasimProvider provider) {
    final q = _durakSorgu.toLowerCase().trim();
    final filtreli = provider.duraklar.where((d) {
      if (q.isEmpty) return true;
      return d.ad.toLowerCase().contains(q) || d.kod.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _durakAramaCtrl,
                onChanged: (v) => setState(() => _durakSorgu = v),
                decoration: InputDecoration(
                  hintText: 'Durak adı veya kodu ara...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: GumusTema.turuncu,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _durakFormSheetAc(context, provider),
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: const Text('Ekle'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...filtreli.map((durak) {
          final hatlar = provider.duraktanGecenHatlar(durak.id);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: GumusTema.seftaliRengi(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.place_outlined,
                        color: GumusTema.turuncu,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            durak.ad,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          Text(
                            '${durak.kod} · ${durak.konum.latitude.toStringAsFixed(4)}, '
                            '${durak.konum.longitude.toStringAsFixed(4)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Durağı düzenle',
                      icon: const Icon(Icons.edit_outlined, size: 19),
                      onPressed: () => _durakFormSheetAc(
                        context,
                        provider,
                        duzenlenecek: durak,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Durağı sil',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: Color(0xFFDC2626),
                      ),
                      onPressed: () {
                        final hata = provider.durakSil(durak.id);
                        _mesaj(hata ?? '${durak.ad} durağı silindi.');
                      },
                    ),
                  ],
                ),
                if (hatlar.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: hatlar
                        .map(
                          (h) => YoneticiDurumRozeti(
                            metin: h.kod,
                            renk: h.renk,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Future<void> _durakFormSheetAc(
    BuildContext context,
    UlasimProvider provider, {
    Durak? duzenlenecek,
  }) async {
    final kodCtrl = TextEditingController(
      text: duzenlenecek?.kod ??
          'Durak ${(provider.duraklar.length + 1).toString().padLeft(3, '0')}',
    );
    final adCtrl = TextEditingController(text: duzenlenecek?.ad ?? '');
    final latCtrl = TextEditingController(
      text: (duzenlenecek?.konum.latitude ?? 40.4601).toStringAsFixed(4),
    );
    final lngCtrl = TextEditingController(
      text: (duzenlenecek?.konum.longitude ?? 39.4808).toStringAsFixed(4),
    );

    await yoneticiSheetAc<void>(
      context,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              YoneticiSheetBaslik(
                baslik: duzenlenecek == null ? 'Yeni Durak Ekle' : 'Durağı Düzenle',
                altBaslik: 'Koordinatlar canlı harita ve en yakın durak hesabında kullanılır',
              ),
              TextField(
                controller: kodCtrl,
                decoration: InputDecoration(
                  labelText: 'Durak Kodu',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: adCtrl,
                decoration: InputDecoration(
                  labelText: 'Durak Adı',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: latCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Enlem (Lat)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: lngCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Boylam (Lng)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                    final lat = double.tryParse(
                      latCtrl.text.trim().replaceAll(',', '.'),
                    );
                    final lng = double.tryParse(
                      lngCtrl.text.trim().replaceAll(',', '.'),
                    );
                    if (adCtrl.text.trim().isEmpty || lat == null || lng == null) {
                      _mesaj('Geçerli durak adı ve koordinat girin.');
                      return;
                    }
                    if (duzenlenecek == null) {
                      provider.durakEkle(
                        kod: kodCtrl.text,
                        ad: adCtrl.text,
                        lat: lat,
                        lng: lng,
                      );
                      _mesaj('Yeni durak eklendi.');
                    } else {
                      provider.durakGuncelle(
                        id: duzenlenecek.id,
                        kod: kodCtrl.text,
                        ad: adCtrl.text,
                        lat: lat,
                        lng: lng,
                      );
                      _mesaj('Durak güncellendi.');
                    }
                    Navigator.pop(ctx);
                  },
                  child: Text(
                    duzenlenecek == null ? 'Durağı Ekle' : 'Güncelle',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    kodCtrl.dispose();
    adCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
  }

  // ---------------------------------------------------------------------------
  // 2: ŞEHİRLER ARASI SEFER YÖNETİMİ
  // ---------------------------------------------------------------------------

  Widget _sehirlerArasiBolumu(BuildContext context, UlasimProvider provider) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Bölgesel Hatlar (${provider.sehirlerArasiHatlar.length})',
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
              onPressed: () => _sehirlerArasiFormSheetAc(context, provider),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Yeni Hat'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...provider.sehirlerArasiHatlar.map(
          (hat) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.directions_bus_filled_rounded,
                        color: Color(0xFF0284C7),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${hat.nereden} → ${hat.nereye}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          Text(
                            '${hat.guzergahBaslik} · ${hat.peron}',
                            style: TextStyle(
                              fontSize: 12,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ],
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
                      metin: 'Tam ${tlFormatla(hat.tamUcret)}',
                      renk: GumusTema.turuncu,
                    ),
                    YoneticiDurumRozeti(
                      metin: 'Öğr. ${tlFormatla(hat.ogrenciUcret)}',
                      renk: const Color(0xFF0284C7),
                    ),
                    YoneticiDurumRozeti(
                      metin: '${hat.sureDakika} dk · ${hat.koltukSayisi} koltuk',
                      renk: GumusTema.basari,
                    ),
                    YoneticiDurumRozeti(
                      metin: '${hat.seferSaatleri.length} kalkış',
                      renk: const Color(0xFF7C3AED),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => _sehirlerArasiFormSheetAc(
                          context,
                          provider,
                          duzenlenecek: hat,
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Düzenle'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: GumusTema.seftaliRengi(context),
                          foregroundColor: GumusTema.turuncu,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () =>
                            _sehirlerArasiSaatSheetAc(context, hat.id),
                        icon: const Icon(Icons.schedule_rounded, size: 16),
                        label: const Text('Saatler'),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Hattı sil',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                      onPressed: () {
                        final hata = provider.sehirlerArasiHatSil(hat.id);
                        _mesaj(
                          hata ?? '${hat.nereden} → ${hat.nereye} hattı silindi.',
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _sehirlerArasiFormSheetAc(
    BuildContext context,
    UlasimProvider provider, {
    SehirlerArasiHat? duzenlenecek,
  }) async {
    final neredenCtrl =
        TextEditingController(text: duzenlenecek?.nereden ?? 'Gümüşhane');
    final nereyeCtrl = TextEditingController(text: duzenlenecek?.nereye ?? '');
    final guzergahCtrl =
        TextEditingController(text: duzenlenecek?.guzergahBaslik ?? '');
    final kalkisCtrl = TextEditingController(
      text: duzenlenecek?.kalkisNoktasi ?? 'Gümüşhane Otogar',
    );
    final peronCtrl =
        TextEditingController(text: duzenlenecek?.peron ?? 'Peron 3');
    final isletmeciCtrl =
        TextEditingController(text: duzenlenecek?.isletmeci ?? '');
    final araCtrl = TextEditingController(
      text: duzenlenecek?.araDuraklar.join(', ') ?? '',
    );
    final sureCtrl =
        TextEditingController(text: '${duzenlenecek?.sureDakika ?? 70}');
    final tamCtrl = TextEditingController(
      text: (duzenlenecek?.tamUcret ?? 200.0).toStringAsFixed(2),
    );
    final ogrCtrl = TextEditingController(
      text: (duzenlenecek?.ogrenciUcret ?? 170.0).toStringAsFixed(2),
    );
    final koltukCtrl =
        TextEditingController(text: '${duzenlenecek?.koltukSayisi ?? 16}');

    await yoneticiSheetAc<void>(
      context,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              YoneticiSheetBaslik(
                baslik: duzenlenecek == null
                    ? 'Yeni Şehirler Arası Hat'
                    : '${duzenlenecek.nereden} → ${duzenlenecek.nereye} Düzenle',
                altBaslik: 'Ücret, süre, peron ve ara durak bilgileri',
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: neredenCtrl,
                      decoration: InputDecoration(
                        labelText: 'Nereden',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: nereyeCtrl,
                      decoration: InputDecoration(
                        labelText: 'Nereye',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: guzergahCtrl,
                decoration: InputDecoration(
                  labelText: 'Güzergah Başlığı',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: kalkisCtrl,
                      decoration: InputDecoration(
                        labelText: 'Kalkış Noktası',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: peronCtrl,
                      decoration: InputDecoration(
                        labelText: 'Peron',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: isletmeciCtrl,
                decoration: InputDecoration(
                  labelText: 'İşletmeci Kooperatif / Firma',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: araCtrl,
                decoration: InputDecoration(
                  labelText: 'Ara Duraklar (virgülle ayırın)',
                  hintText: 'Torul, Zigana Tüneli, Maçka',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: tamCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Tam (₺)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: ogrCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Öğrenci (₺)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: sureCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Süre (dk)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: koltukCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Koltuk Sayısı',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
                    final sure = int.tryParse(sureCtrl.text.trim()) ?? 0;
                    final koltuk = int.tryParse(koltukCtrl.text.trim()) ?? 0;
                    final tam = double.tryParse(
                          tamCtrl.text.trim().replaceAll(',', '.'),
                        ) ??
                        0;
                    final ogr = double.tryParse(
                          ogrCtrl.text.trim().replaceAll(',', '.'),
                        ) ??
                        0;
                    final araListe = araCtrl.text
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                    if (neredenCtrl.text.trim().isEmpty ||
                        nereyeCtrl.text.trim().isEmpty ||
                        sure <= 0 ||
                        tam <= 0 ||
                        koltuk < 4) {
                      _mesaj('Lütfen geçerli kalkış/varış, ücret ve süre girin.');
                      return;
                    }
                    if (duzenlenecek == null) {
                      provider.sehirlerArasiHatEkle(
                        nereden: neredenCtrl.text,
                        nereye: nereyeCtrl.text,
                        guzergahBaslik: guzergahCtrl.text,
                        kalkisNoktasi: kalkisCtrl.text,
                        peron: peronCtrl.text,
                        isletmeci: isletmeciCtrl.text,
                        araDuraklar: araListe,
                        sureDakika: sure,
                        tamUcret: tam,
                        ogrenciUcret: ogr,
                        koltukSayisi: koltuk,
                        seferSaatleri: const ['08:00', '12:00', '16:00', '19:00'],
                      );
                      _mesaj('Yeni şehirler arası hat eklendi.');
                    } else {
                      provider.sehirlerArasiHatGuncelle(
                        id: duzenlenecek.id,
                        nereden: neredenCtrl.text,
                        nereye: nereyeCtrl.text,
                        guzergahBaslik: guzergahCtrl.text,
                        kalkisNoktasi: kalkisCtrl.text,
                        peron: peronCtrl.text,
                        isletmeci: isletmeciCtrl.text,
                        araDuraklar: araListe,
                        sureDakika: sure,
                        tamUcret: tam,
                        ogrenciUcret: ogr,
                        koltukSayisi: koltuk,
                      );
                      _mesaj('Şehirler arası hat güncellendi.');
                    }
                    Navigator.pop(ctx);
                  },
                  child: Text(
                    duzenlenecek == null ? 'Hattı Ekle' : 'Güncelle',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    neredenCtrl.dispose();
    nereyeCtrl.dispose();
    guzergahCtrl.dispose();
    kalkisCtrl.dispose();
    peronCtrl.dispose();
    isletmeciCtrl.dispose();
    araCtrl.dispose();
    sureCtrl.dispose();
    tamCtrl.dispose();
    ogrCtrl.dispose();
    koltukCtrl.dispose();
  }

  Future<void> _sehirlerArasiSaatSheetAc(
    BuildContext context,
    String hatId,
  ) async {
    final saatCtrl = TextEditingController();
    await yoneticiSheetAc<void>(
      context,
      builder: (ctx) {
        final p = ctx.watch<UlasimProvider>();
        final hat = p.sehirlerArasiHatBul(hatId);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                YoneticiSheetBaslik(
                  baslik: '${hat.nereden} → ${hat.nereye} Saatleri',
                  altBaslik: '${hat.seferSaatleri.length} aktif kalkış saati',
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: saatCtrl,
                        keyboardType: TextInputType.datetime,
                        decoration: InputDecoration(
                          labelText: 'Yeni Kalkış Saati (SS:DD)',
                          hintText: '14:30',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: GumusTema.turuncu,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        final ok = p.sehirlerArasiSeferSaatiEkle(
                          hatId,
                          saatCtrl.text,
                        );
                        if (ok) {
                          saatCtrl.clear();
                          _mesaj('Kalkış saati eklendi.');
                        } else {
                          _mesaj('Geçerli ve benzersiz bir SS:DD saati girin.');
                        }
                      },
                      child: const Text('Ekle'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: hat.seferSaatleri
                      .map(
                        (s) => InputChip(
                          label: Text(
                            s,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                          onDeleted: () {
                            final hata = p.sehirlerArasiSeferSaatiSil(hatId, s);
                            if (hata != null) _mesaj(hata);
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
    saatCtrl.dispose();
  }
}
