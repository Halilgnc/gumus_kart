import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';

/// Gerçekçi Banka / Kredi Kartı Ödeme ve 3D Secure Bakiye Yükleme / Bilet Ödeme Ekranı.
class OdemeEkrani extends StatefulWidget {
  final double? baslangicTutar;
  final bool sadeceKartKaydetModu;
  final bool biletOdemeModu;
  final String? odemeBaslik;
  final String? odemeAltBaslik;

  const OdemeEkrani({
    super.key,
    this.baslangicTutar,
    this.sadeceKartKaydetModu = false,
    this.biletOdemeModu = false,
    this.odemeBaslik,
    this.odemeAltBaslik,
  });

  @override
  State<OdemeEkrani> createState() => _OdemeEkraniState();
}

class _OdemeEkraniState extends State<OdemeEkrani> {
  static const List<double> _hazirTutarlar = [50, 100, 200, 500];

  late final TextEditingController _tutarCtrl;
  final TextEditingController _adCtrl = TextEditingController();
  final TextEditingController _kartNoCtrl = TextEditingController();
  final TextEditingController _sktCtrl = TextEditingController();
  final TextEditingController _cvvCtrl = TextEditingController();

  String? _seciliKayitliKartId;
  bool _yeniKartKullan = false;
  bool _kartiKaydet = true;
  String? _hataMesaji;

  @override
  void initState() {
    super.initState();
    final baslangic = widget.baslangicTutar ?? 100.0;
    _tutarCtrl = TextEditingController(
      text: baslangic == baslangic.roundToDouble()
          ? baslangic.toInt().toString()
          : baslangic.toStringAsFixed(2).replaceAll('.', ','),
    );
    final bankaKartlari = context.read<UlasimProvider>().bankaKartlari;
    if (widget.sadeceKartKaydetModu || bankaKartlari.isEmpty) {
      _yeniKartKullan = true;
    } else {
      _seciliKayitliKartId = bankaKartlari.first.id;
    }
    if (widget.sadeceKartKaydetModu) {
      _kartiKaydet = true;
    } else if (widget.biletOdemeModu) {
      _kartiKaydet = false;
    }
  }

  @override
  void dispose() {
    _tutarCtrl.dispose();
    _adCtrl.dispose();
    _kartNoCtrl.dispose();
    _sktCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  double? get _girilenTutar {
    final temiz = _tutarCtrl.text.trim().replaceAll(',', '.');
    return double.tryParse(temiz);
  }

  String _kartRakamlar() => _kartNoCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');

  bool _sktGecerliMi(String skt) {
    final eslesme = RegExp(r'^(0[1-9]|1[0-2])\/(\d{2})$').firstMatch(skt.trim());
    if (eslesme == null) return false;
    final ay = int.parse(eslesme.group(1)!);
    final yil = 2000 + int.parse(eslesme.group(2)!);
    final simdi = DateTime.now();
    return yil > simdi.year || (yil == simdi.year && ay >= simdi.month);
  }

  void _odemeBaslat(UlasimProvider provider) {
    setState(() => _hataMesaji = null);
    if (provider.cevrimdisiMi) {
      setState(
        () => _hataMesaji =
            'Banka / kredi kartı ödemesi için internet bağlantısı gereklidir.',
      );
      return;
    }

    if (!widget.sadeceKartKaydetModu && !widget.biletOdemeModu) {
      final tutar = _girilenTutar;
      if (tutar == null || tutar < 10 || tutar > 2000) {
        setState(
          () => _hataMesaji = 'Yüklenecek tutar ₺10 ile ₺2.000 arasında olmalıdır.',
        );
        return;
      }
      if (!provider.kartVarMi) {
        setState(
          () => _hataMesaji = 'Önce cüzdanınıza bir Gümüş Kart eklemelisiniz.',
        );
        return;
      }
    }

    final yeniFormGerekli = widget.sadeceKartKaydetModu ||
        _yeniKartKullan ||
        provider.bankaKartlari.isEmpty;

    if (yeniFormGerekli) {
      final ad = _adCtrl.text.trim();
      final rakamlar = _kartRakamlar();
      final skt = _sktCtrl.text.trim();
      final cvv = _cvvCtrl.text.trim();

      if (ad.length < 3) {
        setState(() => _hataMesaji = 'Kart üzerindeki ad soyadı eksiksiz girin.');
        return;
      }
      if (rakamlar.length != 16) {
        setState(() => _hataMesaji = '16 haneli banka/kredi kartı numarasını girin.');
        return;
      }
      if (!_sktGecerliMi(skt)) {
        setState(
          () => _hataMesaji = 'Geçerli bir son kullanma tarihi (AA/YY) girin.',
        );
        return;
      }
      if (cvv.length != 3) {
        setState(() => _hataMesaji = '3 haneli CVV güvenlik kodunu girin.');
        return;
      }
    } else if (_seciliKayitliKartId == null ||
        !provider.bankaKartlari.any((b) => b.id == _seciliKayitliKartId)) {
      setState(() => _hataMesaji = 'Lütfen bir ödeme kartı seçin.');
      return;
    }

    if (widget.sadeceKartKaydetModu) {
      final eklenen = provider.bankaKartiEkle(
        kartSahibi: _adCtrl.text,
        kartNo: _kartNoCtrl.text,
        sonKullanma: _sktCtrl.text,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${eklenen.takmaAd} kartınız otomatik dolum için kaydedildi.'),
        ),
      );
      Navigator.pop(context, eklenen);
      return;
    }

    final tutar = widget.biletOdemeModu
        ? (widget.baslangicTutar ?? 0)
        : _girilenTutar!;
    String kartAciklama;
    if (yeniFormGerekli) {
      final rakamlar = _kartRakamlar();
      final sema = kartSemasiAlgila(rakamlar);
      kartAciklama = '${sema.ad} •••• ${rakamlar.substring(12)}';
    } else {
      final bk = provider.bankaKartlari.firstWhere(
        (b) => b.id == _seciliKayitliKartId,
      );
      kartAciklama = '${bk.sema.ad} •••• ${bk.sonDortHane}';
    }

    _ucDSecureSheetGoster(
      tutar: tutar,
      kartAciklama: kartAciklama,
      yeniKartKaydet: yeniFormGerekli && _kartiKaydet,
    );
  }

