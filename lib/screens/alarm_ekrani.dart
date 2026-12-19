import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';

/// 1. Özellik: Durakta soğukta bekletmeyen Sefer Yaklaşma & İniş Durağı Alarmı.
class AlarmEkrani extends StatefulWidget {
  final String? baslangicDurakId;
  final String? baslangicHatId;

  const AlarmEkrani({
    super.key,
    this.baslangicDurakId,
    this.baslangicHatId,
  });

  @override
  State<AlarmEkrani> createState() => _AlarmEkraniState();
}

class _AlarmEkraniState extends State<AlarmEkrani> {
  void _yeniAlarmEkleSheet(BuildContext context) {
    final provider = context.read<UlasimProvider>();
    AlarmTipi seciliTip = AlarmTipi.seferYaklasma;
    String seciliDurakId = widget.baslangicDurakId ?? 'ataturk';
    List<Hat> gecenHatlar = provider.duraktanGecenHatlar(seciliDurakId);
    String seciliHatId = (widget.baslangicHatId != null &&
            gecenHatlar.any((h) => h.id == widget.baslangicHatId))
        ? widget.baslangicHatId!
        : gecenHatlar.first.id;
    int kacDkOnce = 5;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GumusTema.kartRengi(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final guncelGecenHatlar =
                provider.duraktanGecenHatlar(seciliDurakId);
            if (!guncelGecenHatlar.any((h) => h.id == seciliHatId)) {
              seciliHatId = guncelGecenHatlar.first.id;
            }
            final turuncuVurgu = GumusTema.karanlikMi(ctx)
                ? GumusTema.turuncuAcik
                : GumusTema.turuncuKoyu;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  22,
                  14,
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
                      'Yeni Akıllı Alarm Kur',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.metinAnaRengi(ctx),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Alarm türü seçici
                    Row(
                      children: [
                        Expanded(
                          child: _TipKarti(
                            ikon: Icons.notifications_active_outlined,
                            baslik: 'Sefer Yaklaşınca',
                            alt: 'Evden zamanında çık',
                            secili: seciliTip == AlarmTipi.seferYaklasma,
                            onTap: () => setModalState(() {
                              seciliTip = AlarmTipi.seferYaklasma;
                              kacDkOnce = 5;
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TipKarti(
                            ikon: Icons.where_to_vote_outlined,
                            baslik: 'İneceğim Durak',
                            alt: 'Durağı kaçırma',
                            secili: seciliTip == AlarmTipi.inisDuragi,
                            onTap: () => setModalState(() {
                              seciliTip = AlarmTipi.inisDuragi;
                              kacDkOnce = 3; // 300m
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Text(
                      seciliTip == AlarmTipi.seferYaklasma
                          ? 'Bineceğiniz durak'
                          : 'İneceğiniz durak',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.metinAnaRengi(ctx),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: seciliDurakId,
                      dropdownColor: GumusTema.kartRengi(ctx),
                      iconEnabledColor: GumusTema.metinIkincilRengi(ctx),
                      style: TextStyle(
                        color: GumusTema.metinAnaRengi(ctx),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: GumusTema.arkaPlanRengi(ctx),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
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
                      items: provider.duraklar
                          .map(
                            (d) => DropdownMenuItem(
                              value: d.id,
                              child: Text(
                                '${d.ad} (${d.kod})',
                                style: TextStyle(
                                  color: GumusTema.metinAnaRengi(ctx),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => seciliDurakId = v);
                      },
                    ),

                    if (seciliTip == AlarmTipi.seferYaklasma) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Takip edilecek hat',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: GumusTema.metinAnaRengi(ctx),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: guncelGecenHatlar.map((h) {
                          final aktif = h.id == seciliHatId;
                          return ChoiceChip(
                            label: Text('${h.kod} · ${h.ad}'),
                            selected: aktif,
                            selectedColor: GumusTema.turuncu,
                            backgroundColor: GumusTema.arkaPlanRengi(ctx),
                            checkmarkColor: Colors.white,
                            side: BorderSide(
                              color: aktif
                                  ? GumusTema.turuncu
                                  : GumusTema.kenarlikRengi(ctx),
                            ),
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: aktif
                                  ? Colors.white
                                  : GumusTema.metinAnaRengi(ctx),
                            ),
                            onSelected: (_) =>
                                setModalState(() => seciliHatId = h.id),
                          );
                        }).toList(),
                      ),
                    ],

                    const SizedBox(height: 14),
                    Text(
                      seciliTip == AlarmTipi.seferYaklasma
                          ? 'Kaç dakika kala haber verilsin?'
                          : 'Ne kadar yaklaşınca titreşsin?',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.metinAnaRengi(ctx),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [3, 5, 10].map((deger) {
                        final secili = kacDkOnce == deger;
                        final metin = seciliTip == AlarmTipi.seferYaklasma
                            ? '$deger dk önce'
                            : '${deger * 100} m kala';
                        return Expanded(
                          child: Padding(
                            padding:
                                EdgeInsets.only(right: deger == 10 ? 0 : 8),
                            child: GestureDetector(
                              onTap: () =>
                                  setModalState(() => kacDkOnce = deger),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: secili
                                      ? GumusTema.turuncu
                                      : GumusTema.seftaliRengi(ctx),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: secili
                                        ? GumusTema.turuncu
                                        : GumusTema.seftaliKenarRengi(ctx),
                                  ),
                                ),
                                child: Text(
                                  metin,
                                  style: TextStyle(
                                    fontSize: 13,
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

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: GumusTema.turuncu,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          provider.alarmEkle(
                            tip: seciliTip,
                            durakId: seciliDurakId,
                            hatId: seciliTip == AlarmTipi.seferYaklasma
                                ? seciliHatId
                                : null,
                            kacDkOnce: kacDkOnce,
                          );
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Akıllı alarm kuruldu!'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.alarm_add_rounded),
                        label: const Text(
                          'Alarmı Kaydet',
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
            );
          },
        );
      },
    );
  }

  void _bildirimSimuleEt(
    BuildContext context,
    SeferAlarmi alarm,
    UlasimProvider provider,
  ) {
    HapticFeedback.heavyImpact();
    final durak = provider.durakBul(alarm.durakId);
    final hat = alarm.hatId != null ? provider.hatBul(alarm.hatId!) : null;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GumusTema.kartRengi(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: GumusTema.seftaliRengi(ctx),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: GumusTema.turuncu,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                alarm.tip == AlarmTipi.seferYaklasma
                    ? 'Dolmuş Yaklaşıyor!'
                    : 'İniş Durağına Yaklaştınız!',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: GumusTema.metinAnaRengi(ctx),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          alarm.tip == AlarmTipi.seferYaklasma
              ? '${hat?.kod ?? ''} · ${hat?.ad ?? ''} aracı yaklaşık ${alarm.kacDkOnce} dakika içinde ${durak.ad} durağında olacak. Evden çıkabilirsiniz!'
              : '${durak.ad} durağına ${alarm.kacDkOnce * 100} metre kaldı. İniş için hazırlanabilirsiniz.',
          style: TextStyle(
            height: 1.4,
            color: GumusTema.metinIkincilRengi(ctx),
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: GumusTema.turuncu,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tamam'),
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

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: GumusTema.turuncu,
        foregroundColor: Colors.white,
        onPressed: () => _yeniAlarmEkleSheet(context),
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text(
          'Yeni Alarm Kur',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          GumusUstBaslik(
            ustYazi: 'SOĞUKTA BEKLEMEYİN',
            baslik: 'Durak & sefer alarmı',
            sagIkon: Icons.arrow_back_rounded,
            onSagTik: () => Navigator.pop(context),
          ),
          Expanded(
            child: ZamanlayiciYenileyici(
              builder: (context, simdi) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 96),
                  children: [
                    // Bilgilendirme kartı
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: GumusTema.seftaliKartRengi(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: GumusTema.seftaliKenarRengi(context),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.ac_unit_rounded,
                            color: GumusTema.turuncu,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Sefer yaklaştığında veya ineceğiniz durağa az kaldığında anında bildirim alın.',
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.35,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Kayıtlı alarmlarım',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: GumusTema.metinAnaRengi(context),
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (provider.alarmlar.isEmpty)
                      Container(
                        decoration: GumusTema.kartDekorasyonu(context),
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          'Henüz kurulu bir alarmınız yok.\nAlttaki "Yeni Alarm Kur" butonuyla ekleyebilirsiniz.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: GumusTema.metinIkincilRengi(context),
                          ),
                        ),
                      )
                    else
                      ...provider.alarmlar.map((alarm) {
                        final durak = provider.durakBul(alarm.durakId);
                        final hat = alarm.hatId != null
                            ? provider.hatBul(alarm.hatId!)
                            : null;

                        String altBilgi;
                        if (alarm.tip == AlarmTipi.seferYaklasma &&
                            hat != null) {
                          final gecisler = provider.durakHatGecisSaatleri(
                            hat,
                            durak.id,
                            simdi: simdi,
                          );
                          final gelecek = gecisler.firstWhere(
                            (t) => t.isAfter(simdi),
                            orElse: () => gecisler.first,
                          );
                          altBilgi =
                              'Sıradaki ${hat.kod}: ${saatNoktali(gelecek)} · ${alarm.kacDkOnce} dk önce uyarır';
                        } else {
                          altBilgi =
                              'İniş durağına ${alarm.kacDkOnce * 100} m kala titreşimle uyarır';
                        }

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            decoration: GumusTema.kartDekorasyonu(
                              context,
                              yaricap: 20,
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: alarm.aktif
                                            ? GumusTema.seftaliRengi(context)
                                            : GumusTema.arkaPlanRengi(context),
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      child: Icon(
                                        alarm.tip == AlarmTipi.seferYaklasma
                                            ? Icons.directions_bus_outlined
                                            : Icons.where_to_vote_outlined,
                                        color: alarm.aktif
                                            ? GumusTema.turuncu
                                            : GumusTema.metinSolukRengi(
                                                context,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            hat != null
                                                ? '${hat.kod} · ${durak.ad}'
                                                : '${durak.ad} (İniş Alarmı)',
                                            style: TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w700,
                                              color: GumusTema.metinAnaRengi(
                                                context,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            altBilgi,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color:
                                                  GumusTema.metinIkincilRengi(
                                                context,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Switch(
                                      value: alarm.aktif,
                                      activeTrackColor: GumusTema.turuncu,
                                      activeThumbColor: Colors.white,
                                      onChanged: (v) => provider
                                          .alarmDurumDegistir(alarm.id, v),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: turuncuVurgu,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () => _bildirimSimuleEt(
                                        context,
                                        alarm,
                                        provider,
                                      ),
                                      icon: const Icon(
                                        Icons.notifications_active_outlined,
                                        size: 17,
                                      ),
                                      label: const Text('Uyarıyı Test Et'),
                                    ),
                                    IconButton(
                                      tooltip: 'Alarmı sil',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          provider.alarmSil(alarm.id),
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: GumusTema.metinSolukRengi(
                                          context,
                                        ),
                                      ),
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
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TipKarti extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String alt;
  final bool secili;
  final VoidCallback onTap;

  const _TipKarti({
    required this.ikon,
    required this.baslik,
    required this.alt,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: secili
              ? GumusTema.seftaliRengi(context)
              : GumusTema.arkaPlanRengi(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                secili ? GumusTema.turuncu : GumusTema.kenarlikRengi(context),
            width: secili ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              ikon,
              color: secili
                  ? GumusTema.turuncu
                  : GumusTema.metinIkincilRengi(context),
              size: 22,
            ),
            const SizedBox(height: 8),
            Text(
              baslik,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: GumusTema.metinAnaRengi(context),
              ),
            ),
            Text(
              alt,
              style: TextStyle(
                fontSize: 11.5,
                color: GumusTema.metinIkincilRengi(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
