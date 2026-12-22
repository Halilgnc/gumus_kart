import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';

/// 60 saniyede bir yenilenen dinamik QR ile temassız biniş penceresi.
void qrBinisSheetGoster(BuildContext context) {
  final provider = context.read<UlasimProvider>();
  if (!provider.kartVarMi) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('QR biniş için önce bir Gümüş Kart ekleyin.'),
      ),
    );
    return;
  }
  if (provider.aktifKart.blokeMi) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Bu Gümüş Kart bloke edilmiştir. Biniş için Kart Merkezi ile iletişime geçin.',
        ),
      ),
    );
    return;
  }

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: GumusTema.kartRengi(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const _DinamikQrBinisSheet(),
  );
}

class _DinamikQrBinisSheet extends StatefulWidget {
  const _DinamikQrBinisSheet();

  @override
  State<_DinamikQrBinisSheet> createState() => _DinamikQrBinisSheetState();
}

class _DinamikQrBinisSheetState extends State<_DinamikQrBinisSheet> {
  final Random _rng = Random();
  Timer? _sayac;
  int _kalanSaniye = 60;
  late int _seed;
  late String _guvenlikKodu;
  late Hat _seciliHat;
  bool _kisaMesafe = false;

  @override
  void initState() {
    super.initState();
    _seciliHat = context.read<UlasimProvider>().hatlar.first;
    _yeniKodUret();
    _sayac = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_kalanSaniye <= 1) {
          _kalanSaniye = 60;
          _yeniKodUret();
        } else {
          _kalanSaniye--;
        }
      });
    });
  }

  void _yeniKodUret() {
    _seed = _rng.nextInt(999999) + 1;
    final parca = (_seed % 9000 + 1000).toString();
    _guvenlikKodu = 'GK-29-$parca';
  }

  @override
  void dispose() {
    _sayac?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final kart = provider.aktifKartOrNull;
    if (kart == null) return const SizedBox.shrink();

    final turuncuVurgu = GumusTema.karanlikMi(context)
        ? GumusTema.turuncuAcik
        : GumusTema.turuncuKoyu;
    final standartUcret = kart.ucretsizMi
        ? 0.0
        : (kart.ogrenciMi ? provider.ogrenciUcret : provider.tamUcret);
    final aktarmaKalanDk = provider.aktarmaKalanDakika();
    final aktarmaGecerli = provider.aktarmaGecerliMi(_seciliHat);
    final ayniHatEngel = provider.ayniHatAktarmaEngeliMi(_seciliHat);
    final seciliUcret = provider.qrBinisUcretiHesapla(
      _seciliHat,
      kisaMesafe: _kisaMesafe,
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: GumusTema.kenarlikRengi(context),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'QR ile Temassız Biniş',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: GumusTema.metinAnaRengi(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${kart.etiket} · Bakiye: ${tlFormatla(kart.bakiye)}',
              style: TextStyle(
                color: GumusTema.metinIkincilRengi(context),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Dinamik QR Alanı
            Container(
              width: 186,
              height: 186,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: GumusTema.seftaliKenarRengi(context),
                  width: 2,
                ),
              ),
              child: CustomPaint(painter: _DinamikQrCizici(seed: _seed)),
            ),
            const SizedBox(height: 12),

            // 60 sn geri sayım barı ve manuel yenileme
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _kalanSaniye / 60,
                          minHeight: 6,
                          backgroundColor: GumusTema.seftaliRengi(context),
                          color: _kalanSaniye <= 10
                              ? const Color(0xFFDC2626)
                              : GumusTema.turuncu,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$_kalanSaniye sn sonra yenilenir · Kod: $_guvenlikKodu',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Kodu yenile',
                  onPressed: () {
                    setState(() {
                      _kalanSaniye = 60;
                      _yeniKodUret();
                    });
                  },
                  icon: Icon(Icons.refresh_rounded, color: turuncuVurgu),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Hat Seçimi
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Biniş yapılacak hat',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: provider.hatlar.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final h = provider.hatlar[i];
                  final secili = h.id == _seciliHat.id;
                  return ChoiceChip(
                    label: Text(h.kod),
                    selected: secili,
                    selectedColor: GumusTema.turuncu,
                    backgroundColor: GumusTema.arkaPlanRengi(context),
                    showCheckmark: false,
                    side: BorderSide(
                      color: secili
                          ? GumusTema.turuncu
                          : GumusTema.kenarlikRengi(context),
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: secili
                          ? Colors.white
                          : GumusTema.metinAnaRengi(context),
                    ),
                    onSelected: (_) => setState(() => _seciliHat = h),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            if (kart.ucretsizMi)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: GumusTema.basari.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      color: GumusTema.basari,
                      size: 19,
                    ),
                    SizedBox(width: 8),
                    Text(
                      '65 Yaş+ Ücretsiz Şehir İçi Biniş (₺0,00)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.basari,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              if (aktarmaGecerli) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: GumusTema.basari.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: GumusTema.basari.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.swap_horiz_rounded,
                        color: GumusTema.basari,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '60 dk Aktarma İndirimi uygulandı · $aktarmaKalanDk dk kaldı (${provider.sonBinisHatKodu} → ${_seciliHat.kod})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: GumusTema.basari,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ] else if (ayniHatEngel) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFD97706).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFFB45309),
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Aynı hatta (${_seciliHat.kod}) aktarma uygulanmaz; indirim için farklı hat seçin.',
                          style: const TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (!aktarmaGecerli)
                // Standart / Kısa Mesafe Seçimi
                Row(
                  children: [
                    Expanded(
                      child: _TarifeSecenekKarti(
                        baslik: 'Standart Hat',
                        altYazi:
                            '${tlFormatla(standartUcret)} · ${kart.ogrenciMi ? 'Öğrenci' : 'Tam'}',
                        secili: !_kisaMesafe,
                        onTap: () => setState(() => _kisaMesafe = false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TarifeSecenekKarti(
                        baslik: 'Kısa Mesafe',
                        altYazi:
                            '${tlFormatla(provider.kisaMesafeUcret)} · ≤3 durak',
                        secili: _kisaMesafe,
                        onTap: () => setState(() => _kisaMesafe = true),
                      ),
                    ),
                  ],
                ),
            ],
            if (provider.cevrimdisiMi) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: GumusTema.seftaliRengi(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Çevrimdışı mod: Kalan QR biniş hakkınız ${provider.kalanCevrimdisiBinisHakki}/${UlasimProvider.maxCevrimdisiBinis}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: turuncuVurgu,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: GumusBasmaEfekti(
                basiliOlcek: 0.96,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: GumusTema.turuncu,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    final basarili = provider.qrBinisYap(
                      _seciliHat,
                      kisaMesafe:
                          !kart.ucretsizMi && !aktarmaGecerli && _kisaMesafe,
                    );
                    final oto = provider.sonOtomatikDolumTutariTuket();
                    final hataMesaji = provider.sonBinisHataMesajiTuket();
                    Navigator.pop(context);
                    final mesaj = basarili
                        ? (kart.ucretsizMi
                            ? '${_seciliHat.kod} hattında ücretsiz biniş başarılı! İyi yolculuklar.'
                            : '${_seciliHat.kod} hattında ${tlFormatla(seciliUcret)}${aktarmaGecerli ? ' (aktarma indirimli)' : ''} biniş başarılı!'
                                '${oto != null ? ' Otomatik dolum ile +${tlFormatla(oto)} yüklendi.' : ''}')
                        : (hataMesaji ??
                            'Yetersiz bakiye! Lütfen Gümüş Kart\'ınıza bakiye yükleyin.');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(mesaj)),
                    );
                  },
                  icon: const Icon(Icons.contactless_outlined),
                  label: Text(
                    kart.ucretsizMi
                        ? '${_seciliHat.kod} · Ücretsiz Binişi Simüle Et'
                        : '${_seciliHat.kod} · ${tlFormatla(seciliUcret)} Binişi Simüle Et',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarifeSecenekKarti extends StatelessWidget {
  final String baslik;
  final String altYazi;
  final bool secili;
  final VoidCallback onTap;

  const _TarifeSecenekKarti({
    required this.baslik,
    required this.altYazi,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GumusBasmaEfekti(
      basiliOlcek: 0.96,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: secili
                ? GumusTema.seftaliRengi(context)
                : GumusTema.arkaPlanRengi(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  secili ? GumusTema.turuncu : GumusTema.kenarlikRengi(context),
              width: secili ? 1.6 : 1,
            ),
          ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              baslik,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: GumusTema.metinAnaRengi(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              altYazi,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: secili
                    ? GumusTema.turuncu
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

class _DinamikQrCizici extends CustomPainter {
  final int seed;

  const _DinamikQrCizici({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    const n = 15;
    final hucre = size.width / n;
    final boya = Paint()..color = const Color(0xFF1C1917);
    final turuncuBoya = Paint()..color = GumusTema.turuncu;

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
              merkez ? turuncuBoya : boya,
            );
          }
        } else if (((r * 11 + c * 17 + seed + r * c * 3) % 5) < 2) {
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
  bool shouldRepaint(covariant _DinamikQrCizici oldDelegate) =>
      oldDelegate.seed != seed;
}
