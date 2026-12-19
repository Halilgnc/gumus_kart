import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'odeme_ekrani.dart';

/// 2+1 & arka 4'lü (16 koltuklu) minibüs koltuk seçimi ve bilet satın alma ekranı.
class BiletAlEkrani extends StatefulWidget {
  final SehirlerArasiHat hat;
  final String tarihIso;
  final String tarihGorunen;
  final String kalkisSaati;

  const BiletAlEkrani({
    super.key,
    required this.hat,
    required this.tarihIso,
    required this.tarihGorunen,
    required this.kalkisSaati,
  });

  @override
  State<BiletAlEkrani> createState() => _BiletAlEkraniState();
}

class _BiletAlEkraniState extends State<BiletAlEkrani> {
  int? _seciliKoltuk;
  late bool _ogrenciBileti;
  late BiletOdemeYontemi _odemeYontemi;
  late final TextEditingController _adCtrl;
  late final TextEditingController _telCtrl;
  String? _hataMesaji;

  @override
  void initState() {
    super.initState();
    final provider = context.read<UlasimProvider>();
    _ogrenciBileti = provider.ogrenciKarti;
    _odemeYontemi = provider.kartVarMi
        ? BiletOdemeYontemi.gumusKart
        : BiletOdemeYontemi.bankaKarti;
    _adCtrl = TextEditingController(text: provider.kullaniciAdi);
    _telCtrl = TextEditingController(text: provider.kullaniciTelefon);
  }

  @override
  void dispose() {
    _adCtrl.dispose();
    _telCtrl.dispose();
    super.dispose();
  }

