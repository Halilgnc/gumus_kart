import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/ulasim_provider.dart';
import '../../theme/gumus_tema.dart';
import '../../widgets/ortak.dart';
import 'yonetici_ortak.dart';

/// Yönetici Paneli — Kart & Üye Sekmesi:
/// 0: Kullanıcı & Kartlar · 1: Bloke & Kayıp
class KullaniciKartSekmesi extends StatefulWidget {
  final int altSekme;
  final ValueChanged<int> onAltSekmeDegisti;

  const KullaniciKartSekmesi({
    super.key,
    required this.altSekme,
    required this.onAltSekmeDegisti,
  });

  @override
  State<KullaniciKartSekmesi> createState() => _KullaniciKartSekmesiState();
}

class _KullaniciKartSekmesiState extends State<KullaniciKartSekmesi> {
  final _aramaCtrl = TextEditingController();
  String _arama = '';
  String _filtre = 'tumu'; // tumu | ogrenci | tam | 65 | askida

  @override
  void dispose() {
    _aramaCtrl.dispose();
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
          basliklar: const ['Kullanıcı & Kartlar', 'Bloke & Kayıp'],
          seciliIndex: widget.altSekme,
          onDegisti: widget.onAltSekmeDegisti,
          rozetler: {1: provider.bekleyenKayipKartSayisi},
        ),
        Expanded(
          child: widget.altSekme == 0
              ? _kullanicilarBolumu(context, provider)
              : _blokeKayipBolumu(context, provider),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 0: KULLANICI & KART YÖNETİMİ
  // ---------------------------------------------------------------------------

  Widget _kullanicilarBolumu(BuildContext context, UlasimProvider provider) {
    final q = _arama.toLowerCase().trim();
    final liste = provider.hesaplar.where((h) {
      if (_filtre == 'ogrenci' && h.yolcuTipi != YolcuTipi.ogrenci) return false;
      if (_filtre == 'tam' && h.yolcuTipi != YolcuTipi.tam) return false;
      if (_filtre == '65' && h.yolcuTipi != YolcuTipi.altmisBesUstu) return false;
      if (_filtre == 'askida' && !h.askidaMi) return false;
      if (q.isEmpty) return true;
      final kartEslesme = provider
          .hesapKartlari(h.uid)
          .any((k) => k.kartNo.toLowerCase().contains(q));
      return h.ad.toLowerCase().contains(q) ||
          h.eposta.toLowerCase().contains(q) ||
          h.telefon.toLowerCase().contains(q) ||
          kartEslesme;
    }).toList();

    final filtreler = const [
      ('tumu', 'Tümü'),
      ('ogrenci', 'Öğrenci'),
      ('tam', 'Tam'),
      ('65', '65 Yaş+'),
      ('askida', 'Askıda'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        TextField(
          controller: _aramaCtrl,
          onChanged: (v) => setState(() => _arama = v),
          decoration: InputDecoration(
            hintText: 'Ad, e-posta, telefon veya kart son 4 hane...',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filtreler
                .map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _filtre == f.$1,
                      selectedColor: GumusTema.seftaliRengi(context),
                      onSelected: (_) => setState(() => _filtre = f.$1),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (liste.isEmpty)
          Container(
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
            padding: const EdgeInsets.all(18),
            child: Text(
              'Filtreye uygun kullanıcı bulunamadı.',
              style: TextStyle(color: GumusTema.metinIkincilRengi(context)),
            ),
          )
        else
          ...liste.map((hesap) {
            final kartlar = provider.hesapKartlari(hesap.uid);
            final blokeSayisi = kartlar.where((k) => k.blokeMi).length;
            final tipRenk = switch (hesap.yolcuTipi) {
              YolcuTipi.ogrenci => const Color(0xFF0284C7),
              YolcuTipi.tam => GumusTema.turuncu,
              YolcuTipi.altmisBesUstu => GumusTema.basari,
            };

            return GumusBasmaEfekti(
              basiliOlcek: 0.98,
              opaklikEfekti: false,
              onTap: () => _kullaniciDetaySheetAc(context, hesap.uid),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: tipRenk.withValues(alpha: 0.14),
                          child: Text(
                            hesap.ad.isEmpty
                                ? '?'
                                : hesap.ad.substring(0, 1).toUpperCase(),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: tipRenk,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hesap.ad,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: GumusTema.metinAnaRengi(context),
                                ),
                              ),
                              Text(
                                '${hesap.eposta} · ${hesap.telefon}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.8,
                                  color: GumusTema.metinIkincilRengi(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: GumusTema.metinSolukRengi(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        YoneticiDurumRozeti(
                          metin: hesap.yolcuTipi.ad,
                          renk: tipRenk,
                        ),
                        YoneticiDurumRozeti(
                          metin: '${kartlar.length} kart',
                          renk: const Color(0xFF7C3AED),
                        ),
                        if (hesap.askidaMi)
                          const YoneticiDurumRozeti(
                            metin: 'Hesap Askıda',
                            renk: Color(0xFFDC2626),
                          ),
                        if (blokeSayisi > 0)
                          YoneticiDurumRozeti(
                            metin: '$blokeSayisi bloke kart',
                            renk: const Color(0xFFDC2626),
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

  Future<void> _kullaniciDetaySheetAc(BuildContext context, String uid) async {
    await yoneticiSheetAc<void>(
      context,
      builder: (ctx) {
        final p = ctx.watch<UlasimProvider>();
        final hesap = p.hesaplar.cast<YerelHesap?>().firstWhere(
              (h) => h?.uid == uid,
              orElse: () => null,
            );
        if (hesap == null) return const SizedBox.shrink();
        final kartlar = p.hesapKartlari(uid);

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                YoneticiSheetBaslik(
                  baslik: hesap.ad,
                  altBaslik: '${hesap.eposta} · ${hesap.telefon}',
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: const Color(0xFFDC2626),
                  value: hesap.askidaMi,
                  onChanged: (v) {
                    p.yoneticiKullaniciAskidaDegistir(uid, v);
                    _mesaj(
                      v
                          ? '${hesap.ad} hesabı askıya alındı.'
                          : '${hesap.ad} hesabı yeniden aktifleştirildi.',
                    );
                  },
                  title: Text(
                    'Hesabı Askıya Al',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinAnaRengi(ctx),
                    ),
                  ),
                  subtitle: Text(
                    'Askıya alınan hesap uygulamaya giriş yapamaz.',
                    style: TextStyle(
                      fontSize: 12,
                      color: GumusTema.metinIkincilRengi(ctx),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Yolcu Tipi',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: YolcuTipi.values
                      .map(
                        (t) => ChoiceChip(
                          label: Text(t.ad),
                          selected: hesap.yolcuTipi == t,
                          selectedColor: GumusTema.seftaliRengi(ctx),
                          onSelected: (_) {
                            p.yoneticiKullaniciTipiDegistir(uid, t);
                            _mesaj('Yolcu tipi ${t.ad} olarak güncellendi.');
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Gümüş Kartları (${kartlar.length})',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(ctx),
                        ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: GumusTema.seftaliRengi(ctx),
                        foregroundColor: GumusTema.turuncu,
                      ),
                      onPressed: () =>
                          _yeniKartTanimlaDialog(ctx, p, hesap),
                      icon: const Icon(Icons.add_card_rounded, size: 17),
                      label: const Text('Kart Ekle'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (kartlar.isEmpty)
                  Text(
                    'Bu kullanıcıya tanımlı Gümüş Kart bulunmuyor.',
                    style: TextStyle(color: GumusTema.metinIkincilRengi(ctx)),
                  )
                else
                  ...kartlar.map(
                    (k) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: GumusTema.ayiriciRengi(ctx),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: k.blokeMi
                              ? const Color(0xFFDC2626)
                              : GumusTema.kenarlikRengi(ctx),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${k.etiket} · ${k.kartNo}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: GumusTema.metinAnaRengi(ctx),
                                  ),
                                ),
                              ),
                              Text(
                                tlFormatla(k.bakiye),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: GumusTema.turuncu,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              YoneticiDurumRozeti(
                                metin: k.tarifeEtiketi,
                                renk: const Color(0xFF0284C7),
                              ),
                              YoneticiDurumRozeti(
                                metin: k.blokeMi ? 'BLOKE' : 'Aktif',
                                renk: k.blokeMi
                                    ? const Color(0xFFDC2626)
                                    : GumusTema.basari,
                              ),
                            ],
                          ),
                          if (k.blokeMi && k.blokeNedeni != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Neden: ${k.blokeNedeni}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _bakiyeDuzeltDialog(ctx, p, uid, k),
                                icon: const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  size: 15,
                                ),
                                label: const Text('Bakiye +/-'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _kartTarifeDialog(ctx, p, uid, k),
                                icon: const Icon(Icons.badge_outlined, size: 15),
                                label: const Text('Tarife'),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: k.blokeMi
                                      ? GumusTema.basari
                                      : const Color(0xFFDC2626),
                                ),
                                onPressed: () async {
                                  await p.yoneticiKartBlokeDegistir(
                                    uid: uid,
                                    kartId: k.id,
                                    blokeMi: !k.blokeMi,
                                    neden: k.blokeMi
                                        ? null
                                        : 'Yönetici tarafından bloke edildi',
                                  );
                                  _mesaj(
                                    k.blokeMi
                                        ? 'Kart blokesi kaldırıldı.'
                                        : 'Kart bloke edildi.',
                                  );
                                },
                                icon: Icon(
                                  k.blokeMi
                                      ? Icons.lock_open_rounded
                                      : Icons.block_rounded,
                                  size: 15,
                                ),
                                label: Text(k.blokeMi ? 'Bloke Kaldır' : 'Bloke Et'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _yeniKartTanimlaDialog(
    BuildContext context,
    UlasimProvider provider,
    YerelHesap hesap,
  ) async {
    final etiketCtrl = TextEditingController(text: 'Belediye Kartı');
    final son4Ctrl = TextEditingController(text: '2929');
    final bakiyeCtrl = TextEditingController(text: '0');
    var tarife = hesap.yolcuTipi;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('${hesap.ad} — Kart Tanımla'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: etiketCtrl,
                  decoration: const InputDecoration(labelText: 'Kart Adı'),
                ),
                TextField(
                  controller: son4Ctrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(labelText: 'Son 4 Hane'),
                ),
                TextField(
                  controller: bakiyeCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Başlangıç Bakiyesi (₺)',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: YolcuTipi.values
                      .map(
                        (t) => ChoiceChip(
                          label: Text(t.ad),
                          selected: tarife == t,
                          onSelected: (_) => setDlg(() => tarife = t),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: GumusTema.turuncu),
              onPressed: () async {
                final bakiye = double.tryParse(
                      bakiyeCtrl.text.trim().replaceAll(',', '.'),
                    ) ??
                    0.0;
                await provider.yoneticiKullaniciyaKartEkle(
                  uid: hesap.uid,
                  etiket: etiketCtrl.text,
                  sonDortHane: son4Ctrl.text,
                  ogrenciMi: tarife == YolcuTipi.ogrenci,
                  ucretsizMi: tarife == YolcuTipi.altmisBesUstu,
                  baslangicBakiye: bakiye,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _mesaj('Yeni kart tanımlandı.');
              },
              child: const Text('Tanımla'),
            ),
          ],
        ),
      ),
    );
    etiketCtrl.dispose();
    son4Ctrl.dispose();
    bakiyeCtrl.dispose();
  }

  Future<void> _bakiyeDuzeltDialog(
    BuildContext context,
    UlasimProvider provider,
    String uid,
    GumusKartModel kart,
  ) async {
    final tutarCtrl = TextEditingController(text: '50');
    final notCtrl = TextEditingController();
    var ekle = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Bakiye Düzeltme'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${kart.etiket} (${tlFormatla(kart.bakiye)})'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('+ Bakiye Ekle'),
                    selected: ekle,
                    onSelected: (_) => setDlg(() => ekle = true),
                  ),
                  ChoiceChip(
                    label: const Text('- Bakiye Düş'),
                    selected: !ekle,
                    onSelected: (_) => setDlg(() => ekle = false),
                  ),
                ],
              ),
              TextField(
                controller: tutarCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Tutar (₺)'),
              ),
              TextField(
                controller: notCtrl,
                decoration: const InputDecoration(labelText: 'Açıklama (opsiyonel)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: GumusTema.turuncu),
              onPressed: () async {
                final val = double.tryParse(
                  tutarCtrl.text.trim().replaceAll(',', '.'),
                );
                if (val == null || val <= 0) {
                  _mesaj('Geçerli bir tutar girin.');
                  return;
                }
                await provider.yoneticiKartBakiyeDuzelt(
                  uid: uid,
                  kartId: kart.id,
                  fark: ekle ? val : -val,
                  aciklama: notCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _mesaj('Kart bakiyesi güncellendi.');
              },
              child: const Text('Uygula'),
            ),
          ],
        ),
      ),
    );
    tutarCtrl.dispose();
    notCtrl.dispose();
  }

  Future<void> _kartTarifeDialog(
    BuildContext context,
    UlasimProvider provider,
    String uid,
    GumusKartModel kart,
  ) async {
    var secili = kart.ucretsizMi
        ? YolcuTipi.altmisBesUstu
        : (kart.ogrenciMi ? YolcuTipi.ogrenci : YolcuTipi.tam);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Kart Tarifesi Değiştir'),
          content: Wrap(
            spacing: 8,
            children: YolcuTipi.values
                .map(
                  (t) => ChoiceChip(
                    label: Text(t.ad),
                    selected: secili == t,
                    onSelected: (_) => setDlg(() => secili = t),
                  ),
                )
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: GumusTema.turuncu),
              onPressed: () async {
                await provider.yoneticiKartTarifeDegistir(
                  uid: uid,
                  kartId: kart.id,
                  ogrenciMi: secili == YolcuTipi.ogrenci,
                  ucretsizMi: secili == YolcuTipi.altmisBesUstu,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _mesaj('Kart tarifesi güncellendi.');
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1: BLOKE & KAYIP KART İŞLEMLERİ
  // ---------------------------------------------------------------------------

  Widget _blokeKayipBolumu(BuildContext context, UlasimProvider provider) {
    final blokeKartlar =
        provider.tumKartKayitlari.where((e) => e.kart.blokeMi).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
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
            onPressed: () => _yeniKayipBildirimSheetAc(context, provider),
            icon: const Icon(Icons.add_alert_outlined, size: 18),
            label: const Text(
              'Yeni Kayıp / Bloke Bildirimi',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Kayıp & Çalıntı Talepleri (${provider.kayipKartTalepleri.length})',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(context),
          ),
        ),
        const SizedBox(height: 10),
        if (provider.kayipKartTalepleri.isEmpty)
          Container(
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
            padding: const EdgeInsets.all(16),
            child: Text(
              'Aktif kayıp veya çalıntı kart talebi bulunmuyor.',
              style: TextStyle(color: GumusTema.metinIkincilRengi(context)),
            ),
          )
        else
          ...provider.kayipKartTalepleri.map((t) {
            final renk = switch (t.durum) {
              KayipKartDurumu.bekliyor => const Color(0xFFD97706),
              KayipKartDurumu.blokeEdildi => const Color(0xFFDC2626),
              KayipKartDurumu.bakiyeAktarildi => GumusTema.basari,
              KayipKartDurumu.reddedildi => GumusTema.metinIkincilRengi(context),
            };
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.kullaniciAdi,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: GumusTema.metinAnaRengi(context),
                          ),
                        ),
                      ),
                      YoneticiDurumRozeti(metin: t.durum.etiket, renk: renk),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${t.kartEtiket} · ${t.kartNo} · ${tlFormatla(t.talepAnindakiBakiye)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: GumusTema.metinIkincilRengi(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t.neden,
                    style: TextStyle(
                      fontSize: 12.8,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  if (t.yeniKartNo != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Yeni Kart: ${t.yeniKartNo}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.basari,
                      ),
                    ),
                  ],
                  if (t.durum == KayipKartDurumu.bekliyor) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            final ok = await provider.kayipKartBlokeEt(t.id);
                            _mesaj(
                              ok
                                  ? '${t.kartNo} bloke edildi.'
                                  : 'Kart bloke edilemedi.',
                            );
                          },
                          icon: const Icon(Icons.block_rounded, size: 16),
                          label: const Text('Kartı Bloke Et'),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: GumusTema.basari,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () =>
                              _bakiyeAktarDialog(context, provider, t),
                          icon: const Icon(Icons.sync_alt_rounded, size: 16),
                          label: const Text('Bloke Et & Yeni Karta Aktar'),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            provider.kayipKartTalebiReddet(t.id);
                            _mesaj('Talep reddedildi.');
                          },
                          child: const Text('Reddet'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
        const SizedBox(height: 12),
        Text(
          'Bloke Kartlar (${blokeKartlar.length})',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(context),
          ),
        ),
        const SizedBox(height: 10),
        if (blokeKartlar.isEmpty)
          Container(
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
            padding: const EdgeInsets.all(16),
            child: Text(
              'Şu anda bloke edilmiş kart bulunmuyor.',
              style: TextStyle(color: GumusTema.metinIkincilRengi(context)),
            ),
          )
        else
          ...blokeKartlar.map(
            (kayit) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${kayit.hesap.ad} · ${kayit.kart.kartNo}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: GumusTema.metinAnaRengi(context),
                          ),
                        ),
                        Text(
                          kayit.kart.blokeNedeni ?? 'Bloke edildi',
                          style: TextStyle(
                            fontSize: 12,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await provider.yoneticiKartBlokeDegistir(
                        uid: kayit.hesap.uid,
                        kartId: kayit.kart.id,
                        blokeMi: false,
                      );
                      _mesaj('${kayit.kart.kartNo} blokesi kaldırıldı.');
                    },
                    child: const Text('Blokeyi Kaldır'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _bakiyeAktarDialog(
    BuildContext context,
    UlasimProvider provider,
    KayipKartTalebi talep,
  ) async {
    final son4Ctrl = TextEditingController(text: '9929');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bloke Et & Yeni Karta Aktar'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Eski kart (${talep.kartNo}) bloke edilecek ve bakiyesi '
              '(${tlFormatla(talep.talepAnindakiBakiye)}) yeni karta aktarılacak.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: son4Ctrl,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Yeni Kart Son 4 Hane',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: GumusTema.basari),
            onPressed: () async {
              final yeniKart = await provider.kayipKartBakiyeAktarVeYeniKartCikar(
                talepId: talep.id,
                yeniSonDortHane: son4Ctrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _mesaj(
                yeniKart == null
                    ? 'Aktarım sırasında hata oluştu.'
                    : 'Bakiye ${yeniKart.kartNo} kartına aktarıldı.',
              );
            },
            child: const Text('Aktar'),
          ),
        ],
      ),
    );
    son4Ctrl.dispose();
  }

  Future<void> _yeniKayipBildirimSheetAc(
    BuildContext context,
    UlasimProvider provider,
  ) async {
    final kayitlar = provider.tumKartKayitlari
        .where((k) => !k.kart.blokeMi)
        .toList();
    if (kayitlar.isEmpty) {
      _mesaj('Bildirim açılabilecek aktif kart bulunamadı.');
      return;
    }
    var seciliKey = '${kayitlar.first.hesap.uid}|${kayitlar.first.kart.id}';
    final nedenCtrl = TextEditingController();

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
                const YoneticiSheetBaslik(
                  baslik: 'Yeni Kayıp / Bloke Bildirimi',
                  altBaslik: 'Aktif bir kart seçip kayıp/çalıntı talebi oluşturun',
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: seciliKey,
                  items: kayitlar
                      .map(
                        (e) => DropdownMenuItem(
                          value: '${e.hesap.uid}|${e.kart.id}',
                          child: Text(
                            '${e.hesap.ad} · ${e.kart.kartNo} (${tlFormatla(e.kart.bakiye)})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => seciliKey = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nedenCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Bildirim Nedeni',
                    hintText: 'Örn. Kayıp, çalıntı veya kart kırıldı',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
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
                      final parca = seciliKey.split('|');
                      provider.kayipKartTalebiOlustur(
                        uid: parca[0],
                        kartId: parca[1],
                        neden: nedenCtrl.text,
                      );
                      Navigator.pop(ctx);
                      _mesaj('Kayıp / bloke bildirimi oluşturuldu.');
                    },
                    child: const Text(
                      'Talep Oluştur',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nedenCtrl.dispose();
  }
}
