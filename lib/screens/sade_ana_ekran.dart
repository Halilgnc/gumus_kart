import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import '../widgets/qr_binis_sheet.dart';
import 'ana_ekran.dart';
import 'dolum_noktalari_ekrani.dart';
import 'duraklar_ekrani.dart';
import 'geri_bildirim_ekrani.dart';
import 'giris_ekrani.dart';
import 'sehirler_arasi_ekrani.dart';
import 'yol_tarifi_ekrani.dart';

/// 65 Yaş+ kullanıcılar için büyük yazılı, yüksek kontrastlı 3 sekmeli sade arayüz.
class SadeAnaEkran extends StatefulWidget {
  const SadeAnaEkran({super.key});

  @override
  State<SadeAnaEkran> createState() => _SadeAnaEkranState();
}

class _SadeAnaEkranState extends State<SadeAnaEkran> {
  int _sekme = 0;

  void _kartTanitDialog(BuildContext context) {
    final provider = context.read<UlasimProvider>();
    final etiketCtrl = TextEditingController(text: '65 Yaş+ Kartım');
    final noCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          '65 Yaş+ Gümüş Kartını Tanıt',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: GumusTema.metinAnaRengi(ctx),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Gümüş Kart merkezinden aldığınız kartın son 4 hanesini girin.',
              style: TextStyle(
                fontSize: 15,
                color: GumusTema.metinIkincilRengi(ctx),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: etiketCtrl,
              style: TextStyle(
                fontSize: 17,
                color: GumusTema.metinAnaRengi(ctx),
              ),
              decoration: InputDecoration(
                labelText: 'Kart Adı',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noCtrl,
              keyboardType: TextInputType.number,
              maxLength: 16,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: GumusTema.metinAnaRengi(ctx),
              ),
              decoration: InputDecoration(
                labelText: 'Kart Numarası (son 4 hane)',
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç', style: TextStyle(fontSize: 16)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: GumusTema.turuncu,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              provider.yeniKartEkle(
                etiket: etiketCtrl.text,
                sonDortHane: noCtrl.text,
                ogrenciMi: false,
                ucretsizMi: true,
              );
              Navigator.pop(ctx);
            },
            child: const Text(
              'Kartı Kaydet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _hizliRotaGoster(
    BuildContext context,
    UlasimProvider provider, {
    required String baslangicId,
    required String hedefId,
    required String hedefAd,
  }) {
    final rotalar = provider.rotaBul(baslangicId, hedefId);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$hedefAd Nasıl Giderim?',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: GumusTema.metinAnaRengi(ctx),
                ),
              ),
              const SizedBox(height: 12),
              if (rotalar.isEmpty)
                Text(
                  'Bulunduğunuz durağa zaten çok yakın veya yürüyüş mesafesinde.',
                  style: TextStyle(
                    fontSize: 16,
                    color: GumusTema.metinIkincilRengi(ctx),
                  ),
                )
              else
                ...rotalar.take(2).map((r) {
                  final ozet = r.adimlar
                      .map((a) => '${a.hat.kod} (${a.binis.ad} → ${a.inis.ad})')
                      .join(' + ');
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: GumusTema.seftaliRengi(ctx),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Yaklaşık ${r.toplamSureDakika} dakika · 65 Yaş+ Ücretsiz',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: GumusTema.turuncu,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ozet,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: GumusTema.metinAnaRengi(ctx),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: GumusTema.turuncu,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Tamam',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: IndexedStack(
        index: _sekme,
        children: [
          _sadeAnaSayfa(context, provider),
          const _SadeOtobusSaatleriSekmesi(),
          _sadeProfilSekmesi(context, provider),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: GumusTema.kartRengi(context),
          border: Border(
            top: BorderSide(color: GumusTema.kenarlikRengi(context), width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 76,
            child: Row(
              children: [
                _SadeAltOge(
                  ikon: Icons.home_rounded,
                  etiket: 'Ana Sayfa',
                  secili: _sekme == 0,
                  onTap: () => setState(() => _sekme = 0),
                ),
                _SadeAltOge(
                  ikon: Icons.directions_bus_rounded,
                  etiket: 'Otobüs Saatleri',
                  secili: _sekme == 1,
                  onTap: () => setState(() => _sekme = 1),
                ),
                _SadeAltOge(
                  ikon: Icons.badge_rounded,
                  etiket: 'Kartım & Profil',
                  secili: _sekme == 2,
                  onTap: () => setState(() => _sekme = 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sadeAnaSayfa(BuildContext context, UlasimProvider provider) {
    return ZamanlayiciYenileyici(
      builder: (context, simdi) {
        final yakinDurak =
            provider.enYakinDuraklar(provider.kullaniciKonumu, limit: 1).first.key;
        final siradaki = provider
            .yaklasanSeferler(yakinDurak.id, simdi: simdi, limit: 1, yarinDahil: true)
            .first;
        final kalan = siradaki.kalanDakika(simdi);

        return Column(
          children: [
            GumusUstBaslik(
              ustYazi: '65 YAŞ+ KOLAY KULLANIM',
              baslik: 'Gümüş Kart',
              solLogoGoster: true,
              sagIkon: Icons.support_agent_rounded,
              onSagTik: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GeriBildirimEkrani()),
              ),
            ),
            const CevrimdisiDurumSeridi(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                children: [
                  Text(
                    '${karsilamaMetni(simdi)}, ${provider.kullaniciAdi}',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 1. DEV ÜCRETSİZ QR BİNİŞ VEYA KART TANITMA KARTI
                  Container(
                    decoration: BoxDecoration(
                      gradient: GumusTema.turuncuGecis,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          provider.kartVarMi
                              ? 'ÜCRETSİZ BİNİŞ KARTIM'
                              : 'FİZİKSEL KART TANITMA',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          provider.kartVarMi
                              ? '${provider.aktifKartOrNull!.etiket} · ₺0,00'
                              : '65 Yaş+ Kartınızı Tanıtın',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: GumusTema.turuncuKoyu,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: provider.kartVarMi
                                ? () => qrBinisSheetGoster(context)
                                : () => _kartTanitDialog(context),
                            icon: Icon(
                              provider.kartVarMi
                                  ? Icons.qr_code_2_rounded
                                  : Icons.add_card_rounded,
                              size: 26,
                            ),
                            label: Text(
                              provider.kartVarMi
                                  ? 'Ücretsiz QR Biniş Göster'
                                  : 'Gümüş Kartımı Tanıt',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (!provider.kartVarMi) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DolumNoktalariEkrani(),
                                ),
                              ),
                              child: const Text(
                                'Kart Satış & Başvuru Noktalarını Gör →',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. YAKINIMDAKİ DURAK BÜYÜK KARTI
                  Container(
                    decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DuraklarEkrani(
                            baslangicDurakId: yakinDurak.id,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'EN YAKIN DURAĞINIZ',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: GumusTema.turuncu,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    yakinDurak.ad,
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: GumusTema.metinAnaRengi(context),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Sıradaki: ${siradaki.hat.kod} (${siradaki.hat.tip.ad})',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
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
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: GumusTema.seftaliRengi(context),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    kalan <= 1 ? 'ŞİMDİ' : '$kalan',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: GumusTema.turuncu,
                                    ),
                                  ),
                                  if (kalan > 1)
                                    const Text(
                                      'DK',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: GumusTema.turuncu,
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

                  const SizedBox(height: 20),

                  // 3. NEREYE GİDECEĞİM? (SIK GİDİLEN 4 YER)
                  Text(
                    'Nereye gitmek istersiniz?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SadeHedefButon(
                          ikon: Icons.local_hospital_outlined,
                          baslik: 'Yeni Hastane',
                          onTap: () => _hizliRotaGoster(
                            context,
                            provider,
                            baslangicId: yakinDurak.id,
                            hedefId: 'hastane',
                            hedefAd: 'Yeni Devlet Hastanesine',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SadeHedefButon(
                          ikon: Icons.account_balance_outlined,
                          baslik: 'Belediye / Çarşı',
                          onTap: () => _hizliRotaGoster(
                            context,
                            provider,
                            baslangicId: yakinDurak.id,
                            hedefId: 'ataturk',
                            hedefAd: 'Belediye / Çarşıya',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SadeHedefButon(
                          ikon: Icons.directions_bus_outlined,
                          baslik: 'Otogar',
                          onTap: () => _hizliRotaGoster(
                            context,
                            provider,
                            baslangicId: yakinDurak.id,
                            hedefId: 'otogar',
                            hedefAd: 'Gümüşhane Otogara',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SadeHedefButon(
                          ikon: Icons.map_outlined,
                          baslik: 'Başka Yer Seç',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const Scaffold(
                                body: YolTarifiEkrani(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // 4. ALO 153 & TRABZON-BAYBURT SEFERLERİ
                  _SadeGenisButon(
                    ikon: Icons.support_agent_rounded,
                    baslik: 'Alo 153 & Yardım Merkezi',
                    altYazi: 'Tek dokunuşla destek ve kayıp eşya',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GeriBildirimEkrani(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _SadeGenisButon(
                    ikon: Icons.commute_rounded,
                    baslik: 'Trabzon & Bayburt Minibüsleri',
                    altYazi: 'Sefer saatleri ve biletlerim',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SehirlerArasiEkrani(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _sadeProfilSekmesi(BuildContext context, UlasimProvider provider) {
    final karanlik = GumusTema.karanlikMi(context);
    return Column(
      children: [
        const GumusUstBaslik(
          ustYazi: '65 YAŞ+ HESABIM',
          baslik: 'Kartım & Profil',
          sagIkonGoster: false,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Container(
                decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.kullaniciAdi,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: GumusTema.metinAnaRengi(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '65 Yaş+ Ücretsiz Yolcu · ${provider.kullaniciTelefon}',
                      style: TextStyle(
                        fontSize: 15,
                        color: GumusTema.metinIkincilRengi(context),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (provider.kartVarMi)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: GumusTema.seftaliRengi(context),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '${provider.aktifKartOrNull!.etiket} · ${provider.aktifKartOrNull!.kartNo}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: GumusTema.turuncu,
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: GumusTema.turuncu,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => _kartTanitDialog(context),
                          icon: const Icon(Icons.add_card_rounded),
                          label: const Text(
                            '65 Yaş+ Gümüş Kartımı Tanıt',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
                child: SwitchListTile.adaptive(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  activeTrackColor: GumusTema.turuncu,
                  value: karanlik,
                  onChanged: provider.karanlikModDegistir,
                  title: Text(
                    'Karanlık Tema',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _SadeGenisButon(
                ikon: Icons.view_quilt_outlined,
                baslik: 'Standart Görünüme Geç',
                altYazi: '5 sekmeli tam uygulamayı kullan',
                onTap: () {
                  provider.sadeModDegistir(false);
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const AnaEkran()),
                  );
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFDC2626)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () async {
                    await provider.cikisYap();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const GirisEkrani()),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    'Güvenli Çıkış Yap',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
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

class _SadeOtobusSaatleriSekmesi extends StatefulWidget {
  const _SadeOtobusSaatleriSekmesi();

  @override
  State<_SadeOtobusSaatleriSekmesi> createState() =>
      _SadeOtobusSaatleriSekmesiState();
}

class _SadeOtobusSaatleriSekmesiState extends State<_SadeOtobusSaatleriSekmesi> {
  bool _donus = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final simdi = DateTime.now();
    final gun = TarifeGunuAciklama.bugunden(simdi);

    return Column(
      children: [
        const GumusUstBaslik(
          ustYazi: 'KOLAY SAAT LİSTESİ',
          baslik: 'Otobüs Saatleri',
          sagIkonGoster: false,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: GumusTema.seftaliRengi(context),
                    foregroundColor: GumusTema.turuncu,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: () => setState(() => _donus = !_donus),
                  icon: const Icon(Icons.swap_horiz_rounded, size: 24),
                  label: Text(
                    _donus ? 'Dönüş Yönü Saatleri' : 'Gidiş Yönü Saatleri',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ...provider.hatlar.map((hat) {
                final saatler = hat.saatlerGetir(gun: gun, donus: _donus);
                final simdikiSaatStr =
                    '${simdi.hour.toString().padLeft(2, '0')}:${simdi.minute.toString().padLeft(2, '0')}';
                final siradakiler = saatler
                    .where((s) => s.compareTo(simdikiSaatStr) > 0)
                    .take(3)
                    .toList();
                final gosterilecek = siradakiler.isNotEmpty
                    ? siradakiler
                    : saatler.take(3).toList();

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: GumusTema.turuncu,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              hat.kod,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              hat.ad,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: gosterilecek
                            .map(
                              (s) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: GumusTema.seftaliRengi(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  s.replaceAll(':', '.'),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: GumusTema.turuncu,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _SadeAltOge extends StatelessWidget {
  final IconData ikon;
  final String etiket;
  final bool secili;
  final VoidCallback onTap;

  const _SadeAltOge({
    required this.ikon,
    required this.etiket,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final renk =
        secili ? GumusTema.turuncu : GumusTema.metinIkincilRengi(context);
    return Expanded(
      child: GumusBasmaEfekti(
        basiliOlcek: 0.94,
        opaklikEfekti: false,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: secili
                      ? GumusTema.seftaliRengi(context)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(ikon, size: 27, color: renk),
              ),
              const SizedBox(height: 3),
              Text(
                etiket,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: secili ? FontWeight.w800 : FontWeight.w600,
                  color: renk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SadeHedefButon extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final VoidCallback onTap;

  const _SadeHedefButon({
    required this.ikon,
    required this.baslik,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GumusBasmaEfekti(
      basiliOlcek: 0.95,
      child: Container(
        decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
            child: Column(
              children: [
                Icon(ikon, size: 32, color: GumusTema.turuncu),
                const SizedBox(height: 8),
                Text(
                  baslik,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SadeGenisButon extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String altYazi;
  final VoidCallback onTap;

  const _SadeGenisButon({
    required this.ikon,
    required this.baslik,
    required this.altYazi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GumusBasmaEfekti(
      basiliOlcek: 0.97,
      child: Container(
        decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: GumusTema.seftaliRengi(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(ikon, color: GumusTema.turuncu, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        baslik,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      Text(
                        altYazi,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 26,
                  color: GumusTema.metinIkincilRengi(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
