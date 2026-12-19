import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'profil_ekrani.dart';

/// 5. Sekme (veya bağımsız sayfa): Gümüş Kart Destek, Hızlı İletişim, Bildirim Formu ve SSS Merkezi.
class GeriBildirimEkrani extends StatefulWidget {
  final bool sekmeModu;
  final VoidCallback? onGeriAnaSayfa;

  const GeriBildirimEkrani({
    super.key,
    this.sekmeModu = false,
    this.onGeriAnaSayfa,
  });

  @override
  State<GeriBildirimEkrani> createState() => _GeriBildirimEkraniState();
}

class _GeriBildirimEkraniState extends State<GeriBildirimEkrani> {
  static const _kategoriler = [
    'Sefer Saati',
    'Durak Talebi',
    'Kayıp Eşya',
    'Kart / Bakiye',
    'Öneri / Teşekkür',
  ];

  static const _sssListesi = [
    (
      'Öğrenci vizesi nasıl yenilenir?',
      'Profilim ekranındaki "Öğrenci Vizesini Yenile" butonuna dokunarak YÖKSİS / MEB doğrulamasıyla vizenizi anında 1 yıl uzatabilir veya Belediye Gümüş Kart Başvuru Merkezi\'nden işlem yapabilirsiniz.',
    ),
    (
      'QR biniş nasıl kullanılır?',
      'Cüzdan sekmesindeki "QR ile Bin" butonuna dokunarak oluşturulan karekodu otobüs ve dolmuşlardaki validatör okuyucusuna yaklaştırmanız yeterlidir.',
    ),
    (
      'Karta bakiye ne zaman yansır?',
      'Online yüklemeler dijital cüzdanınıza ve QR binişlerinize anında yansır. Fiziksel Gümüş Kart\'ınıza ise araç validatörüne ilk okutmada otomatik olarak tanımlanır.',
    ),
    (
      'Kayıp Gümüş Kart bakiyesi aktarılır mı?',
      'Evet. Kişiselleştirilmiş kartınızı kaybettiğinizde Alo 153 Beyaz Masa veya yukarıdaki "Kayıp Eşya & Kart İptali" bildirimi ile kartınızı kapattırıp mevcut bakiyenizi yeni kartınıza aktarabilirsiniz.',
    ),
  ];

  String _seciliKategori = _kategoriler.first;
  String _seciliHat = 'H1';
  final TextEditingController _mesajCtrl = TextEditingController();
  final FocusNode _mesajOdak = FocusNode();
  final GlobalKey _formAnahtari = GlobalKey();

  @override
  void dispose() {
    _mesajCtrl.dispose();
    _mesajOdak.dispose();
    super.dispose();
  }

