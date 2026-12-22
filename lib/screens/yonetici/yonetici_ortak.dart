import 'package:flutter/material.dart';

import '../../theme/gumus_tema.dart';
import '../../widgets/ortak.dart';

/// Yönetici formlarında kullanılan hazır renk paleti.
const List<Color> yoneticiRenkPaleti = [
  Color(0xFFE8521A),
  Color(0xFF0F766E),
  Color(0xFF0284C7),
  Color(0xFF2563EB),
  Color(0xFF7C3AED),
  Color(0xFFD97706),
  Color(0xFF16A34A),
  Color(0xFFDC2626),
];

/// `HH:mm` saat formatını doğrular.
bool saatFormatiGecerliMi(String saat) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(saat.trim());
  if (m == null) return false;
  final h = int.parse(m.group(1)!);
  final dk = int.parse(m.group(2)!);
  return h >= 0 && h < 24 && dk >= 0 && dk < 60;
}

/// Yönetici sekmesi üstünde kullanılan yumuşak geçişli alt sekme çubuğu.
class YoneticiAltSekmeBar extends StatelessWidget {
  final List<String> basliklar;
  final int seciliIndex;
  final ValueChanged<int> onDegisti;
  final Map<int, int> rozetler;

  const YoneticiAltSekmeBar({
    super.key,
    required this.basliklar,
    required this.seciliIndex,
    required this.onDegisti,
    this.rozetler = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: GumusTema.ayiriciRengi(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GumusTema.kenarlikRengi(context)),
      ),
      child: Row(
        children: List.generate(basliklar.length, (i) {
          final secili = i == seciliIndex;
          final rozet = rozetler[i] ?? 0;
          return Expanded(
            child: GumusBasmaEfekti(
              basiliOlcek: 0.96,
              opaklikEfekti: false,
              onTap: () => onDegisti(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                decoration: BoxDecoration(
                  color: secili
                      ? GumusTema.kartRengi(context)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: secili
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: GumusTema.karanlikMi(context) ? 0.25 : 0.06,
                            ),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        basliklar[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: secili ? FontWeight.w700 : FontWeight.w600,
                          color: secili
                              ? GumusTema.turuncu
                              : GumusTema.metinIkincilRengi(context),
                        ),
                      ),
                    ),
                    if (rozet > 0) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: GumusTema.turuncu,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '$rozet',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Durum veya kategori etiketi gösteren küçük renkli rozet.
class YoneticiDurumRozeti extends StatelessWidget {
  final String metin;
  final Color renk;

  const YoneticiDurumRozeti({
    super.key,
    required this.metin,
    required this.renk,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: renk.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        metin,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: renk,
        ),
      ),
    );
  }
}

/// Yönetici özet ekranındaki KPI bilgi kartı.
class YoneticiKpiKarti extends StatelessWidget {
  final String baslik;
  final String deger;
  final String altYazi;
  final IconData ikon;
  final Color renk;

  const YoneticiKpiKarti({
    super.key,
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
              Expanded(
                child: Text(
                  baslik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w600,
                    color: GumusTema.metinIkincilRengi(context),
                  ),
                ),
              ),
              Icon(ikon, color: renk, size: 19),
            ],
          ),
          Text(
            deger,
            style: TextStyle(
              fontSize: 20.5,
              fontWeight: FontWeight.w800,
              color: GumusTema.metinAnaRengi(context),
            ),
          ),
          Text(
            altYazi,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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

/// Özet ekranındaki hızlı erişim yönetim modülü kartı.
class YoneticiHizliModulKarti extends StatelessWidget {
  final String baslik;
  final String altYazi;
  final IconData ikon;
  final Color renk;
  final int? rozet;
  final VoidCallback onTap;

  const YoneticiHizliModulKarti({
    super.key,
    required this.baslik,
    required this.altYazi,
    required this.ikon,
    required this.renk,
    this.rozet,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GumusBasmaEfekti(
      basiliOlcek: 0.96,
      opaklikEfekti: false,
      onTap: onTap,
      child: Container(
        decoration: GumusTema.kartDekorasyonu(context, yaricap: 16),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: renk.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(ikon, color: renk, size: 19),
                ),
                const Spacer(),
                if (rozet != null && rozet! > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: GumusTema.turuncu,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$rozet',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: GumusTema.metinSolukRengi(context),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              baslik,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: GumusTema.metinAnaRengi(context),
              ),
            ),
            Text(
              altYazi,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: GumusTema.metinIkincilRengi(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Klavye ve tema uyumlu standart yönetici modal bottom sheet açıcısı.
Future<T?> yoneticiSheetAc<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: GumusTema.kartRengi(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: builder(ctx),
    ),
  );
}

/// Bottom sheet tutamağı ve başlık satırı.
class YoneticiSheetBaslik extends StatelessWidget {
  final String baslik;
  final String? altBaslik;

  const YoneticiSheetBaslik({
    super.key,
    required this.baslik,
    this.altBaslik,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: GumusTema.kenarlikRengi(context),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        Text(
          baslik,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: GumusTema.metinAnaRengi(context),
          ),
        ),
        if (altBaslik != null) ...[
          const SizedBox(height: 3),
          Text(
            altBaslik!,
            style: TextStyle(
              fontSize: 12.5,
              color: GumusTema.metinIkincilRengi(context),
            ),
          ),
        ],
        const SizedBox(height: 14),
      ],
    );
  }
}
