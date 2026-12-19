import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/ulasim_provider.dart';
import '../theme/gumus_tema.dart';
import '../widgets/ortak.dart';

class DuyurularEkrani extends StatelessWidget {
  const DuyurularEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final duyurular = context.watch<UlasimProvider>().duyurular;

    return Scaffold(
      backgroundColor: GumusTema.arkaPlanRengi(context),
      body: Column(
        children: [
          GumusUstBaslik(
            ustYazi: 'BİLDİRİMLER',
            baslik: 'Duyurular',
            sagIkon: Icons.arrow_back_rounded,
            onSagTik: () => Navigator.pop(context),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: duyurular.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final d = duyurular[i];
                return Container(
                  decoration: GumusTema.kartDekorasyonu(context, yaricap: 20),
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: GumusTema.seftaliRengi(context),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          d.onemli
                              ? Icons.campaign_outlined
                              : Icons.info_outline_rounded,
                          color: GumusTema.turuncu,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.baslik,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: GumusTema.metinAnaRengi(context),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              d.icerik,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: GumusTema.metinIkincilRengi(context),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              d.tarihEtiketi,
                              style: TextStyle(
                                fontSize: 12,
                                color: GumusTema.metinSolukRengi(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