  void _ucDSecureSheetGoster({
    required double tutar,
    required String kartAciklama,
    required bool yeniKartKaydet,
  }) {
    final demoKod = (100000 + Random().nextInt(900000)).toString();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => _UcDSecureSheet(
        tutar: tutar,
        kartAciklama: kartAciklama,
        demoKod: demoKod,
        onOnaylandi: () {
          final provider = context.read<UlasimProvider>();
          if (yeniKartKaydet) {
            provider.bankaKartiEkle(
              kartSahibi: _adCtrl.text,
              kartNo: _kartNoCtrl.text,
              sonKullanma: _sktCtrl.text,
            );
          }
          if (widget.biletOdemeModu) {
            Navigator.pop(ctx);
            Navigator.pop(context, kartAciklama);
            return;
          }
          provider.bakiyeYukle(
            tutar,
            odemeYontemiAciklama: kartAciklama,
          );
          Navigator.pop(ctx);
          _makbuzDialogGoster(
            tutar: tutar,
            kartAciklama: kartAciklama,
            yeniBakiye: provider.bakiye,
            hedefKart: provider.aktifKartOrNull,
          );
        },
      ),
    );
  }

  void _makbuzDialogGoster({
    required double tutar,
    required String kartAciklama,
    required double yeniBakiye,
    required GumusKartModel? hedefKart,
  }) {
    final referans = 'GK-${DateTime.now().millisecondsSinceEpoch % 1000000}';
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: GumusTema.basari.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: GumusTema.basari,
                size: 34,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Yükleme Başarılı',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: GumusTema.metinAnaRengi(ctx),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '3D Secure ödemeniz onaylandı',
              style: TextStyle(
                fontSize: 13,
                color: GumusTema.metinIkincilRengi(ctx),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: GumusTema.arkaPlanRengi(ctx),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: GumusTema.kenarlikRengi(ctx)),
              ),
              child: Column(
                children: [
                  _MakbuzSatir(etiket: 'Referans No', deger: referans),
                  const SizedBox(height: 8),
                  _MakbuzSatir(
                    etiket: 'Gümüş Kart',
                    deger: hedefKart?.etiket ?? 'Kartım',
                  ),
                  const SizedBox(height: 8),
                  _MakbuzSatir(etiket: 'Ödeme Kartı', deger: kartAciklama),
                  const SizedBox(height: 8),
                  _MakbuzSatir(
                    etiket: 'Yüklenen Tutar',
                    deger: '+${tlFormatla(tutar)}',
                    vurgulu: true,
                  ),
                  Divider(height: 18, color: GumusTema.ayiriciRengi(ctx)),
                  _MakbuzSatir(
                    etiket: 'Güncel Bakiye',
                    deger: tlFormatla(yeniBakiye),
                    kalin: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: GumusTema.turuncu,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context, true);
                },
                child: const Text(
                  'Cüzdana Dön',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _kayitliBankaKartiSilOnay(
    BuildContext context,
    UlasimProvider provider,
    KayitliBankaKarti kart,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Kayıtlı Banka Kartını Sil',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(ctx),
          ),
        ),
        content: Text(
          '${kart.takmaAd} kartını kayıtlı ödeme yöntemlerinden kaldırmak istiyor musunuz?',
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
              provider.bankaKartiSil(kart.id);
              setState(() {
                if (_seciliKayitliKartId == kart.id) {
                  _seciliKayitliKartId = provider.bankaKartlari.isNotEmpty
                      ? provider.bankaKartlari.first.id
                      : null;
                }
                if (provider.bankaKartlari.isEmpty) {
                  _yeniKartKullan = true;
                }
              });
              Navigator.pop(ctx);
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final turuncuVurgu =
        karanlik ? GumusTema.turuncuAcik : GumusTema.turuncuKoyu;
    final aktifKart = provider.aktifKartOrNull;
    final yeniFormGoster = widget.sadeceKartKaydetModu ||
        _yeniKartKullan ||
        provider.bankaKartlari.isEmpty;
    final tutar = widget.biletOdemeModu
        ? (widget.baslangicTutar ?? 0)
        : (_girilenTutar ?? 0);

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      appBar: AppBar(
        backgroundColor: GumusTema.kartRengi(context),
        surfaceTintColor: Colors.transparent,
        foregroundColor: GumusTema.metinAnaRengi(context),
        title: Text(
          widget.biletOdemeModu
              ? 'Bilet Ödeme · Kart Bilgileri'
              : (widget.sadeceKartKaydetModu
                  ? 'Banka Kartı Kaydet'
                  : 'Banka / Kredi Kartı ile Yükle'),
          style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: GumusTema.kenarlikRengi(context),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          if (provider.cevrimdisiMi) ...[
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: GumusTema.turuncu.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: GumusTema.turuncu.withValues(alpha: 0.4),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    color: GumusTema.turuncu,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Çevrimdışı moddasınız. Banka/kredi kartı ödemesi için internet bağlantısı gereklidir.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.turuncu,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (widget.biletOdemeModu) ...[
            Container(
              decoration: BoxDecoration(
                color: GumusTema.seftaliKartRengi(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: GumusTema.seftaliKenarRengi(context)),
              ),
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: GumusTema.turuncu.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.confirmation_number_outlined,
                      color: GumusTema.turuncu,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.odemeBaslik ?? 'Şehirler Arası Minibüs Bileti',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: GumusTema.metinAnaRengi(context),
                          ),
                        ),
                        if (widget.odemeAltBaslik != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.odemeAltBaslik!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Text(
                    tlFormatla(tutar),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: turuncuVurgu,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ] else if (!widget.sadeceKartKaydetModu && aktifKart != null) ...[
            // Hedef Gümüş Kart & Bakiye Önizleme
            Container(
              decoration: BoxDecoration(
                color: GumusTema.seftaliKartRengi(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: GumusTema.seftaliKenarRengi(context)),
              ),
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: GumusTema.turuncu.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.confirmation_number_outlined,
                      color: GumusTema.turuncu,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${aktifKart.etiket} (${aktifKart.kartNo})',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: GumusTema.metinAnaRengi(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Mevcut: ${tlFormatla(aktifKart.bakiye)} → Sonrası: ${tlFormatla(aktifKart.bakiye + (tutar > 0 ? tutar : 0))}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Yükleme Tutarı (Hızlı butonlar + Serbest Tutar)
            Text(
              'Yüklenecek tutar',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: GumusTema.metinAnaRengi(context),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: _hazirTutarlar.map((h) {
                final secili = (_girilenTutar ?? -1) == h;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: h == _hazirTutarlar.last ? 0 : 8,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () {
                        setState(() {
                          _tutarCtrl.text = h.toInt().toString();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: secili
                              ? GumusTema.turuncu
                              : GumusTema.seftaliRengi(context),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: secili
                                ? GumusTema.turuncu
                                : GumusTema.seftaliKenarRengi(context),
                          ),
                        ),
                        child: Text(
                          '₺${h.toInt()}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: secili ? Colors.white : turuncuVurgu,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tutarCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: GumusTema.metinAnaRengi(context),
              ),
              decoration: _girisDekorasyonu(
                context,
                etiket: 'Serbest Tutar (₺10 – ₺2.000)',
                prefixText: '₺ ',
              ),
            ),
            const SizedBox(height: 22),
          ],

          // Kayıtlı Banka Kartları
          if (provider.bankaKartlari.isNotEmpty &&
              !widget.sadeceKartKaydetModu) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Kayıtlı Banka / Kredi Kartlarım',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _yeniKartKullan = !_yeniKartKullan;
                    });
                  },
                  icon: Icon(
                    _yeniKartKullan
                        ? Icons.credit_card_outlined
                        : Icons.add_card_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _yeniKartKullan ? 'Kayıtlıyı Seç' : 'Yeni Kart',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            if (!_yeniKartKullan) ...[
              const SizedBox(height: 6),
              ...provider.bankaKartlari.map((bk) {
                final secili = _seciliKayitliKartId == bk.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _seciliKayitliKartId = bk.id),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: GumusTema.kartRengi(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: secili
                              ? GumusTema.turuncu
                              : GumusTema.kenarlikRengi(context),
                          width: secili ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          _SemaRozeti(sema: bk.sema),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bk.kartSahibi,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: GumusTema.metinAnaRengi(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${bk.maskeliNo} · SKT ${bk.sonKullanma}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: GumusTema.metinIkincilRengi(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Kartı sil',
                            onPressed: () =>
                                _kayitliBankaKartiSilOnay(context, provider, bk),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],

          // Yeni Banka / Kredi Kartı Formu & Canlı Önizleme
          if (yeniFormGoster) ...[
            if (provider.bankaKartlari.isEmpty || widget.sadeceKartKaydetModu)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Banka / Kredi Kartı Bilgileri',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
              ),
            _CanliBankaKartOnizleme(
              kartNo: _kartNoCtrl.text,
              kartSahibi: _adCtrl.text,
              sonKullanma: _sktCtrl.text,
              sema: kartSemasiAlgila(_kartNoCtrl.text),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _adCtrl,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              style: TextStyle(color: GumusTema.metinAnaRengi(context)),
              decoration: _girisDekorasyonu(
                context,
                etiket: 'Kart Üzerindeki Ad Soyad',
                ipucu: 'Örn: Elif Yılmaz',
                prefixIcon: Icons.person_outline_rounded,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _kartNoCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
                _KartNumarasiFormatter(),
              ],
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                color: GumusTema.metinAnaRengi(context),
                letterSpacing: 0.8,
                fontWeight: FontWeight.w600,
              ),
              decoration: _girisDekorasyonu(
                context,
                etiket: '16 Haneli Kart Numarası',
                ipucu: '0000 0000 0000 0000',
                prefixIcon: Icons.credit_card_rounded,
                suffix: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _SemaRozeti(sema: kartSemasiAlgila(_kartNoCtrl.text)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sktCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                      _SktFormatter(),
                    ],
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(color: GumusTema.metinAnaRengi(context)),
                    decoration: _girisDekorasyonu(
                      context,
                      etiket: 'Son Kullanma',
                      ipucu: 'AA/YY',
                      prefixIcon: Icons.date_range_outlined,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _cvvCtrl,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    style: TextStyle(color: GumusTema.metinAnaRengi(context)),
                    decoration: _girisDekorasyonu(
                      context,
                      etiket: 'CVV',
                      ipucu: '•••',
                      prefixIcon: Icons.lock_outline_rounded,
                    ),
                  ),
                ),
              ],
            ),
            if (!widget.sadeceKartKaydetModu) ...[
              const SizedBox(height: 6),
              CheckboxListTile(
                value: _kartiKaydet,
                contentPadding: EdgeInsets.zero,
                activeColor: GumusTema.turuncu,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'Kartımı sonraki yüklemeler ve otomatik dolum için kaydet',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                onChanged: (v) => setState(() => _kartiKaydet = v ?? true),
              ),
            ],
          ],

          if (_hataMesaji != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFDC2626).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFDC2626),
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _hataMesaji!,
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: GumusTema.turuncu,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _odemeBaslat(provider),
              icon: Icon(
                widget.sadeceKartKaydetModu
                    ? Icons.save_outlined
                    : Icons.verified_user_outlined,
              ),
              label: Text(
                widget.sadeceKartKaydetModu
                    ? 'Banka Kartını Güvenle Kaydet'
                    : '${tlFormatla(tutar)} Güvenli Öde (3D Secure)',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: GumusTema.metinIkincilRengi(context),
              ),
              const SizedBox(width: 6),
              Text(
                '256-bit SSL & 3D Secure Korumalı Ödeme Altyapısı',
                style: TextStyle(
                  fontSize: 12,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _girisDekorasyonu(
    BuildContext context, {
    required String etiket,
    String? ipucu,
    IconData? prefixIcon,
    String? prefixText,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: etiket,
      hintText: ipucu,
      prefixText: prefixText,
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: GumusTema.metinIkincilRengi(context))
          : null,
      suffixIcon: suffix,
      suffixIconConstraints: const BoxConstraints(minHeight: 28),
      labelStyle: TextStyle(color: GumusTema.metinIkincilRengi(context)),
      hintStyle: TextStyle(color: GumusTema.metinSolukRengi(context)),
      filled: true,
      fillColor: GumusTema.kartRengi(context),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: GumusTema.kenarlikRengi(context)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: GumusTema.kenarlikRengi(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: GumusTema.turuncu, width: 1.5),
      ),
    );
  }
}

class _CanliBankaKartOnizleme extends StatelessWidget {
  final String kartNo;
  final String kartSahibi;
  final String sonKullanma;
  final KartSema sema;

  const _CanliBankaKartOnizleme({
    required this.kartNo,
    required this.kartSahibi,
    required this.sonKullanma,
    required this.sema,
  });

  List<Color> _renkler() => switch (sema) {
        KartSema.troy => [const Color(0xFF0F3D4C), const Color(0xFF0A2430)],
        KartSema.visa => [const Color(0xFF1D3557), const Color(0xFF0B132B)],
        KartSema.mastercard => [const Color(0xFF2B221E), const Color(0xFF14110F)],
        KartSema.diger => [const Color(0xFF27272A), const Color(0xFF18181B)],
      };

  @override
  Widget build(BuildContext context) {
    final gorunenNo = kartNo.trim().isEmpty ? '•••• •••• •••• ••••' : kartNo;
    final gorunenAd = kartSahibi.trim().isEmpty
        ? 'AD SOYAD'
        : kartSahibi.trim().toUpperCase();
    final gorunenSkt = sonKullanma.trim().isEmpty ? 'AA/YY' : sonKullanma;

    return Container(
      height: 176,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _renkler(),
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sim_card_outlined, color: Colors.amber, size: 28),
              const SizedBox(width: 8),
              Icon(
                Icons.contactless_outlined,
                color: Colors.white.withValues(alpha: 0.72),
                size: 20,
              ),
              const Spacer(),
              _SemaRozeti(sema: sema, koyuZeminUstu: true),
            ],
          ),
          const Spacer(),
          Text(
            gorunenNo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KART SAHİBİ',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      gorunenAd,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'SKT',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    gorunenSkt,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SemaRozeti extends StatelessWidget {
  final KartSema sema;
  final bool koyuZeminUstu;

  const _SemaRozeti({required this.sema, this.koyuZeminUstu = false});

  @override
  Widget build(BuildContext context) {
    final Color renk = switch (sema) {
      KartSema.troy => const Color(0xFF0EA5E9),
      KartSema.visa => const Color(0xFF2563EB),
      KartSema.mastercard => const Color(0xFFEA580C),
      KartSema.diger => GumusTema.metinIkincilRengi(context),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: koyuZeminUstu
            ? Colors.white.withValues(alpha: 0.16)
            : renk.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        sema.ad,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: koyuZeminUstu ? Colors.white : renk,
        ),
      ),
    );
  }
}

class _UcDSecureSheet extends StatefulWidget {
  final double tutar;
  final String kartAciklama;
  final String demoKod;
  final VoidCallback onOnaylandi;

  const _UcDSecureSheet({
    required this.tutar,
    required this.kartAciklama,
    required this.demoKod,
    required this.onOnaylandi,
  });

  @override
  State<_UcDSecureSheet> createState() => _UcDSecureSheetState();
}

class _UcDSecureSheetState extends State<_UcDSecureSheet> {
  final TextEditingController _smsCtrl = TextEditingController();
  late int _kalanSn;
  Timer? _sayac;
  String? _kodHatasi;

  @override
  void initState() {
    super.initState();
    _kalanSn = 120;
    _sayac = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_kalanSn <= 1) {
        _sayac?.cancel();
        setState(() => _kalanSn = 0);
      } else {
        setState(() => _kalanSn--);
      }
    });
  }

  @override
  void dispose() {
    _sayac?.cancel();
    _smsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          16,
          22,
          MediaQuery.of(context).viewInsets.bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: GumusTema.kenarlikRengi(context),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  color: GumusTema.turuncu,
                ),
                const SizedBox(width: 8),
                Text(
                  '3D Secure SMS Doğrulama',
                  style: TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                const Spacer(),
                Text(
                  '${_kalanSn}s',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: GumusTema.turuncu,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Gümüşhane Belediyesi · 29 Gümüş Kart için ${widget.kartAciklama} kartınızdan ${tlFormatla(widget.tutar)} tahsil edilecektir.',
              style: TextStyle(
                fontSize: 13,
                color: GumusTema.metinIkincilRengi(context),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() {
                  _smsCtrl.text = widget.demoKod;
                  _kodHatasi = null;
                });
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: GumusTema.seftaliRengi(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: GumusTema.seftaliKenarRengi(context),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sms_outlined, color: GumusTema.turuncu, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Demo Banka SMS Kodu: ${widget.demoKod}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                    ),
                    const Text(
                      'Doldur',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: GumusTema.turuncu,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _smsCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              style: TextStyle(
                fontSize: 20,
                letterSpacing: 6,
                fontWeight: FontWeight.w800,
                color: GumusTema.metinAnaRengi(context),
              ),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: '6 haneli kod',
                errorText: _kodHatasi,
                filled: true,
                fillColor: GumusTema.arkaPlanRengi(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('İptal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: GumusTema.turuncu,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _kalanSn == 0
                        ? null
                        : () {
                            if (_smsCtrl.text.trim() != widget.demoKod) {
                              setState(
                                () => _kodHatasi = 'SMS doğrulama kodu eşleşmedi.',
                              );
                              return;
                            }
                            widget.onOnaylandi();
                          },
                    child: const Text(
                      'Ödemeyi Onayla',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MakbuzSatir extends StatelessWidget {
  final String etiket;
  final String deger;
  final bool vurgulu;
  final bool kalin;

  const _MakbuzSatir({
    required this.etiket,
    required this.deger,
    this.vurgulu = false,
    this.kalin = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          etiket,
          style: TextStyle(
            fontSize: 13,
            color: GumusTema.metinIkincilRengi(context),
          ),
        ),
        Text(
          deger,
          style: TextStyle(
            fontSize: kalin ? 15 : 13.5,
            fontWeight: kalin || vurgulu ? FontWeight.w800 : FontWeight.w600,
            color: vurgulu
                ? GumusTema.basari
                : GumusTema.metinAnaRengi(context),
          ),
        ),
      ],
    );
  }
}

/// 16 haneli kart numarasını XXXX XXXX XXXX XXXX şeklinde biçimlendirir.
class _KartNumarasiFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rakamlar = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final kesilen =
        rakamlar.length > 16 ? rakamlar.substring(0, 16) : rakamlar;
    final buf = StringBuffer();
    for (var i = 0; i < kesilen.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(kesilen[i]);
    }
    final sonuc = buf.toString();
    return TextEditingValue(
      text: sonuc,
      selection: TextSelection.collapsed(offset: sonuc.length),
    );
  }
}

/// Son kullanma tarihini AA/YY şeklinde biçimlendirir.
class _SktFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rakamlar = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final kesilen = rakamlar.length > 4 ? rakamlar.substring(0, 4) : rakamlar;
    final sonuc = kesilen.length > 2
        ? '${kesilen.substring(0, 2)}/${kesilen.substring(2)}'
        : kesilen;
    return TextEditingValue(
      text: sonuc,
      selection: TextSelection.collapsed(offset: sonuc.length),
    );
  }
}