  void _numaraKopyala(String baslik, String numara) {
    Clipboard.setData(ClipboardData(text: numara));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$baslik ($numara) panoya kopyalandı.'),
      ),
    );
  }

  void _kayipEsyaHizliDoldur() {
    setState(() {
      _seciliKategori = 'Kayıp Eşya';
      if (_mesajCtrl.text.trim().isEmpty) {
        _mesajCtrl.text =
            'Araçta eşyamı unuttum / Gümüş Kart kayıp bildirimi (Kart veya eşya detayı, saat): ';
        _mesajCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: _mesajCtrl.text.length),
        );
      }
    });
    final formCtx = _formAnahtari.currentContext;
    if (formCtx != null) {
      Scrollable.ensureVisible(
        formCtx,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
    _mesajOdak.requestFocus();
  }

  void _gonder(UlasimProvider provider) {
    final metin = _mesajCtrl.text.trim();
    if (metin.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen talep veya mesajınızı yazın.')),
      );
      return;
    }
    provider.geriBildirimEkle(
      kategori: _seciliKategori,
      hatKodu: _seciliHat,
      mesaj: metin,
    );
    _mesajCtrl.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Bildiriminiz Gümüşhane Belediyesi Ulaşım Hizmetleri\'ne iletildi!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: Column(
        children: [
          GumusUstBaslik(
            ustYazi: 'YARDIM & İLETİŞİM',
            baslik: 'Destek',
            sagIkon: widget.sekmeModu
                ? Icons.person_outline_rounded
                : Icons.arrow_back_rounded,
            onSagTik: widget.sekmeModu
                ? () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfilEkrani()),
                    )
                : () => Navigator.pop(context),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                // 1. Hızlı İletişim Kartları
                Text(
                  'Hızlı iletişim',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _HizliIletisimKarti(
                        ikon: Icons.support_agent_rounded,
                        baslik: 'Alo 153 Beyaz Masa',
                        altBaslik: 'Gümüşhane Belediyesi · 7/24',
                        onTap: () =>
                            _numaraKopyala('Alo 153 Beyaz Masa', '153'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _HizliIletisimKarti(
                        ikon: Icons.phone_in_talk_outlined,
                        baslik: 'Gümüş Kart Danışma',
                        altBaslik: '0456 213 15 50',
                        onTap: () => _numaraKopyala(
                          'Gümüş Kart Danışma',
                          '0456 213 15 50',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: GumusTema.seftaliKartRengi(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: GumusTema.seftaliKenarRengi(context),
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: _kayipEsyaHizliDoldur,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: GumusTema.turuncu.withValues(
                                  alpha: karanlik ? 0.22 : 0.14,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.luggage_outlined,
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
                                    'Kayıp Eşya & Kart İptali',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: GumusTema.metinAnaRengi(context),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Unutulan eşya veya kayıp kart için hızlı form doldur',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color:
                                          GumusTema.metinIkincilRengi(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: karanlik
                                  ? GumusTema.turuncu
                                  : GumusTema.turuncuKoyu,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // 2. Talep, Öneri & Kayıp Eşya Bildirimi Formu
                Text(
                  'Talep, öneri ve kayıp eşya bildirimi',
                  key: _formAnahtari,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 22),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Konu seçin',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _kategoriler.map((k) {
                          final secili = k == _seciliKategori;
                          return GestureDetector(
                            onTap: () => setState(() => _seciliKategori = k),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? GumusTema.turuncu
                                    : GumusTema.seftaliRengi(context),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: secili
                                      ? GumusTema.turuncu
                                      : GumusTema.seftaliKenarRengi(context),
                                ),
                              ),
                              child: Text(
                                k,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: secili
                                      ? Colors.white
                                      : (karanlik
                                            ? GumusTema.turuncu
                                            : GumusTema.turuncuKoyu),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'İlgili hat',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: provider.hatlar.map((h) {
                          final secili = h.kod == _seciliHat;
                          return GestureDetector(
                            onTap: () => setState(() => _seciliHat = h.kod),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: secili
                                    ? GumusTema.turuncu
                                    : GumusTema.arkaPlanRengi(context),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: secili
                                      ? GumusTema.turuncu
                                      : GumusTema.kenarlikRengi(context),
                                ),
                              ),
                              child: Text(
                                h.kod,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: secili
                                      ? Colors.white
                                      : GumusTema.metinAnaRengi(context),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Mesajınız',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _mesajCtrl,
                        focusNode: _mesajOdak,
                        maxLines: 4,
                        style: TextStyle(
                          fontSize: 14,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Sefer saatleri, duraklar, kayıp eşya veya kartlarla ilgili talebinizi yazın...',
                          hintStyle: TextStyle(
                            color: GumusTema.metinSolukRengi(context),
                            fontSize: 13.5,
                          ),
                          filled: true,
                          fillColor: GumusTema.arkaPlanRengi(context),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: GumusTema.kenarlikRengi(context),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: GumusTema.kenarlikRengi(context),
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
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: GumusTema.turuncu,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => _gonder(provider),
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: const Text(
                            'Bildirimi Gönder',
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

                // Gönderilen bildirimler listesi
                if (provider.geriBildirimler.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Gönderdiğiniz bildirimler',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: GumusTema.metinAnaRengi(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...provider.geriBildirimler.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        decoration:
                            GumusTema.kartDekorasyonu(context, yaricap: 16),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: GumusTema.seftaliRengi(context),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${g.hatKodu} · ${g.kategori}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: karanlik
                                          ? GumusTema.turuncu
                                          : GumusTema.turuncuKoyu,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  saatNoktali(g.tarih),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: GumusTema.metinSolukRengi(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              g.mesaj,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.35,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // 3. Sıkça Sorulan Sorular (SSS)
                Text(
                  'Sıkça sorulan sorular',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      dividerColor: Colors.transparent,
                    ),
                    child: Column(
                      children: List.generate(_sssListesi.length, (i) {
                        final oge = _sssListesi[i];
                        return Column(
                          children: [
                            if (i > 0)
                              Divider(
                                height: 1,
                                color: GumusTema.ayiriciRengi(context),
                              ),
                            ExpansionTile(
                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 2,
                              ),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                16,
                              ),
                              iconColor: GumusTema.turuncu,
                              collapsedIconColor:
                                  GumusTema.metinSolukRengi(context),
                              title: Text(
                                oge.$1,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: GumusTema.metinAnaRengi(context),
                                ),
                              ),
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    oge.$2,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.45,
                                      color:
                                          GumusTema.metinIkincilRengi(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HizliIletisimKarti extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String altBaslik;
  final VoidCallback onTap;

  const _HizliIletisimKarti({
    required this.ikon,
    required this.baslik,
    required this.altBaslik,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: GumusTema.kartDekorasyonu(context, yaricap: 18),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: GumusTema.seftaliRengi(context),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(ikon, color: GumusTema.turuncu, size: 20),
                ),
                const SizedBox(height: 12),
                Text(
                  baslik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: GumusTema.metinAnaRengi(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  altBaslik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: GumusTema.metinIkincilRengi(context),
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
