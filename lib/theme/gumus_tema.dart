import 'package:flutter/material.dart';

/// 29 Gümüş Kart tasarım sisteminin renkleri, gölgeleri ve kart stilleri.
class GumusTema {
  // Ana marka renkleri (tasarımdaki sıcak Gümüş Kart turuncusu)
  static const Color turuncu = Color(0xFFE8521A);
  static const Color turuncuKoyu = Color(0xFFD64410);
  static const Color turuncuAcik = Color(0xFFF26732);

  // Yumuşak şeftali/krem vurgu zeminleri
  static const Color seftali = Color(0xFFFDF0EA);
  static const Color seftaliKart = Color(0xFFFDEEE6);
  static const Color seftaliKenar = Color(0xFFF8DDD0);

  // Nötr yüzey ve metin renkleri
  static const Color arkaPlan = Color(0xFFFAF9F7);
  static const Color kartBeyaz = Color(0xFFFFFFFF);
  static const Color kenarlik = Color(0xFFECE8E3);
  static const Color ayirici = Color(0xFFF1EEEA);

  static const Color metinAna = Color(0xFF1C1917);
  static const Color metinIkincil = Color(0xFF78716C);
  static const Color metinSoluk = Color(0xFFA8A29E);

  static const Color basari = Color(0xFF16A34A);

  static const LinearGradient turuncuGecis = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEF5B23), Color(0xFFE04812)],
  );

  static BoxDecoration beyazKart({double yaricap = 20}) => BoxDecoration(
        color: kartBeyaz,
        borderRadius: BorderRadius.circular(yaricap),
        border: Border.all(color: kenarlik, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1C1917).withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );

  // ---------------------------------------------------------------------------
  // Karanlık / Açık Mod Duyarlı Yardımcılar
  // ---------------------------------------------------------------------------

  static bool karanlikMi(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color arkaPlanRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFF121110) : arkaPlan;

  static Color kartRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFF1C1A18) : kartBeyaz;

  static Color kenarlikRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFF2E2A27) : kenarlik;

  static Color ayiriciRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFF272421) : ayirici;

  static Color metinAnaRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFFF5F3F0) : metinAna;

  static Color metinIkincilRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFFA8A29E) : metinIkincil;

  static Color metinSolukRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFF78716C) : metinSoluk;

  static Color seftaliRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFF2D1C15) : seftali;

  static Color seftaliKartRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFF261812) : seftaliKart;

  static Color seftaliKenarRengi(BuildContext context) =>
      karanlikMi(context) ? const Color(0xFF4A281B) : seftaliKenar;

  static BoxDecoration kartDekorasyonu(
    BuildContext context, {
    double yaricap = 20,
  }) {
    final karanlik = karanlikMi(context);
    return BoxDecoration(
      color: kartRengi(context),
      borderRadius: BorderRadius.circular(yaricap),
      border: Border.all(color: kenarlikRengi(context), width: 1),
      boxShadow: [
        BoxShadow(
          color: karanlik
              ? Colors.black.withValues(alpha: 0.24)
              : const Color(0xFF1C1917).withValues(alpha: 0.025),
          blurRadius: karanlik ? 14 : 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static const PageTransitionsTheme _sayfaGecisTemasi = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: _GumusSayfaGecisi(),
      TargetPlatform.iOS: _GumusSayfaGecisi(),
      TargetPlatform.macOS: _GumusSayfaGecisi(),
      TargetPlatform.windows: _GumusSayfaGecisi(),
      TargetPlatform.linux: _GumusSayfaGecisi(),
    },
  );

  static ButtonStyle _ortakButonEfekti(Color dalgaRengi) => ButtonStyle(
        animationDuration: const Duration(milliseconds: 120),
        splashFactory: InkRipple.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return dalgaRengi.withValues(alpha: 0.16);
          }
          if (states.contains(WidgetState.hovered)) {
            return dalgaRengi.withValues(alpha: 0.06);
          }
          return null;
        }),
      );

  static ThemeData get acikTema {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: arkaPlan,
      colorScheme: ColorScheme.fromSeed(
        seedColor: turuncu,
        brightness: Brightness.light,
        primary: turuncu,
        surface: kartBeyaz,
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: metinAna,
        displayColor: metinAna,
      ),
      cardTheme: const CardThemeData(
        color: kartBeyaz,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: kartBeyaz,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: kartBeyaz,
        modalBackgroundColor: kartBeyaz,
        surfaceTintColor: Colors.transparent,
      ),
      pageTransitionsTheme: _sayfaGecisTemasi,
      filledButtonTheme: FilledButtonThemeData(
        style: _ortakButonEfekti(Colors.white),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _ortakButonEfekti(turuncu),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _ortakButonEfekti(turuncu),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: _ortakButonEfekti(turuncu),
      ),
      dividerColor: ayirici,
      splashFactory: InkRipple.splashFactory,
    );
  }

  static ThemeData get koyuTema {
    const koyuArkaPlan = Color(0xFF121110);
    const koyuKart = Color(0xFF1C1A18);
    const koyuKenarlik = Color(0xFF2E2A27);
    const koyuAyirici = Color(0xFF2A2623);
    const koyuMetin = Color(0xFFF5F3F0);

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: koyuArkaPlan,
      colorScheme: ColorScheme.fromSeed(
        seedColor: turuncu,
        brightness: Brightness.dark,
        primary: turuncu,
        surface: koyuKart,
        onSurface: koyuMetin,
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: koyuMetin,
        displayColor: koyuMetin,
      ),
      cardColor: koyuKart,
      cardTheme: const CardThemeData(
        color: koyuKart,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: koyuKart,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: koyuKart,
        modalBackgroundColor: koyuKart,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF24211E),
        hintStyle: const TextStyle(color: Color(0xFF78716C)),
        labelStyle: const TextStyle(color: Color(0xFFA8A29E)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: koyuKenarlik),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: koyuKenarlik),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: turuncu, width: 1.5),
        ),
      ),
      pageTransitionsTheme: _sayfaGecisTemasi,
      filledButtonTheme: FilledButtonThemeData(
        style: _ortakButonEfekti(Colors.white),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _ortakButonEfekti(turuncuAcik),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _ortakButonEfekti(turuncuAcik),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: _ortakButonEfekti(turuncuAcik),
      ),
      dividerColor: koyuAyirici,
      splashFactory: InkRipple.splashFactory,
    );
  }
}

/// Yaylanma olmadan yumuşak kayma + solma sağlayan sayfa geçiş animasyonu.
class _GumusSayfaGecisi extends PageTransitionsBuilder {
  const _GumusSayfaGecisi();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final egri = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: egri,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.05, 0),
          end: Offset.zero,
        ).animate(egri),
        child: child,
      ),
    );
  }
}
