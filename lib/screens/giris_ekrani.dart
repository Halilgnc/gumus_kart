import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/hesap_servisi.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';
import 'ana_ekran.dart';
import 'sade_ana_ekran.dart';
import 'yonetici_ekrani.dart';

/// Giriş Yap, Kayıt Ol (Öğrenci / Tam / 65 Yaş+) ve Misafir Olarak Devam Et ekranı.
class GirisEkrani extends StatefulWidget {
  final bool kayitSekmesiAcik;

  const GirisEkrani({super.key, this.kayitSekmesiAcik = false});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  late bool _kayitModu;
  bool _sifreGizli = true;
  bool _kvkkOnay = false;
  bool _islemSuruyor = false;
  YolcuTipi _seciliYolcuTipi = YolcuTipi.ogrenci;
  String? _hataMesaji;

  final _epostaCtrl = TextEditingController();
  final _sifreCtrl = TextEditingController();
  final _adCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _okulCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _kayitModu = widget.kayitSekmesiAcik;
  }

  @override
  void dispose() {
    _epostaCtrl.dispose();
    _sifreCtrl.dispose();
    _adCtrl.dispose();
    _telCtrl.dispose();
    _okulCtrl.dispose();
    super.dispose();
  }

  void _yonlendir(UlasimProvider provider) {
    final Widget hedef = provider.yoneticiMi
        ? const YoneticiEkrani()
        : (provider.sadeModAktif ? const SadeAnaEkran() : const AnaEkran());
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => hedef),
      (_) => false,
    );
  }

  Future<void> _girisYap(UlasimProvider provider) async {
    setState(() {
      _hataMesaji = null;
      _islemSuruyor = true;
    });
    final hata = await provider.girisYap(
      eposta: _epostaCtrl.text,
      sifre: _sifreCtrl.text,
    );
    if (!mounted) return;
    setState(() => _islemSuruyor = false);
    if (hata != null) {
      setState(() => _hataMesaji = hata);
      return;
    }
    _yonlendir(provider);
  }

  Future<void> _demoGirisYap(UlasimProvider provider) async {
    _epostaCtrl.text = YerelHesapServisi.demoEposta;
    _sifreCtrl.text = YerelHesapServisi.demoSifre;
    await _girisYap(provider);
  }

  Future<void> _kayitOl(UlasimProvider provider) async {
    setState(() {
      _hataMesaji = null;
      _islemSuruyor = true;
    });
    final hata = await provider.kayitOl(
      ad: _adCtrl.text,
      eposta: _epostaCtrl.text,
      telefon: _telCtrl.text,
      sifre: _sifreCtrl.text,
      yolcuTipi: _seciliYolcuTipi,
      okul: _seciliYolcuTipi == YolcuTipi.ogrenci ? _okulCtrl.text : '',
      kvkkOnayli: _kvkkOnay,
    );
    if (!mounted) return;
    setState(() => _islemSuruyor = false);
    if (hata != null) {
      setState(() => _hataMesaji = hata);
      return;
    }
    _yonlendir(provider);
  }

  Future<void> _misafirGirisi(UlasimProvider provider) async {
    await provider.misafirGirisYap();
    if (!mounted) return;
    _yonlendir(provider);
  }

  Future<void> _yoneticiHizliGiris(UlasimProvider provider) async {
    setState(() {
      _hataMesaji = null;
      _islemSuruyor = true;
    });
    final hata = await provider.yoneticiGirisYap(
      eposta: UlasimProvider.adminEposta,
      sifre: UlasimProvider.adminSifre,
    );
    if (!mounted) return;
    setState(() => _islemSuruyor = false);
    if (hata != null) {
      setState(() => _hataMesaji = hata);
      return;
    }
    _yonlendir(provider);
  }

  void _kvkkMetniGoster() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          'KVKK Aydınlatma Metni',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: GumusTema.metinAnaRengi(ctx),
          ),
        ),
        content: Text(
          '29 Gümüş Kart uygulaması; kimlik doğrulama, şehir içi kart yönetimi, '
          'biniş/bilet geçmişi oluşturma ve kayıp kart/destek işlemlerini yürütmek '
          'amacıyla ad-soyad, e-posta, telefon ve yolcu tipi bilgilerinizi işler.\n\n'
          'Şifreniz ve 4 haneli transfer PIN\'iniz tek yönlü özetlenerek saklanır; '
          'Profil sekmesindeki "Hesabımı Sil" adımıyla tüm verilerinizi dilediğiniz '
          'zaman kalıcı olarak silebilirsiniz.',
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: GumusTema.metinIkincilRengi(ctx),
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: GumusTema.turuncu,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              setState(() => _kvkkOnay = true);
              Navigator.pop(ctx);
            },
            child: const Text('Okudum, Onaylıyorum'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<UlasimProvider>();
    final karanlik = GumusTema.karanlikMi(context);
    final turuncuVurgu =
        karanlik ? GumusTema.turuncuAcik : GumusTema.turuncuKoyu;

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
          children: [
            // Üst Marka Logosu
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: GumusTema.turuncu.withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/gumus_kart_logo.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '29 Gümüş Kart',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: GumusTema.metinAnaRengi(context),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Gümüşhane Şehir İçi & Bölgesel Ulaşım',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: GumusTema.metinIkincilRengi(context),
              ),
            ),
            const SizedBox(height: 22),

            // Giriş Yap | Kayıt Ol Seçici
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: GumusTema.kartRengi(context),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: GumusTema.kenarlikRengi(context)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _SekmeDugmesi(
                      etiket: 'Giriş Yap',
                      secili: !_kayitModu,
                      onTap: () => setState(() {
                        _kayitModu = false;
                        _hataMesaji = null;
                      }),
                    ),
                  ),
                  Expanded(
                    child: _SekmeDugmesi(
                      etiket: 'Kayıt Ol',
                      secili: _kayitModu,
                      onTap: () => setState(() {
                        _kayitModu = true;
                        _hataMesaji = null;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (_kayitModu) ...[
              TextField(
                controller: _adCtrl,
                textCapitalization: TextCapitalization.words,
                style: TextStyle(color: GumusTema.metinAnaRengi(context)),
                decoration: _dekor(
                  context,
                  'Ad Soyad',
                  Icons.person_outline_rounded,
                ),
              ),
              const SizedBox(height: 12),
            ],

            TextField(
              controller: _epostaCtrl,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(color: GumusTema.metinAnaRengi(context)),
              decoration: _dekor(
                context,
                'E-posta Adresi',
                Icons.mail_outline_rounded,
              ),
            ),
            const SizedBox(height: 12),

            if (_kayitModu) ...[
              TextField(
                controller: _telCtrl,
                keyboardType: TextInputType.phone,
                style: TextStyle(color: GumusTema.metinAnaRengi(context)),
                decoration: _dekor(
                  context,
                  'Telefon (+90 5XX ...)',
                  Icons.phone_outlined,
                ),
              ),
              const SizedBox(height: 12),
            ],

            TextField(
              controller: _sifreCtrl,
              obscureText: _sifreGizli,
              style: TextStyle(color: GumusTema.metinAnaRengi(context)),
              decoration: _dekor(
                context,
                'Şifre',
                Icons.lock_outline_rounded,
                suffix: IconButton(
                  onPressed: () => setState(() => _sifreGizli = !_sifreGizli),
                  icon: Icon(
                    _sifreGizli
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: GumusTema.metinIkincilRengi(context),
                  ),
                ),
              ),
            ),

            if (_kayitModu) ...[
              const SizedBox(height: 16),
              Text(
                'Yolcu Tipi Seçimi',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(context),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: YolcuTipi.values.map((tip) {
                  final secili = _seciliYolcuTipi == tip;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: tip == YolcuTipi.altmisBesUstu ? 0 : 8,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _seciliYolcuTipi = tip),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: secili
                                ? GumusTema.seftaliRengi(context)
                                : GumusTema.kartRengi(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: secili
                                  ? GumusTema.turuncu
                                  : GumusTema.kenarlikRengi(context),
                              width: secili ? 1.8 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                tip.ad,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: secili
                                      ? turuncuVurgu
                                      : GumusTema.metinAnaRengi(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tip == YolcuTipi.altmisBesUstu
                                    ? 'Ücretsiz · Sade'
                                    : tip.kisaTarife,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: GumusTema.metinIkincilRengi(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (_seciliYolcuTipi == YolcuTipi.ogrenci) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _okulCtrl,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(color: GumusTema.metinAnaRengi(context)),
                  decoration: _dekor(
                    context,
                    'Okul / Fakülte (isteğe bağlı)',
                    Icons.school_outlined,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: GumusTema.seftaliRengi(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: GumusTema.turuncu,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _seciliYolcuTipi == YolcuTipi.altmisBesUstu
                            ? '65 Yaş+ seçtiğinizde büyük yazılı kolay kullanım ekranı açılır; fiziksel kartınızı içeriden tanıtabilirsiniz.'
                            : 'Kayıt sonrası satış noktasından aldığınız fiziksel 29 Gümüş Kartınızı Cüzdan ekranından tanıtabilirsiniz.',
                        style: TextStyle(
                          fontSize: 12,
                          color: GumusTema.metinAnaRengi(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Checkbox(
                    value: _kvkkOnay,
                    activeColor: GumusTema.turuncu,
                    onChanged: (v) => setState(() => _kvkkOnay = v ?? false),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: _kvkkMetniGoster,
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 12.5,
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                          children: [
                            const TextSpan(text: 'KVKK '),
                            TextSpan(
                              text: 'Aydınlatma Metni',
                              style: TextStyle(
                                color: turuncuVurgu,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(
                              text: '\'ni okudum ve onaylıyorum.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (_hataMesaji != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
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

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: GumusBasmaEfekti(
                etkin: !_islemSuruyor,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: GumusTema.turuncu,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: _islemSuruyor
                      ? null
                      : () => _kayitModu
                          ? _kayitOl(provider)
                          : _girisYap(provider),
                  child: Text(
                    _kayitModu ? 'Ücretsiz Hesap Oluştur' : 'Giriş Yap',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),

            if (!_kayitModu) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed:
                    _islemSuruyor ? null : () => _demoGirisYap(provider),
                icon: Icon(Icons.flash_on_rounded, size: 18, color: turuncuVurgu),
                label: Text(
                  'Demo Hesapla Hızlı Gir (Elif)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: turuncuVurgu,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: Divider(color: GumusTema.kenarlikRengi(context))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'veya',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: GumusTema.metinIkincilRengi(context),
                    ),
                  ),
                ),
                Expanded(child: Divider(color: GumusTema.kenarlikRengi(context))),
              ],
            ),
            const SizedBox(height: 14),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: GumusBasmaEfekti(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: GumusTema.metinAnaRengi(context),
                    side: BorderSide(color: GumusTema.kenarlikRengi(context)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: () => _misafirGirisi(provider),
                  icon: const Icon(Icons.explore_outlined, size: 20),
                  label: const Text(
                    'Misafir Olarak Devam Et',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: GumusBasmaEfekti(
                etkin: !_islemSuruyor,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: turuncuVurgu,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed:
                      _islemSuruyor ? null : () => _yoneticiHizliGiris(provider),
                  icon:
                      const Icon(Icons.admin_panel_settings_outlined, size: 19),
                  label: const Text(
                    'Belediye Yönetici Girişi (Demo)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _dekor(
    BuildContext context,
    String etiket,
    IconData ikon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: etiket,
      prefixIcon: Icon(ikon, color: GumusTema.turuncu, size: 20),
      suffixIcon: suffix,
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

class _SekmeDugmesi extends StatelessWidget {
  final String etiket;
  final bool secili;
  final VoidCallback onTap;

  const _SekmeDugmesi({
    required this.etiket,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: secili ? GumusTema.turuncu : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          etiket,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: secili ? Colors.white : GumusTema.metinIkincilRengi(context),
          ),
        ),
      ),
    );
  }
}
