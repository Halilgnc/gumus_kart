import 'package:device_preview/device_preview.dart';
import 'package:device_preview/presets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/acilis_ekrani.dart';
import 'services/bildirim_servisi.dart';
import 'services/ulasim_provider.dart';
import 'theme/gumus_tema.dart';

void main() async {
  DevicePreview.enable(
    enabled: kIsWeb && !kReleaseMode,
    padding: const EdgeInsets.all(20),
  );
  await DevicePreview.maybeController?.applyPreset(
    DevicePresets.iPhone16Pro,
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  final provider = UlasimProvider();
  await provider.yukle();
  await BildirimServisi.izinIste();
  if (provider.bildirimlerAcik &&
      provider.dusukBakiyeMi &&
      provider.aktifKartOrNull != null) {
    final kart = provider.aktifKartOrNull!;
    await BildirimServisi.dusukBakiyeBildirimiGonder(
      kartAdi: kart.etiket,
      bakiye: kart.bakiye,
      tekBinisUcreti: provider.tekBinisUcreti,
    );
  }

  runApp(
    ChangeNotifierProvider.value(
      value: provider,
      child: const GumusKartApp(),
    ),
  );
}

class GumusKartApp extends StatelessWidget {
  const GumusKartApp({super.key});

  @override
  Widget build(BuildContext context) {
    final temaModu = context.watch<UlasimProvider>().temaModu;
    return MaterialApp(
      title: 'Gümüş Kart',
      debugShowCheckedModeBanner: false,
      theme: GumusTema.acikTema,
      darkTheme: GumusTema.koyuTema,
      themeMode: temaModu,
      home: const AcilisEkrani(),
    );
  }
}