  Future<void> _biletiSatinAl(UlasimProvider provider) async {
    setState(() => _hataMesaji = null);
    final koltuk = _seciliKoltuk;
    if (koltuk == null) {
      setState(() => _hataMesaji = 'Lütfen minibüs şemasından boş bir koltuk seçin.');
      return;
    }
    if (_adCtrl.text.trim().length < 2) {
      setState(() => _hataMesaji = 'Lütfen yolcu adını girin.');
      return;
    }
    if (_telCtrl.text.trim().length < 10) {
      setState(() => _hataMesaji = 'Lütfen geçerli bir telefon numarası girin.');
      return;
    }

    final ucret = _ogrenciBileti
        ? widget.hat.ogrenciUcret
        : widget.hat.tamUcret;

    String? bankaDetay;
    if (_odemeYontemi == BiletOdemeYontemi.gumusKart) {
      if (!provider.kartVarMi || provider.bakiye < ucret) {
        setState(
          () => _hataMesaji =
              'Gümüş Kart bakiyeniz yetersiz. Bakiye yükleyebilir veya banka kartıyla ödeyebilirsiniz.',
        );
        return;
      }
    } else {
      final kartAciklama = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => OdemeEkrani(
            baslangicTutar: ucret,
            biletOdemeModu: true,
            odemeBaslik:
                '${widget.hat.nereden} → ${widget.hat.nereye} · Koltuk $koltuk',
            odemeAltBaslik:
                '${widget.tarihGorunen} · ${widget.kalkisSaati} · ${_ogrenciBileti ? 'Öğrenci' : 'Tam'}',
          ),
        ),
      );
      if (!mounted || kartAciklama == null) return;
      bankaDetay = kartAciklama;
    }

    final bilet = provider.biletSatinAl(
      hat: widget.hat,
      tarihIso: widget.tarihIso,
      kalkisSaati: widget.kalkisSaati,
      koltukNo: koltuk,
      yolcuAdi: _adCtrl.text,
      yolcuTelefon: _telCtrl.text,
      ogrenciBileti: _ogrenciBileti,
      odemeYontemi: _odemeYontemi,
      bankaKartAciklama: bankaDetay,
    );

    if (bilet == null) {
      setState(
        () => _hataMesaji = 'Seçili koltuk dolmuş veya bakiye yetersiz görünüyor.',
      );
      return;
    }

    final oto = provider.sonOtomatikDolumTutariTuket();
    _biletOnayDialog(bilet, oto);
  }

  void _biletOnayDialog(SehirlerArasiBilet bilet, double? otoTutar) {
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
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: GumusTema.basari.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.confirmation_number_rounded,
                color: GumusTema.basari,
                size: 30,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Biletiniz Hazır!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: GumusTema.metinAnaRengi(ctx),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${bilet.nereden} → ${bilet.nereye} · ${bilet.kalkisSaati}',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: GumusTema.metinIkincilRengi(ctx),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: 144,
              height: 144,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: GumusTema.seftaliKenarRengi(ctx)),
              ),
              child: CustomPaint(painter: PnrQrCizici(pnr: bilet.pnr)),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: GumusTema.seftaliRengi(ctx),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    'PNR: ${bilet.pnr} · Koltuk ${bilet.koltukNo}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: GumusTema.turuncu,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${bilet.kalkisNoktasi} · ${bilet.peron}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: GumusTema.metinIkincilRengi(ctx),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            if (otoTutar != null) ...[
              const SizedBox(height: 8),
              Text(
                'Otomatik dolum ile Gümüş Kart\'ınıza +${tlFormatla(otoTutar)} eklendi.',
                style: const TextStyle(
                  fontSize: 12,
                  color: GumusTema.basari,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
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
                  'Biletlerime Git',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final turuncuVurgu =
        karanlik ? GumusTema.turuncuAcik : GumusTema.turuncuKoyu;
    final doluKoltuklar = provider.doluKoltuklar(
      widget.hat.id,
      widget.tarihIso,
      widget.kalkisSaati,
    );
    final seciliUcret =
        _ogrenciBileti ? widget.hat.ogrenciUcret : widget.hat.tamUcret;
    final gumusYeterli = provider.kartVarMi && provider.bakiye >= seciliUcret;

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      appBar: AppBar(
        backgroundColor: GumusTema.kartRengi(context),
        surfaceTintColor: Colors.transparent,
        foregroundColor: GumusTema.metinAnaRengi(context),
        title: const Text(
          'Koltuk Seç & Bilet Al',
          style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: GumusTema.kenarlikRengi(context)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          // 1. Sefer Özeti
          Container(
            decoration: BoxDecoration(
              gradient: GumusTema.turuncuGecis,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${widget.hat.nereden} → ${widget.hat.nereye}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.hat.peron,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.tarihGorunen} · ${widget.kalkisSaati} · Yaklaşık ${widget.hat.sureDakika} dk',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.hat.kalkisNoktasi} · ${widget.hat.isletmeci}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // 2. Minibüs Koltuk Şeması (16 koltuk: 4×(2+1) + arka 4'lü)
          Text(
            'Koltuk seçimi (2+1 Minibüs)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GumusTema.metinAnaRengi(context),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _KoltukAciklama(
                      renk: GumusTema.seftaliRengi(context),
                      kenar: GumusTema.seftaliKenarRengi(context),
                      etiket: 'Boş (${16 - doluKoltuklar.length})',
                    ),
                    const _KoltukAciklama(
                      renk: GumusTema.turuncu,
                      kenar: GumusTema.turuncu,
                      etiket: 'Seçili',
                    ),
                    _KoltukAciklama(
                      renk: GumusTema.ayiriciRengi(context),
                      kenar: GumusTema.kenarlikRengi(context),
                      etiket: 'Dolu (${doluKoltuklar.length})',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.album_outlined,
                          size: 20,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Şoför',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: GumusTema.arkaPlanRengi(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Ön Kapı →',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var sira = 0; sira < 4; sira++) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _koltukButonu(sira * 3 + 1, doluKoltuklar),
                      const SizedBox(width: 10),
                      _koltukButonu(sira * 3 + 2, doluKoltuklar),
                      const SizedBox(width: 34),
                      _koltukButonu(sira * 3 + 3, doluKoltuklar),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _koltukButonu(13, doluKoltuklar),
                    const SizedBox(width: 10),
                    _koltukButonu(14, doluKoltuklar),
                    const SizedBox(width: 10),
                    _koltukButonu(15, doluKoltuklar),
                    const SizedBox(width: 10),
                    _koltukButonu(16, doluKoltuklar),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. Yolcu Bilgisi & Tarife
          Text(
            'Yolcu bilgisi ve tarife',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GumusTema.metinAnaRengi(context),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _TarifeSecimKarti(
                  baslik: 'Öğrenci',
                  ucret: tlFormatla(widget.hat.ogrenciUcret),
                  secili: _ogrenciBileti,
                  onTap: () => setState(() => _ogrenciBileti = true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TarifeSecimKarti(
                  baslik: 'Tam Bilet',
                  ucret: tlFormatla(widget.hat.tamUcret),
                  secili: !_ogrenciBileti,
                  onTap: () => setState(() => _ogrenciBileti = false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _adCtrl,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(color: GumusTema.metinAnaRengi(context)),
            decoration: _inputDekorasyon(context, 'Yolcu Adı Soyadı'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _telCtrl,
            keyboardType: TextInputType.phone,
            style: TextStyle(color: GumusTema.metinAnaRengi(context)),
            decoration: _inputDekorasyon(context, 'Telefon Numarası'),
          ),

          const SizedBox(height: 20),

          // 4. Ödeme Yöntemi
          Text(
            'Ödeme yöntemi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: GumusTema.metinAnaRengi(context),
            ),
          ),
          const SizedBox(height: 10),
          _OdemeYontemKarti(
            baslik: 'Gümüş Kart Bakiyesi',
            altYazi: provider.kartVarMi
                ? '${provider.aktifKartOrNull!.etiket} · Bakiye: ${tlFormatla(provider.bakiye)}'
                : 'Kayıtlı Gümüş Kart yok',
            ikon: Icons.account_balance_wallet_outlined,
            secili: _odemeYontemi == BiletOdemeYontemi.gumusKart,
            onTap: () => setState(
              () => _odemeYontemi = BiletOdemeYontemi.gumusKart,
            ),
          ),
          if (_odemeYontemi == BiletOdemeYontemi.gumusKart && !gumusYeterli) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: GumusTema.seftaliRengi(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: GumusTema.seftaliKenarRengi(context)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: GumusTema.turuncu,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      provider.kartVarMi
                          ? 'Bakiye ${tlFormatla(seciliUcret)} için yetersiz.'
                          : 'Ödeme için banka kartını seçebilirsiniz.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: GumusTema.metinAnaRengi(context),
                      ),
                    ),
                  ),
                  if (provider.kartVarMi)
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OdemeEkrani(
                            baslangicTutar: (seciliUcret - provider.bakiye)
                                .clamp(50, 500)
                                .toDouble(),
                          ),
                        ),
                      ),
                      child: Text(
                        'Yükle',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: turuncuVurgu,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          _OdemeYontemKarti(
            baslik: 'Banka / Kredi Kartı',
            altYazi: provider.bankaKartlari.isEmpty
                ? 'Devam edince kart bilgilerinizi gireceksiniz'
                : 'Kart bilgilerinizi girin veya kayıtlı kartla ödeyin',
            ikon: Icons.credit_card_rounded,
            secili: _odemeYontemi == BiletOdemeYontemi.bankaKarti,
            onTap: () => setState(
              () => _odemeYontemi = BiletOdemeYontemi.bankaKarti,
            ),
          ),

          if (_hataMesaji != null) ...[
            const SizedBox(height: 12),
            Text(
              _hataMesaji!,
              style: const TextStyle(
                color: Color(0xFFDC2626),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 20),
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
              onPressed: () => _biletiSatinAl(provider),
              icon: const Icon(Icons.confirmation_number_outlined),
              label: Text(
                _seciliKoltuk == null
                    ? 'Önce Koltuk Seçin · ${tlFormatla(seciliUcret)}'
                    : _odemeYontemi == BiletOdemeYontemi.bankaKarti
                        ? 'Koltuk $_seciliKoltuk · ${tlFormatla(seciliUcret)} Ödemeye Geç'
                        : 'Koltuk $_seciliKoltuk · ${tlFormatla(seciliUcret)} Bileti Al',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _koltukButonu(int no, Set<int> doluKoltuklar) {
    final dolu = doluKoltuklar.contains(no);
    final secili = _seciliKoltuk == no;

    final Color arkaPlan = dolu
        ? GumusTema.ayiriciRengi(context)
        : (secili ? GumusTema.turuncu : GumusTema.seftaliRengi(context));
    final Color kenar = dolu
        ? GumusTema.kenarlikRengi(context)
        : (secili ? GumusTema.turuncu : GumusTema.seftaliKenarRengi(context));
    final Color metinRenk = dolu
        ? GumusTema.metinSolukRengi(context)
        : (secili ? Colors.white : GumusTema.metinAnaRengi(context));

    return GestureDetector(
      onTap: dolu ? null : () => setState(() => _seciliKoltuk = no),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 48,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: arkaPlan,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kenar, width: secili ? 1.8 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              dolu ? Icons.event_seat_rounded : Icons.event_seat_outlined,
              size: 16,
              color: metinRenk,
            ),
            Text(
              '$no',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: metinRenk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDekorasyon(BuildContext context, String etiket) {
    return InputDecoration(
      labelText: etiket,
      labelStyle: TextStyle(color: GumusTema.metinIkincilRengi(context)),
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

class _KoltukAciklama extends StatelessWidget {
  final Color renk;
  final Color kenar;
  final String etiket;

  const _KoltukAciklama({
    required this.renk,
    required this.kenar,
    required this.etiket,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: renk,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: kenar),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          etiket,
          style: TextStyle(
            fontSize: 12,
            color: GumusTema.metinIkincilRengi(context),
          ),
        ),
      ],
    );
  }
}

class _TarifeSecimKarti extends StatelessWidget {
  final String baslik;
  final String ucret;
  final bool secili;
  final VoidCallback onTap;

  const _TarifeSecimKarti({
    required this.baslik,
    required this.ucret,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: secili
              ? GumusTema.seftaliRengi(context)
              : GumusTema.kartRengi(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                secili ? GumusTema.turuncu : GumusTema.kenarlikRengi(context),
            width: secili ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                baslik,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
            ),
            Text(
              ucret,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: secili
                    ? GumusTema.turuncu
                    : GumusTema.metinAnaRengi(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OdemeYontemKarti extends StatelessWidget {
  final String baslik;
  final String altYazi;
  final IconData ikon;
  final bool secili;
  final VoidCallback onTap;

  const _OdemeYontemKarti({
    required this.baslik,
    required this.altYazi,
    required this.ikon,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: GumusTema.kartRengi(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                secili ? GumusTema.turuncu : GumusTema.kenarlikRengi(context),
            width: secili ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: GumusTema.seftaliRengi(context),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(ikon, color: GumusTema.turuncu),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baslik,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    altYazi,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: GumusTema.metinIkincilRengi(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              secili
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: secili
                  ? GumusTema.turuncu
                  : GumusTema.metinIkincilRengi(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// PNR koduna göre deterministik QR bilet deseni çizer.
class PnrQrCizici extends CustomPainter {
  final String pnr;

  const PnrQrCizici({required this.pnr});

  @override
  void paint(Canvas canvas, Size size) {
    const n = 15;
    final hucre = size.width / n;
    final boya = Paint()..color = const Color(0xFF1C1917);
    final turuncu = Paint()..color = GumusTema.turuncu;
    final seed = pnr.codeUnits.fold<int>(0, (t, c) => t * 19 + c);

    bool koseMi(int r, int c) =>
        (r < 4 && c < 4) || (r < 4 && c >= n - 4) || (r >= n - 4 && c < 4);

    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (koseMi(r, c)) {
          final kenar = r == 0 ||
              r == 3 ||
              r == n - 4 ||
              r == n - 1 ||
              c == 0 ||
              c == 3 ||
              c == n - 4 ||
              c == n - 1;
          final merkez = (r == 1 || r == 2 || r == n - 3 || r == n - 2) &&
              (c == 1 || c == 2 || c == n - 3 || c == n - 2);
          if (kenar || merkez) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(c * hucre, r * hucre, hucre * 0.9, hucre * 0.9),
                const Radius.circular(2),
              ),
              merkez ? turuncu : boya,
            );
          }
        } else if (((r * 13 + c * 7 + seed + r * c) % 5) < 2) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(c * hucre, r * hucre, hucre * 0.85, hucre * 0.85),
              const Radius.circular(2),
            ),
            boya,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant PnrQrCizici oldDelegate) =>
      oldDelegate.pnr != pnr;
}
