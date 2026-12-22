import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'geri_bildirim_ekrani.dart';
import 'giris_ekrani.dart';
import 'sade_ana_ekran.dart';

/// Kullanıcı profili, öğrenci vize durumu, görünüm (Açık/Sistem/Karanlık),
/// bildirim ayarları ve Destek Merkezi erişim ekranı.
class ProfilEkrani extends StatelessWidget {
  final bool sekmeModu;

  const ProfilEkrani({super.key, this.sekmeModu = false});

  String _basHarfler(String ad) {
    final parcalar = ad
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parcalar.isEmpty) return 'GK';
    if (parcalar.length == 1) {
      return parcalar.first.characters.first.toUpperCase();
    }
    return '${parcalar.first.characters.first}${parcalar.last.characters.first}'
        .toUpperCase();
  }

  void _transferPinDialog(BuildContext context, UlasimProvider provider) {
    final ctrl = TextEditingController();
    String? hata;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: GumusTema.kartRengi(ctx),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            provider.transferPinAktif
                ? '4 Haneli Transfer PIN Değiştir'
                : '4 Haneli Transfer PIN Belirle',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: GumusTema.metinAnaRengi(ctx),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Arkadaşa bakiye gönderirken ve kart silerken bu PIN sorulur.',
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
                  hintText: '4 rakam',
                  errorText: hata,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (provider.transferPinAktif)
              TextButton(
                onPressed: () {
                  provider.transferPinKaldir();
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Transfer PIN\'i kaldırıldı.')),
                  );
                },
                child: const Text(
                  'PIN Kaldır',
                  style: TextStyle(color: Color(0xFFDC2626)),
                ),
              ),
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
                if (!provider.transferPinBelirle(ctrl.text)) {
                  setDialogState(() => hata = 'Lütfen 4 haneli rakam girin.');
                  return;
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('4 haneli transfer PIN\'i kaydedildi!')),
                );
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  void _sifreDegistirDialog(BuildContext context, UlasimProvider provider) {
    final eskiCtrl = TextEditingController();
    final yeniCtrl = TextEditingController();
    String? hata;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: GumusTema.kartRengi(ctx),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'Şifre Değiştir',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: GumusTema.metinAnaRengi(ctx),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: eskiCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Mevcut Şifre',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: yeniCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Yeni Şifre (en az 6 karakter)',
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: GumusTema.turuncu,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final sonuc = await provider.sifreDegistir(
                  mevcutSifre: eskiCtrl.text,
                  yeniSifre: yeniCtrl.text,
                );
                if (!ctx.mounted) return;
                if (sonuc != null) {
                  setDialogState(() => hata = sonuc);
                  return;
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Şifreniz güncellendi!')),
                );
              },
              child: const Text('Güncelle'),
            ),
          ],
        ),
      ),
    );
  }

  void _hesapSilOnayDialog(BuildContext context, UlasimProvider provider) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Hesabımı Sil',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFFDC2626),
          ),
        ),
        content: Text(
          'Hesabınız ve bu hesaba bağlı kayıtlı kart, işlem ve bilet verileri kalıcı olarak silinecektir. Emin misiniz?',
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
            onPressed: () async {
              await provider.hesabiSil();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const GirisEkrani()),
                (_) => false,
              );
            },
            child: const Text('Kalıcı Olarak Sil'),
          ),
        ],
      ),
    );
  }

  String _tarihFormatla(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}.${t.year}';

  void _bilgileriDuzenleSheet(BuildContext context, UlasimProvider provider) {
    final ogrenciProfil = provider.yolcuTipi == YolcuTipi.ogrenci;
    final adCtrl = TextEditingController(text: provider.kullaniciAdi);
    final okulCtrl = TextEditingController(text: provider.ogrenciOkul);
    final telCtrl = TextEditingController(text: provider.kullaniciTelefon);
    final epostaCtrl = TextEditingController(text: provider.kullaniciEposta);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        final altBosluk = MediaQuery.viewInsetsOf(ctx).bottom;
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(22, 14, 22, 22 + altBosluk),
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
                const SizedBox(height: 18),
                Text(
                  'Profil Bilgilerini Düzenle',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(ctx),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ogrenciProfil
                      ? 'Gümüş Kart hesabınıza bağlı iletişim ve okul bilgilerinizi güncelleyin.'
                      : 'Gümüş Kart hesabınıza bağlı iletişim bilgilerinizi güncelleyin.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: GumusTema.metinIkincilRengi(ctx),
                  ),
                ),
                const SizedBox(height: 18),
                _ProfilAlan(
                  etiket: 'Ad Soyad',
                  ikon: Icons.person_outline_rounded,
                  controller: adCtrl,
                ),
                if (ogrenciProfil) ...[
                  const SizedBox(height: 12),
                  _ProfilAlan(
                    etiket: 'Üniversite / Okul / Kurum',
                    ikon: Icons.school_outlined,
                    controller: okulCtrl,
                  ),
                ],
                const SizedBox(height: 12),
                _ProfilAlan(
                  etiket: 'Telefon Numarası',
                  ikon: Icons.phone_outlined,
                  controller: telCtrl,
                  klavye: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                _ProfilAlan(
                  etiket: 'E-posta Adresi',
                  ikon: Icons.alternate_email_rounded,
                  controller: epostaCtrl,
                  klavye: TextInputType.emailAddress,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          foregroundColor: GumusTema.metinIkincilRengi(ctx),
                          side: BorderSide(color: GumusTema.kenarlikRengi(ctx)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text(
                          'İptal',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          backgroundColor: GumusTema.turuncu,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          provider.profilGuncelle(
                            ad: adCtrl.text,
                            telefon: telCtrl.text,
                            eposta: epostaCtrl.text,
                            okul: ogrenciProfil ? okulCtrl.text : null,
                          );
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Profil bilgileriniz güncellendi.'),
                            ),
                          );
                        },
                        child: const Text(
                          'Değişiklikleri Kaydet',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final aktifKart = provider.aktifKartOrNull;
    final ogrenciProfil = provider.yolcuTipi == YolcuTipi.ogrenci;
    final yesilArkaPlan = karanlik
        ? GumusTema.basari.withValues(alpha: 0.18)
        : const Color(0xFFDCFCE7);

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: Column(
        children: [
          GumusUstBaslik(
            ustYazi: 'HESABIM & AYARLAR',
            baslik: 'Profilim',
            sagIkon: sekmeModu
                ? Icons.support_agent_rounded
                : Icons.arrow_back_rounded,
            onSagTik: () {
              if (sekmeModu) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const GeriBildirimEkrani(),
                  ),
                );
              } else {
                Navigator.pop(context);
              }
            },
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                if (provider.misafirMi)
                  Container(
                    decoration: GumusTema.kartDekorasyonu(context, yaricap: 24),
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: GumusTema.seftaliRengi(context),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: GumusTema.turuncu,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Misafir Modu',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: GumusTema.metinAnaRengi(context),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Kişisel Gümüş Kartınızı tanıtmak, bakiye yüklemek ve bilet almak için ücretsiz hesap oluşturun veya giriş yapın.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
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
                                child: const Text('Giriş Yap'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: GumusTema.turuncu,
                                  side: const BorderSide(
                                    color: GumusTema.turuncu,
                                  ),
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
                                child: const Text('Kayıt Ol'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else ...[
                // 1. Kullanıcı Profil Hero Kartı
                Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 24),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: GumusTema.turuncuGecis,
                            ),
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: GumusTema.seftaliRengi(context),
                                border: Border.all(
                                  color: GumusTema.kartRengi(context),
                                  width: 2.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _basHarfler(provider.kullaniciAdi),
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  color: GumusTema.turuncu,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        provider.kullaniciAdi,
                                        style: TextStyle(
                                          fontSize: 21,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                          color: GumusTema.metinAnaRengi(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.verified_rounded,
                                      size: 18,
                                      color: GumusTema.turuncu,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  provider.ogrenciOkul.trim().isNotEmpty
                                      ? provider.ogrenciOkul
                                      : '${provider.yolcuTipi.ad} Yolcu · Gümüş Kart',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: GumusTema.metinIkincilRengi(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Divider(height: 1, color: GumusTema.ayiriciRengi(context)),
                      const SizedBox(height: 14),
                      _BilgiSatiri(
                        ikon: Icons.phone_outlined,
                        baslik: 'Telefon',
                        deger: provider.kullaniciTelefon,
                      ),
                      const SizedBox(height: 10),
                      _BilgiSatiri(
                        ikon: Icons.alternate_email_rounded,
                        baslik: 'E-posta',
                        deger: provider.kullaniciEposta,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: karanlik
                                ? GumusTema.turuncu
                                : GumusTema.turuncuKoyu,
                            backgroundColor: GumusTema.seftaliKartRengi(
                              context,
                            ),
                            side: BorderSide(
                              color: GumusTema.seftaliKenarRengi(context),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () =>
                              _bilgileriDuzenleSheet(context, provider),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text(
                            'Bilgileri Düzenle',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 2. Hızlı Özet İstatistik Satırı
                Row(
                  children: [
                    Expanded(
                      child: _OzetIstatistikKarti(
                        ikon: Icons.credit_card_rounded,
                        etiket: 'Kayıtlı Kart',
                        deger: '${provider.kartlar.length}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OzetIstatistikKarti(
                        ikon: Icons.directions_bus_outlined,
                        etiket: 'Bu Ay Biniş',
                        deger: '${provider.aylikBinisSayisi}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OzetIstatistikKarti(
                        ikon: ogrenciProfil
                            ? Icons.savings_outlined
                            : Icons.account_balance_wallet_outlined,
                        etiket: ogrenciProfil
                            ? 'Öğrenci Kazancı'
                            : 'Bu Ay Harcama',
                        deger: tlFormatla(
                          ogrenciProfil
                              ? provider.ogrenciTasarrufTutari
                              : provider.aylikToplamHarcama,
                        ),
                        vurgulu: true,
                      ),
                    ),
                  ],
                ),

                // 3. Öğrenci Vize Durumu Kartı (yalnızca öğrenci hesaplarda)
                if (ogrenciProfil) ...[
                const SizedBox(height: 18),
                Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: GumusTema.seftaliRengi(context),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Icon(
                              Icons.badge_outlined,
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
                                  'Öğrenci Vize Durumu',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: GumusTema.metinAnaRengi(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  aktifKart == null
                                      ? 'Kayıtlı Gümüş Kart yok'
                                      : '${aktifKart.ogrenciMi ? 'Öğrenci Kartı' : 'Tam Kart'} · ${aktifKart.kartNo}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: GumusTema.metinIkincilRengi(context),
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
                              color: yesilArkaPlan,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: GumusTema.basari,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Aktif',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: GumusTema.basari,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: GumusTema.arkaPlanRengi(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: GumusTema.kenarlikRengi(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.event_available_rounded,
                              size: 20,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Vize Geçerlilik Tarihi',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: GumusTema.metinIkincilRengi(context),
                                ),
                              ),
                            ),
                            Text(
                              '${_tarihFormatla(provider.vizeBitisTarihi)} · Aktif',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: GumusTema.turuncu,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            provider.vizeYenile();
                            final yeniTarih = _tarihFormatla(
                              provider.vizeBitisTarihi,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'YÖKSİS doğrulaması tamamlandı! Öğrenci vizeniz $yeniTarih tarihine kadar uzatıldı.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.autorenew_rounded,
                            size: 19,
                          ),
                          label: const Text(
                            'Öğrenci Vizesini Yenile',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ],
                ],

                const SizedBox(height: 18),

                // 4. Görünüm / Karanlık Mod & Bildirim Kartı
                Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: GumusTema.seftaliRengi(context),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              karanlik
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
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
                                  'Görünüm ve Tercihler',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: GumusTema.metinAnaRengi(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Uygulama temasını ve bildirim ayarlarını seçin',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: GumusTema.metinIkincilRengi(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: GumusTema.arkaPlanRengi(context),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: GumusTema.kenarlikRengi(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            _TemaSecenekButonu(
                              etiket: 'Açık',
                              ikon: Icons.light_mode_outlined,
                              secili: provider.temaModu == ThemeMode.light,
                              onTap: () =>
                                  provider.temaModuDegistir(ThemeMode.light),
                            ),
                            _TemaSecenekButonu(
                              etiket: 'Sistem',
                              ikon: Icons.brightness_auto_outlined,
                              secili: provider.temaModu == ThemeMode.system,
                              onTap: () =>
                                  provider.temaModuDegistir(ThemeMode.system),
                            ),
                            _TemaSecenekButonu(
                              etiket: 'Karanlık',
                              ikon: Icons.dark_mode_outlined,
                              secili: provider.temaModu == ThemeMode.dark,
                              onTap: () =>
                                  provider.temaModuDegistir(ThemeMode.dark),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(height: 1, color: GumusTema.ayiriciRengi(context)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            color: GumusTema.turuncu,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sefer ve Duyuru Bildirimleri',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: GumusTema.metinAnaRengi(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Durak alarmları ve belediye ulaşım duyuruları',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: GumusTema.metinIkincilRengi(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: provider.bildirimlerAcik,
                            activeTrackColor: GumusTema.turuncu,
                            onChanged: provider.bildirimAyarDegistir,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 5. Destek & Yardım Merkezi Kartı (alt menüden buraya taşındı)
                Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const GeriBildirimEkrani(),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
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
                                Icons.support_agent_rounded,
                                color: GumusTema.turuncu,
                                size: 23,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Destek & Yardım Merkezi',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: GumusTema.metinAnaRengi(context),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Alo 153, Gümüş Kart Danışma, Kayıp Eşya & SSS',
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

                if (provider.kayitliMi) ...[
                  const SizedBox(height: 18),
                  Container(
                    decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                    padding: const EdgeInsets.all(18),
                    child: Material(
                      color: Colors.transparent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Text(
                          'Hesap & Güvenlik',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: GumusTema.metinAnaRengi(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.pin_outlined,
                            color: GumusTema.turuncu,
                          ),
                          title: Text(
                            '4 Haneli Transfer PIN\'i',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          subtitle: Text(
                            provider.transferPinAktif
                                ? 'Aktif · Transfer ve kart silmede sorulur'
                                : 'Kapalı · Ek güvenlik için PIN belirleyin',
                            style: TextStyle(
                              fontSize: 12,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                          onTap: () => _transferPinDialog(context, provider),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: GumusTema.turuncu,
                          secondary: const Icon(
                            Icons.accessibility_new_rounded,
                            color: GumusTema.turuncu,
                          ),
                          value: provider.sadeModAktif,
                          onChanged: (v) {
                            provider.sadeModDegistir(v);
                            if (v) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) => const SadeAnaEkran(),
                                ),
                                (_) => false,
                              );
                            }
                          },
                          title: Text(
                            '65 Yaş+ Sade Arayüz',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          subtitle: Text(
                            'Büyük yazılı, 3 sekmeli kolay kullanım modu',
                            style: TextStyle(
                              fontSize: 12,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: GumusTema.turuncu,
                          secondary: const Icon(
                            Icons.wifi_off_rounded,
                            color: GumusTema.turuncu,
                          ),
                          value: provider.cevrimdisiSimulasyon,
                          onChanged: (v) async {
                            final senkron =
                                await provider.cevrimdisiSimulasyonDegistir(v);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(
                                  v
                                      ? 'Çevrimdışı test modu açıldı.'
                                      : (senkron > 0
                                          ? 'Çevrimiçi olundu · $senkron bekleyen işlem senkronize edildi.'
                                          : 'Çevrimiçi moda dönüldü.'),
                                ),
                              ),
                            );
                          },
                          title: Text(
                            'Çevrimdışı Modu Test Et',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          subtitle: Text(
                            'İnternet yokken QR biniş ve önbellek davranışını dene',
                            style: TextStyle(
                              fontSize: 12,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                          ),
                        ),
                        if (provider.bekleyenIslemler.isNotEmpty)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.sync_rounded,
                              color: GumusTema.basari,
                            ),
                            title: Text(
                              'Bekleyen İşlemler (${provider.bekleyenIslemler.length})',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                            subtitle: Text(
                              provider.cevrimdisiMi
                                  ? 'İnternet gelince otomatik gönderilecek'
                                  : 'Dokunarak şimdi senkronize et',
                              style: TextStyle(
                                fontSize: 12,
                                color: GumusTema.metinIkincilRengi(context),
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: GumusTema.metinIkincilRengi(context),
                            ),
                            onTap: provider.cevrimdisiMi
                                ? null
                                : () {
                                    final adet =
                                        provider.bekleyenIslemleriSenkronizeEt();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '$adet bekleyen işlem senkronize edildi.',
                                        ),
                                      ),
                                    );
                                  },
                          ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.lock_reset_rounded,
                            color: GumusTema.turuncu,
                          ),
                          title: Text(
                            'Şifre Değiştir',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                          onTap: () => _sifreDegistirDialog(context, provider),
                        ),
                        Divider(color: GumusTema.ayiriciRengi(context)),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.logout_rounded,
                            color: GumusTema.turuncu,
                          ),
                          title: Text(
                            'Güvenli Çıkış Yap',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: GumusTema.metinAnaRengi(context),
                            ),
                          ),
                          onTap: () async {
                            await provider.cikisYap();
                            if (!context.mounted) return;
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) => const GirisEkrani(),
                              ),
                              (_) => false,
                            );
                          },
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.delete_forever_outlined,
                            color: Color(0xFFDC2626),
                          ),
                          title: const Text(
                            'Hesabımı Sil',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                          onTap: () => _hesapSilOnayDialog(context, provider),
                        ),
                      ],
                    ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BilgiSatiri extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String deger;

  const _BilgiSatiri({
    required this.ikon,
    required this.baslik,
    required this.deger,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(ikon, size: 18, color: GumusTema.metinSolukRengi(context)),
        const SizedBox(width: 10),
        Text(
          baslik,
          style: TextStyle(
            fontSize: 13.5,
            color: GumusTema.metinIkincilRengi(context),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            deger,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: GumusTema.metinAnaRengi(context),
            ),
          ),
        ),
      ],
    );
  }
}

class _OzetIstatistikKarti extends StatelessWidget {
  final IconData ikon;
  final String etiket;
  final String deger;
  final bool vurgulu;

  const _OzetIstatistikKarti({
    required this.ikon,
    required this.etiket,
    required this.deger,
    this.vurgulu = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ikon,
            size: 20,
            color: vurgulu ? GumusTema.basari : GumusTema.turuncu,
          ),
          const SizedBox(height: 10),
          Text(
            deger,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: vurgulu
                  ? GumusTema.basari
                  : GumusTema.metinAnaRengi(context),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            etiket,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: GumusTema.metinIkincilRengi(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemaSecenekButonu extends StatelessWidget {
  final String etiket;
  final IconData ikon;
  final bool secili;
  final VoidCallback onTap;

  const _TemaSecenekButonu({
    required this.etiket,
    required this.ikon,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: secili ? GumusTema.turuncu : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                ikon,
                size: 16,
                color: secili
                    ? Colors.white
                    : GumusTema.metinIkincilRengi(context),
              ),
              const SizedBox(width: 5),
              Text(
                etiket,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: secili ? FontWeight.w700 : FontWeight.w600,
                  color: secili
                      ? Colors.white
                      : GumusTema.metinIkincilRengi(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfilAlan extends StatelessWidget {
  final String etiket;
  final IconData ikon;
  final TextEditingController controller;
  final TextInputType? klavye;

  const _ProfilAlan({
    required this.etiket,
    required this.ikon,
    required this.controller,
    this.klavye,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: klavye,
      style: TextStyle(
        fontSize: 14.5,
        color: GumusTema.metinAnaRengi(context),
      ),
      decoration: InputDecoration(
        labelText: etiket,
        labelStyle: TextStyle(color: GumusTema.metinIkincilRengi(context)),
        prefixIcon: Icon(ikon, size: 20, color: GumusTema.turuncu),
        filled: true,
        fillColor: GumusTema.arkaPlanRengi(context),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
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
      ),
    );
  }
}
