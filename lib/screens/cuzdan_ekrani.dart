import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import '../widgets/qr_binis_sheet.dart';
import 'dolum_noktalari_ekrani.dart';
import 'giris_ekrani.dart';
import 'odeme_ekrani.dart';

/// 4. Sekme: Gelişmiş 29 Gümüş Kart Dijital Cüzdan
/// (Çoklu kart, bakiye yükleme, arkadaşa bakiye gönderme, dolum noktaları ve aylık özet).
class CuzdanEkrani extends StatefulWidget {
  final VoidCallback? onGeriAnaSayfa;

  const CuzdanEkrani({super.key, this.onGeriAnaSayfa});

  @override
  State<CuzdanEkrani> createState() => _CuzdanEkraniState();
}

class _CuzdanEkraniState extends State<CuzdanEkrani> {
  final PageController _sayfaKontrol = PageController();

  @override
  void dispose() {
    _sayfaKontrol.dispose();
    super.dispose();
  }

  void _odemeEkraniniAc(
    BuildContext context, {
    double? tutar,
    bool sadeceKartKaydet = false,
  }) {
    Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => OdemeEkrani(
          baslangicTutar: tutar,
          sadeceKartKaydetModu: sadeceKartKaydet,
        ),
      ),
    );
  }

  void _kartAyarlariSheet(BuildContext context, GumusKartModel kart) {
    final provider = context.read<UlasimProvider>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: GumusTema.kenarlikRengi(ctx),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${kart.etiket} · Kart Ayarları',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(ctx),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${kart.kartNo} · Mevcut Bakiye: ${tlFormatla(kart.bakiye)}',
                style: TextStyle(
                  fontSize: 13,
                  color: GumusTema.metinIkincilRengi(ctx),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.edit_outlined, color: GumusTema.turuncu),
                title: Text(
                  'Kart İsmini Düzenle',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                subtitle: Text(
                  'Takma adı değiştirin (örn. Kişisel Kartım)',
                  style: TextStyle(
                    fontSize: 12,
                    color: GumusTema.metinIkincilRengi(ctx),
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _kartIsmiDuzenleDialog(context, kart);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.swap_horiz_rounded,
                  color: GumusTema.turuncu,
                ),
                title: Text(
                  kart.ogrenciMi
                      ? 'Tam Kart Tarifesine Çevir'
                      : 'Öğrenci Kartı Tarifesine Çevir',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                onTap: () {
                  provider.kartTipiDegistir(!kart.ogrenciMi);
                  Navigator.pop(ctx);
                },
              ),
              Divider(color: GumusTema.ayiriciRengi(ctx)),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFDC2626),
                ),
                title: const Text(
                  'Kartı Cüzdandan Sil',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFDC2626),
                  ),
                ),
                subtitle: Text(
                  kart.bakiye > 0 && provider.kartlar.length > 1
                      ? 'Kalan bakiyeyi başka kartınıza aktarabilirsiniz'
                      : 'Bu Gümüş Kart cüzdanınızdan kaldırılır',
                  style: TextStyle(
                    fontSize: 12,
                    color: GumusTema.metinIkincilRengi(ctx),
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _kartSilOnaySheet(context, kart);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _kartIsmiDuzenleDialog(BuildContext context, GumusKartModel kart) {
    final ctrl = TextEditingController(text: kart.etiket);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'Kart İsmini Düzenle',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(ctx),
          ),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: TextStyle(color: GumusTema.metinAnaRengi(ctx)),
          decoration: InputDecoration(
            labelText: 'Yeni kart adı',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: GumusTema.turuncu,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              context
                  .read<UlasimProvider>()
                  .kartIsmiGuncelle(kart.id, ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _kartSilOnaySheet(BuildContext context, GumusKartModel kart) {
    final provider = context.read<UlasimProvider>();
    final digerKartlar =
        provider.kartlar.where((k) => k.id != kart.id).toList();
    bool bakiyeAktar = kart.bakiye > 0 && digerKartlar.isNotEmpty;
    String? hedefId = digerKartlar.isNotEmpty ? digerKartlar.first.id : null;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: GumusTema.kenarlikRengi(ctx),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${kart.etiket} silinsin mi?',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${kart.kartNo} kartında ${tlFormatla(kart.bakiye)} bakiye bulunuyor.',
                  style: TextStyle(color: GumusTema.metinIkincilRengi(ctx)),
                ),
                if (kart.bakiye > 0 && digerKartlar.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: GumusTema.seftaliRengi(ctx),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: GumusTema.turuncu,
                      value: bakiyeAktar,
                      onChanged: (v) => setModalState(() => bakiyeAktar = v),
                      title: Text(
                        'Kalan ${tlFormatla(kart.bakiye)} bakiyeyi diğer kartıma aktar',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(ctx),
                        ),
                      ),
                    ),
                  ),
                  if (bakiyeAktar && digerKartlar.length > 1) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: digerKartlar.map((d) {
                        final secili = hedefId == d.id;
                        return ChoiceChip(
                          label: Text(d.etiket),
                          selected: secili,
                          selectedColor: GumusTema.turuncu,
                          labelStyle: TextStyle(
                            color: secili
                                ? Colors.white
                                : GumusTema.metinAnaRengi(ctx),
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setModalState(() => hedefId = d.id),
                        );
                      }).toList(),
                    ),
                  ],
                ] else if (kart.bakiye > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFDC2626),
                          size: 19,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Başka kayıtlı Gümüş Kart olmadığı için bu kartı sildiğinizde kalan bakiye cüzdandan kaldırılır.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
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
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Vazgeç'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          final ok = await _pinDogrulaVeOnayla(
                            context,
                            baslik: 'Kart Silme Güvenlik Onayı',
                          );
                          if (!ok || !context.mounted) return;
                          final silindi = provider.kartSil(
                            kart.id,
                            bakiyeAktarilacakKartId:
                                bakiyeAktar ? hedefId : null,
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          if (silindi) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (_sayfaKontrol.hasClients &&
                                  provider.kartVarMi) {
                                _sayfaKontrol.jumpToPage(
                                  provider.aktifKartIndex,
                                );
                              }
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  bakiyeAktar
                                      ? '${kart.etiket} silindi ve ${tlFormatla(kart.bakiye)} diğer kartınıza aktarıldı.'
                                      : '${kart.etiket} cüzdanınızdan silindi.',
                                ),
                              ),
                            );
                          }
                        },
                        child: const Text(
                          'Kartı Sil',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _otomatikDolumSheet(BuildContext context) {
    final provider = context.read<UlasimProvider>();
    if (provider.bankaKartlari.isEmpty) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: GumusTema.kartRengi(ctx),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            'Önce Banka Kartı Kaydedin',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: GumusTema.metinAnaRengi(ctx),
            ),
          ),
          content: Text(
            'Otomatik dolum talimatı verebilmek için kayıtlı bir banka veya kredi kartınız olmalıdır.',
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
                _odemeEkraniniAc(context, sadeceKartKaydet: true);
              },
              child: const Text('Banka Kartı Kaydet'),
            ),
          ],
        ),
      );
      return;
    }

    double seciliEsik = provider.otomatikDolumEsik;
    double seciliTutar = provider.otomatikDolumTutar;
    String seciliKartId = provider.otomatikDolumBankaKartId != null &&
            provider.bankaKartlari
                .any((b) => b.id == provider.otomatikDolumBankaKartId)
        ? provider.otomatikDolumBankaKartId!
        : provider.bankaKartlari.first.id;
    bool aktif = provider.otomatikDolumAktif;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: GumusTema.kenarlikRengi(ctx),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Otomatik Dolum Talimatı',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: GumusTema.metinAnaRengi(ctx),
                        ),
                      ),
                    ),
                    Switch.adaptive(
                      value: aktif,
                      activeTrackColor: GumusTema.turuncu,
                      onChanged: (v) => setModalState(() => aktif = v),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Seçili eşik bakiyenin altına indiğinizde kartınıza otomatik dolum yapılır.',
                  style: TextStyle(
                    fontSize: 13,
                    color: GumusTema.metinIkincilRengi(ctx),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Bakiye hangi tutarın altına düşünce?',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [25.0, 30.0, 50.0].map((e) {
                    final secili = seciliEsik == e;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: e == 50.0 ? 0 : 8),
                        child: ChoiceChip(
                          label: Text('₺${e.toInt()} altı'),
                          selected: secili,
                          selectedColor: GumusTema.turuncu,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: secili
                                ? Colors.white
                                : GumusTema.metinAnaRengi(ctx),
                          ),
                          onSelected: (_) =>
                              setModalState(() => seciliEsik = e),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'Kaç ₺ otomatik yüklensin?',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [50.0, 100.0, 200.0].map((t) {
                    final secili = seciliTutar == t;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: t == 200.0 ? 0 : 8),
                        child: ChoiceChip(
                          label: Text('+₺${t.toInt()}'),
                          selected: secili,
                          selectedColor: GumusTema.turuncu,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: secili
                                ? Colors.white
                                : GumusTema.metinAnaRengi(ctx),
                          ),
                          onSelected: (_) =>
                              setModalState(() => seciliTutar = t),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'Kullanılacak banka / kredi kartı',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                const SizedBox(height: 8),
                RadioGroup<String>(
                  groupValue: seciliKartId,
                  onChanged: (v) {
                    if (v != null) setModalState(() => seciliKartId = v);
                  },
                  child: Column(
                    children: provider.bankaKartlari
                        .map(
                          (bk) => RadioListTile<String>(
                            value: bk.id,
                            activeColor: GumusTema.turuncu,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${bk.takmaAd} (${bk.kartSahibi})',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: GumusTema.metinAnaRengi(ctx),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: GumusTema.turuncu,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      provider.otomatikDolumAyarla(
                        aktif: aktif,
                        esik: seciliEsik,
                        tutar: seciliTutar,
                        bankaKartId: seciliKartId,
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            aktif
                                ? 'Otomatik dolum aktif: ₺${seciliEsik.toInt()} altı → +₺${seciliTutar.toInt()}'
                                : 'Otomatik dolum talimatı kapatıldı.',
                          ),
                        ),
                      );
                    },
                    child: const Text(
                      'Talimatı Kaydet',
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
  }

  Future<bool> _pinDogrulaVeOnayla(
    BuildContext context, {
    required String baslik,
  }) async {
    final provider = context.read<UlasimProvider>();
    if (!provider.transferPinAktif) return true;
    final ctrl = TextEditingController();
    String? hata;
    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: GumusTema.kartRengi(ctx),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            baslik,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: GumusTema.metinAnaRengi(ctx),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Devam etmek için 4 haneli transfer PIN\'inizi girin.',
                style: TextStyle(
                  fontSize: 13,
                  color: GumusTema.metinIkincilRengi(ctx),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                autofocus: true,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                style: TextStyle(
                  fontSize: 22,
                  letterSpacing: 8,
                  fontWeight: FontWeight.w800,
                  color: GumusTema.metinAnaRengi(ctx),
                ),
                decoration: InputDecoration(
                  hintText: '••••',
                  errorText: hata,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: GumusTema.turuncu,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (!provider.transferPinDogrula(ctrl.text)) {
                  setDialogState(() => hata = '4 haneli PIN hatalı.');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Onayla'),
            ),
          ],
        ),
      ),
    );
    return onay == true;
  }

  void _yeniKartEkleSheet(BuildContext context) {
    final provider = context.read<UlasimProvider>();
    final etiketCtrl = TextEditingController();
    final noCtrl = TextEditingController();
    YolcuTipi seciliTip = provider.yolcuTipi;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              16,
              22,
              MediaQuery.of(ctx).viewInsets.bottom + 22,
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
                      color: GumusTema.kenarlikRengi(ctx),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Fiziksel Gümüş Kart Ekle',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kendinize veya ailenize ait ikinci bir 29 Gümüş Kart tanımlayın.',
                  style: TextStyle(
                    color: GumusTema.metinIkincilRengi(ctx),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: etiketCtrl,
                  cursorColor: GumusTema.turuncu,
                  style: TextStyle(color: GumusTema.metinAnaRengi(ctx)),
                  decoration: InputDecoration(
                    labelText: 'Kart İsmi (örn. Kardeşimin Kartı)',
                    labelStyle: TextStyle(
                      color: GumusTema.metinIkincilRengi(ctx),
                    ),
                    filled: true,
                    fillColor: GumusTema.arkaPlanRengi(ctx),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: GumusTema.kenarlikRengi(ctx),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: GumusTema.kenarlikRengi(ctx),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: GumusTema.turuncu,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 16,
                  cursorColor: GumusTema.turuncu,
                  style: TextStyle(color: GumusTema.metinAnaRengi(ctx)),
                  decoration: InputDecoration(
                    labelText: 'Kart Numarası (son 4 hanesi yeterli)',
                    labelStyle: TextStyle(
                      color: GumusTema.metinIkincilRengi(ctx),
                    ),
                    counterText: '',
                    filled: true,
                    fillColor: GumusTema.arkaPlanRengi(ctx),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: GumusTema.kenarlikRengi(ctx),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: GumusTema.kenarlikRengi(ctx),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: GumusTema.turuncu,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: YolcuTipi.values.map((tip) {
                    final secili = seciliTip == tip;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: tip == YolcuTipi.altmisBesUstu ? 0 : 8,
                        ),
                        child: ChoiceChip(
                          label: Text(tip.ad),
                          selected: secili,
                          selectedColor: GumusTema.turuncu,
                          backgroundColor: GumusTema.arkaPlanRengi(ctx),
                          showCheckmark: false,
                          side: BorderSide(
                            color: secili
                                ? GumusTema.turuncu
                                : GumusTema.kenarlikRengi(ctx),
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: secili
                                ? Colors.white
                                : GumusTema.metinAnaRengi(ctx),
                          ),
                          onSelected: (_) =>
                              setModalState(() => seciliTip = tip),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: GumusTema.turuncu,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    onPressed: () {
                      provider.yeniKartEkle(
                        etiket: etiketCtrl.text,
                        sonDortHane: noCtrl.text,
                        ogrenciMi: seciliTip == YolcuTipi.ogrenci,
                        ucretsizMi: seciliTip.ucretsizMi,
                      );
                      Navigator.pop(ctx);
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_sayfaKontrol.hasClients) {
                          _sayfaKontrol.animateToPage(
                            provider.aktifKartIndex,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      });
                    },
                    child: const Text(
                      'Kartı Cüzdana Tanıt',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _arkadasaGonderSheet(BuildContext context) {
    final provider = context.read<UlasimProvider>();
    final aliciCtrl = TextEditingController();
    final notCtrl = TextEditingController();
    double seciliMiktar = 50.0;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final turuncuVurgu = GumusTema.karanlikMi(ctx)
              ? GumusTema.turuncuAcik
              : GumusTema.turuncuKoyu;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                16,
                22,
                MediaQuery.of(ctx).viewInsets.bottom + 22,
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
                        color: GumusTema.kenarlikRengi(ctx),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Arkadaşına Bakiye Gönder',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinAnaRengi(ctx),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kullanılabilir bakiye: ${tlFormatla(provider.bakiye)}',
                    style: TextStyle(
                      color: GumusTema.metinIkincilRengi(ctx),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: aliciCtrl,
                    cursorColor: GumusTema.turuncu,
                    style: TextStyle(color: GumusTema.metinAnaRengi(ctx)),
                    decoration: InputDecoration(
                      labelText: 'Alıcı Gümüş Kart No veya Telefon',
                      labelStyle: TextStyle(
                        color: GumusTema.metinIkincilRengi(ctx),
                      ),
                      hintText: 'Örn: 2900 1453 veya 05XX...',
                      hintStyle: TextStyle(
                        color: GumusTema.metinSolukRengi(ctx),
                      ),
                      prefixIcon: Icon(
                        Icons.person_outline_rounded,
                        color: GumusTema.metinIkincilRengi(ctx),
                      ),
                      filled: true,
                      fillColor: GumusTema.arkaPlanRengi(ctx),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: GumusTema.kenarlikRengi(ctx),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: GumusTema.kenarlikRengi(ctx),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: GumusTema.turuncu,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Gönderilecek tutar',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: GumusTema.metinAnaRengi(ctx),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [20.0, 35.0, 50.0, 100.0].map((m) {
                      final secili = seciliMiktar == m;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: m == 100.0 ? 0 : 8),
                          child: GestureDetector(
                            onTap: () => setModalState(() => seciliMiktar = m),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: secili
                                    ? GumusTema.turuncu
                                    : GumusTema.seftaliRengi(ctx),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: secili
                                      ? GumusTema.turuncu
                                      : GumusTema.seftaliKenarRengi(ctx),
                                ),
                              ),
                              child: Text(
                                '₺${m.toInt()}',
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
                    controller: notCtrl,
                    cursorColor: GumusTema.turuncu,
                    style: TextStyle(color: GumusTema.metinAnaRengi(ctx)),
                    decoration: InputDecoration(
                      labelText: 'Not (isteğe bağlı)',
                      labelStyle: TextStyle(
                        color: GumusTema.metinIkincilRengi(ctx),
                      ),
                      hintText: 'Örn: İyi dersler!',
                      hintStyle: TextStyle(
                        color: GumusTema.metinSolukRengi(ctx),
                      ),
                      filled: true,
                      fillColor: GumusTema.arkaPlanRengi(ctx),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: GumusTema.kenarlikRengi(ctx),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: GumusTema.kenarlikRengi(ctx),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: GumusTema.turuncu,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: GumusTema.turuncu,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      onPressed: () async {
                        final alici = aliciCtrl.text.trim();
                        if (alici.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Lütfen alıcı bilgisini girin.'),
                            ),
                          );
                          return;
                        }
                        final pinOk = await _pinDogrulaVeOnayla(
                          context,
                          baslik: 'Bakiye Transferi PIN Onayı',
                        );
                        if (!pinOk || !context.mounted) return;
                        final ok = provider.arkadasaBakiyeGonder(
                          aliciKartVeyaTel: alici,
                          miktar: seciliMiktar,
                          not: notCtrl.text,
                        );
                        final oto = provider.sonOtomatikDolumTutariTuket();
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? '${tlFormatla(seciliMiktar)} bakiye başarıyla gönderildi!'
                                      '${oto != null ? ' Otomatik dolum ile +${tlFormatla(oto)} yüklendi.' : ''}'
                                  : 'Yetersiz bakiye! Önce kartınıza dolum yapın.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: Text(
                        '${tlFormatla(seciliMiktar)} Gönder',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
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
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final turuncuVurgu =
        karanlik ? GumusTema.turuncuAcik : GumusTema.turuncuKoyu;

    return Column(
      children: [
        GumusUstBaslik(
          ustYazi: 'DİJİTAL KARTIM',
          baslik: 'Gümüş Kart',
          sagIkon: provider.misafirMi
              ? Icons.login_rounded
              : Icons.qr_code_scanner_rounded,
          onSagTik: () {
            if (provider.misafirMi) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GirisEkrani()),
              );
            } else {
              qrBinisSheetGoster(context);
            }
          },
        ),
        if (provider.misafirMi)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 24),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 28,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: GumusTema.seftaliRengi(context),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_person_outlined,
                          color: GumusTema.turuncu,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Dijital Gümüş Kart İçin Giriş Yapın',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Kartınızı tanıtmak, bakiye yüklemek, QR ile biniş yapmak ve arkadaşınıza bakiye göndermek için ücretsiz hesap oluşturun.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                      const SizedBox(height: 20),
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
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const GirisEkrani(),
                            ),
                          ),
                          child: const Text(
                            'Giriş Yap',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: turuncuVurgu,
                            side: const BorderSide(color: GumusTema.turuncu),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const GirisEkrani(
                                kayitSekmesiAcik: true,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Ücretsiz Kayıt Ol',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              // Kartlarım başlığı + "+ Kart ekle"
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Kartlarım (${provider.kartlar.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinIkincilRengi(context),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _yeniKartEkleSheet(context),
                    child: Row(
                      children: [
                        Icon(
                          Icons.add_circle_outline_rounded,
                          size: 17,
                          color: turuncuVurgu,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Kart ekle',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: turuncuVurgu,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Boş Durum veya Kaydırılabilir Çoklu Gümüş Kart Carousel
              if (!provider.kartVarMi)
                Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 24),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 28,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: GumusTema.seftaliRengi(context),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.credit_card_off_rounded,
                          color: GumusTema.turuncu,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Henüz kayıtlı Gümüş Kart\'ınız yok',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Satış noktasından aldığınız fiziksel 29 Gümüş Kartınızı numarasını girerek cüzdanınıza tanımlayabilirsiniz.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: GumusTema.turuncu,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _yeniKartEkleSheet(context),
                        icon: const Icon(Icons.add_card_rounded),
                        label: const Text(
                          'Gümüş Kartımı Tanıt',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DolumNoktalariEkrani(),
                          ),
                        ),
                        icon: Icon(
                          Icons.storefront_outlined,
                          size: 18,
                          color: turuncuVurgu,
                        ),
                        label: Text(
                          'Satış & Başvuru Noktalarını Gör',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: turuncuVurgu,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: 238,
                  child: PageView.builder(
                    controller: _sayfaKontrol,
                    itemCount: provider.kartlar.length,
                    onPageChanged: provider.aktifKartSec,
                    itemBuilder: (context, i) {
                      final kart = provider.kartlar[i];
                      return Container(
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          gradient: kart.blokeMi
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFF991B1B),
                                    Color(0xFF450A0A),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : GumusTema.turuncuGecis,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: (kart.blokeMi
                                      ? const Color(0xFF991B1B)
                                      : GumusTema.turuncu)
                                  .withValues(alpha: 0.28),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white24,
                                  ),
                                  child: Image.asset(
                                    'assets/images/gumus_kart_logo.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '29 GÜMÜŞ KART',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      Text(
                                        '${kart.etiket} · ${provider.kullaniciAdi}',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.86),
                                          fontSize: 12.5,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: kart.blokeMi
                                      ? null
                                      : () => provider
                                          .kartTipiDegistir(!kart.ogrenciMi),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: kart.blokeMi
                                          ? Colors.redAccent
                                              .withValues(alpha: 0.45)
                                          : Colors.white
                                              .withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      kart.blokeMi
                                          ? 'BLOKE'
                                          : kart.tarifeEtiketi,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () =>
                                      _kartAyarlariSheet(context, kart),
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.22),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.more_horiz_rounded,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              'MEVCUT BAKİYE',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.9,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  tlFormatla(kart.bakiye),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  kart.kartNo,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 13,
                                    letterSpacing: 1.0,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: GumusBasmaEfekti(
                                    child: FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: GumusTema.turuncuKoyu,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 11,
                                        ),
                                      ),
                                      onPressed: () =>
                                          qrBinisSheetGoster(context),
                                      icon: const Icon(
                                        Icons.qr_code_2_rounded,
                                        size: 19,
                                      ),
                                      label: const Text(
                                        'QR ile Bin',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: GumusBasmaEfekti(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.55),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 11,
                                        ),
                                      ),
                                      onPressed: () =>
                                          _arkadasaGonderSheet(context),
                                      icon: const Icon(
                                        Icons.send_rounded,
                                        size: 17,
                                      ),
                                      label: const Text(
                                        'Bakiye Gönder',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

              if (provider.kartlar.length > 1) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(provider.kartlar.length, (i) {
                    final aktif = i == provider.aktifKartIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: aktif ? 20 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: aktif
                            ? GumusTema.turuncu
                            : GumusTema.seftaliKenarRengi(context),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
              ],

              if (provider.dusukBakiyeMi) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFDC2626),
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Düşük bakiye uyarısı',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Bakiyeniz 1 binişin (${tlFormatla(provider.tekBinisUcreti)}) altında. Kesintisiz yolculuk için bakiye yükleyin.',
                              style: TextStyle(
                                fontSize: 12,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _odemeEkraniniAc(context, tutar: 100),
                        child: const Text(
                          'Yükle',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (provider.kartVarMi) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: GumusBasmaEfekti(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: GumusTema.turuncu,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => _odemeEkraniniAc(context),
                      icon: const Icon(Icons.add_card_rounded, size: 21),
                      label: const Text(
                        'Bakiye Yükle',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Otomatik Dolum Talimatı Kartı
                Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _otomatikDolumSheet(context),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: provider.otomatikDolumAktif
                                    ? GumusTema.basari.withValues(alpha: 0.14)
                                    : GumusTema.seftaliRengi(context),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                Icons.autorenew_rounded,
                                color: provider.otomatikDolumAktif
                                    ? GumusTema.basari
                                    : GumusTema.turuncu,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Otomatik Dolum Talimatı',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: GumusTema.metinAnaRengi(context),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    provider.otomatikDolumAktif &&
                                            provider.otomatikDolumBankaKarti !=
                                                null
                                        ? 'Aktif: ₺${provider.otomatikDolumEsik.toInt()} altı → +₺${provider.otomatikDolumTutar.toInt()} (${provider.otomatikDolumBankaKarti!.takmaAd})'
                                        : 'Bakiye azalınca kayıtlı banka kartıyla otomatik yükle',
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: provider.otomatikDolumAktif
                                    ? GumusTema.basari.withValues(alpha: 0.14)
                                    : GumusTema.seftaliRengi(context),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                provider.otomatikDolumAktif ? 'Açık' : 'Ayarla',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: provider.otomatikDolumAktif
                                      ? GumusTema.basari
                                      : turuncuVurgu,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Fiziksel Dolum Noktaları & Kiosklar Kısayol Kartı (Özellik 3)
              Container(
                decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const DolumNoktalariEkrani(),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: GumusTema.seftaliRengi(context),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.storefront_outlined,
                              color: GumusTema.turuncu,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Fiziksel Dolum Noktaları & Kiosklar',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: GumusTema.metinAnaRengi(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '7/24 dolum cihazları, bayiler ve vize merkezi',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: GumusTema.metinIkincilRengi(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Aylık Harcama & Tasarruf Özeti (Özellik 4)
              Text(
                'Bu ayın ulaşım özeti',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 12),
              _AylikOzetKarti(provider: provider),

              const SizedBox(height: 24),

              Text(
                'Son kart hareketleri',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 12),

              Container(
                decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                child: Column(
                  children: List.generate(provider.islemler.length, (i) {
                    final islem = provider.islemler[i];
                    final ikon = switch (islem.tur) {
                      IslemTuru.yukleme => Icons.add_card_rounded,
                      IslemTuru.transfer => Icons.swap_horiz_rounded,
                      IslemTuru.binis => Icons.directions_bus_outlined,
                    };
                    return Column(
                      children: [
                        if (i > 0)
                          Divider(
                            height: 1,
                            indent: 64,
                            endIndent: 16,
                            color: GumusTema.ayiriciRengi(context),
                          ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: islem.yuklemeMi
                                      ? (karanlik
                                          ? GumusTema.basari
                                              .withValues(alpha: 0.18)
                                          : const Color(0xFFDCFCE7))
                                      : GumusTema.seftaliRengi(context),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  ikon,
                                  color: islem.yuklemeMi
                                      ? GumusTema.basari
                                      : GumusTema.turuncu,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      islem.baslik,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: GumusTema.metinAnaRengi(context),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${islem.altBaslik} · ${saatNoktali(islem.tarih)}',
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
                              Text(
                                '${islem.yuklemeMi ? '+' : '-'}${tlFormatla(islem.tutar)}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: islem.yuklemeMi
                                      ? GumusTema.basari
                                      : GumusTema.metinAnaRengi(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AylikOzetKarti extends StatelessWidget {
  final UlasimProvider provider;

  const _AylikOzetKarti({required this.provider});

  @override
  Widget build(BuildContext context) {
    final harcama = provider.aylikToplamHarcama;
    final yukleme = provider.aylikToplamYukleme;
    final toplamHacim = (harcama + yukleme).clamp(1.0, double.infinity);
    final harcamaOrani = (harcama / toplamHacim).clamp(0.08, 0.92);

    return Container(
      decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _OzetSutun(
                  etiket: 'Toplam harcama',
                  deger: tlFormatla(harcama),
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: GumusTema.ayiriciRengi(context),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _OzetSutun(
                  etiket: 'Yolculuk sayısı',
                  deger: '${provider.aylikBinisSayisi} biniş',
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: GumusTema.ayiriciRengi(context),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _OzetSutun(
                  etiket: provider.yolcuTipi == YolcuTipi.ogrenci
                      ? 'Öğrenci kazancı'
                      : 'Bu ay yükleme',
                  deger: tlFormatla(
                    provider.yolcuTipi == YolcuTipi.ogrenci
                        ? provider.ogrenciTasarrufTutari
                        : provider.aylikToplamYukleme,
                  ),
                  yesilVurgu: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  Expanded(
                    flex: (harcamaOrani * 100).round(),
                    child: Container(color: GumusTema.turuncu),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    flex: ((1 - harcamaOrani) * 100).round(),
                    child: Container(color: GumusTema.basari),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Harcama: ${tlFormatla(harcama)}',
                style: TextStyle(
                  fontSize: 12,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ),
              Text(
                'Yüklenen: ${tlFormatla(yukleme)}',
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
}

class _OzetSutun extends StatelessWidget {
  final String etiket;
  final String deger;
  final bool yesilVurgu;

  const _OzetSutun({
    required this.etiket,
    required this.deger,
    this.yesilVurgu = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiket,
          style: TextStyle(
            fontSize: 11.5,
            color: GumusTema.metinIkincilRengi(context),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          deger,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color:
                yesilVurgu ? GumusTema.basari : GumusTema.metinAnaRengi(context),
          ),
        ),
      ],
    );
  }
}
