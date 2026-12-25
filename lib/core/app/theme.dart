// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/fader_shapes.dart';
import '../ui/key_click_splash.dart';
import '../ui/keys.dart';
import '../ui/latch_indicator.dart';
import '../ui/stamp_colors.dart';

/// The fonts of the "paper and keys" look, all OFL licensed.
abstract final class AppFonts {
  /// Headings and big numbers.
  static const sign = 'Chango';

  /// Everything else.
  static const body = 'B612 Mono';

  /// Numbers on the small lit displays.
  static const readout = 'VT323';

  /// The licence that has to travel with each font.
  static const licenses = {
    sign: 'assets/fonts/OFL-chango.txt',
    body: 'assets/fonts/OFL-b612mono.txt',
    readout: 'assets/fonts/OFL-vt323.txt',
  };
}

/// Switchly's visual language, adapted from QR Stamp: paper pages with a fine grain, mechanical
/// keys that travel when pressed, red lamps, rocker switches, faders, green lit displays, B612 Mono
/// text and Chango headings. Light is QR Stamp's paper; dark is the same deck in soot.
abstract final class AppTheme {
  static const fontFamily = AppFonts.body;

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final c = dark ? StampColors.dark : StampColors.light;

    final scheme = dark
        ? ColorScheme(
            brightness: Brightness.dark,
            primary: const Color(0xFFFF6A52),
            onPrimary: const Color(0xFF1C0A07),
            primaryContainer: const Color(0xFF4A1C15),
            onPrimaryContainer: const Color(0xFFFFDAD3),
            secondary: const Color(0xFFC9C3BA),
            onSecondary: c.soot,
            secondaryContainer: c.field,
            onSecondaryContainer: c.ink,
            tertiary: c.good,
            onTertiary: const Color(0xFF04210F),
            error: c.bad,
            onError: const Color(0xFF2B0B0B),
            errorContainer: const Color(0xFF4A1A17),
            onErrorContainer: const Color(0xFFFFDAD6),
            surface: c.page,
            onSurface: c.ink,
            onSurfaceVariant: c.muted,
            surfaceContainerLowest: const Color(0xFF0F0C0F),
            surfaceContainerLow: c.surface,
            surfaceContainer: c.field,
            surfaceContainerHigh: const Color(0xFF332D31),
            surfaceContainerHighest: const Color(0xFF3D363B),
            outline: c.lineStrong,
            outlineVariant: c.line,
            inverseSurface: c.ink,
            onInverseSurface: c.page,
            inversePrimary: c.tomato,
            shadow: Colors.black,
            scrim: Colors.black,
          )
        : ColorScheme(
            brightness: Brightness.light,
            primary: c.tomato,
            onPrimary: c.surface,
            primaryContainer: const Color(0xFFF8DED9),
            onPrimaryContainer: c.tomatoEdge,
            secondary: c.soot,
            onSecondary: c.surface,
            secondaryContainer: c.field,
            onSecondaryContainer: c.ink,
            tertiary: c.good,
            onTertiary: c.surface,
            error: c.bad,
            onError: c.surface,
            errorContainer: const Color(0xFFF7DAD7),
            onErrorContainer: const Color(0xFF7A1712),
            surface: c.page,
            onSurface: c.ink,
            onSurfaceVariant: c.muted,
            surfaceContainerLowest: Colors.white,
            surfaceContainerLow: c.surface,
            surfaceContainer: c.field,
            surfaceContainerHigh: const Color(0xFFE3E0D9),
            surfaceContainerHighest: c.line,
            outline: c.lineStrong,
            outlineVariant: c.line,
            inverseSurface: c.soot,
            onInverseSurface: c.page,
            inversePrimary: const Color(0xFFFF7D5C),
            shadow: Colors.black,
            scrim: Colors.black,
          );

    const body = TextStyle(fontFamily: AppFonts.body, height: 1.45, letterSpacing: 0);
    const sign = TextStyle(fontFamily: AppFonts.sign, height: 1.15, letterSpacing: 0);
    final bold = body.copyWith(fontWeight: FontWeight.w700);
    final text = TextTheme(
      displayLarge: sign.copyWith(fontSize: 40, height: 1.1),
      displayMedium: sign.copyWith(fontSize: 34, height: 1.1),
      displaySmall: sign.copyWith(fontSize: 28, height: 1.1),
      headlineLarge: sign.copyWith(fontSize: 25),
      headlineMedium: sign.copyWith(fontSize: 22),
      headlineSmall: sign.copyWith(fontSize: 19),
      titleLarge: sign.copyWith(fontSize: 17, height: 1.2),
      titleMedium: bold.copyWith(fontSize: 14, height: 1.3),
      titleSmall: bold.copyWith(fontSize: 12.5, height: 1.3),
      bodyLarge: body.copyWith(fontSize: 14),
      bodyMedium: body.copyWith(fontSize: 12.5),
      bodySmall: body.copyWith(fontSize: 11.5, height: 1.4),
      labelLarge: bold.copyWith(fontSize: 12.5, height: 1.2),
      labelMedium: bold.copyWith(fontSize: 11.5, height: 1.2),
      labelSmall: bold.copyWith(fontSize: 10.5, height: 1.2, letterSpacing: 0.2),
    ).apply(bodyColor: c.ink, displayColor: c.ink);

    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      fontFamily: AppFonts.body,
      colorScheme: scheme,
    );

    final ink = c.ink;
    const keyPadding = EdgeInsets.symmetric(horizontal: 16);
    final keyStyle = ButtonStyle(
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      side: const WidgetStatePropertyAll(BorderSide.none),
      shape: const WidgetStatePropertyAll(KeyShape()),
      padding: const WidgetStatePropertyAll(keyPadding),
      minimumSize: const WidgetStatePropertyAll(Size(48, 42)),
      iconSize: const WidgetStatePropertyAll(18),
      textStyle: WidgetStatePropertyAll(text.labelLarge),
      animationDuration: const Duration(milliseconds: 70),
      splashFactory: const KeyClickSplashFactory(),
    );
    final plainForeground = WidgetStateProperty.resolveWith<Color>(
      (states) => states.contains(WidgetState.disabled) ? c.keyTextOff : c.keyText,
    );

    final hairline = BorderSide(color: c.line);
    OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );

    return base.copyWith(
      extensions: [c],
      textTheme: text,
      primaryTextTheme: text.apply(bodyColor: scheme.onPrimary, displayColor: scheme.onPrimary),
      scaffoldBackgroundColor: c.page,
      canvasColor: c.page,
      splashFactory: const KeyClickSplashFactory(),
      splashColor: ink.withValues(alpha: 0.07),
      highlightColor: ink.withValues(alpha: 0.04),
      hoverColor: ink.withValues(alpha: 0.03),
      focusColor: c.focus.withValues(alpha: 0.12),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: ink, size: 24),
      appBarTheme: AppBarTheme(
        backgroundColor: c.page,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        toolbarHeight: 60,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: ink, size: 24),
        actionsIconTheme: IconThemeData(color: ink, size: 24),
        shape: Border(bottom: hairline),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: c.page,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: hairline),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: text.titleMedium?.copyWith(fontSize: 13.5),
        subtitleTextStyle: text.bodySmall?.copyWith(color: c.muted),
        leadingAndTrailingTextStyle: text.labelMedium?.copyWith(color: c.muted),
        iconColor: c.muted,
        textColor: ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: keyStyle.copyWith(
          backgroundBuilder: keyButtonBuilder(c, KeyKind.filled, scheme: scheme),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: keyStyle.copyWith(
          foregroundColor: plainForeground,
          backgroundBuilder: keyButtonBuilder(c, KeyKind.plain, scheme: scheme),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: keyStyle.copyWith(
          foregroundColor: plainForeground,
          backgroundBuilder: keyButtonBuilder(c, KeyKind.plain, scheme: scheme),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
          splashFactory: const KeyClickSplashFactory(),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(splashFactory: const KeyClickSplashFactory()),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        backgroundColor: c.tomato,
        foregroundColor: Colors.white,
        splashColor: Colors.white.withValues(alpha: 0.18),
        shape: KeyCapBorder(edge: c.tomatoEdge, shine: const Color(0x59FFFFFF), radius: 12),
        extendedTextStyle: text.labelLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 66,
        elevation: 0,
        backgroundColor: c.page,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        indicatorShape: LatchIndicatorBorder(c),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelSmall?.copyWith(
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? ink : c.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(size: 20, color: selected ? c.keyText : c.muted);
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return c.keyLampOff;
          return states.contains(WidgetState.selected) ? Colors.white : c.keyTop;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.tomato;
          return c.soot;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return c.keyLampOff;
          return states.contains(WidgetState.selected) ? c.tomato : Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: BorderSide(color: c.lineStrong, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStatePropertyAll(c.tomato)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hoverColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        labelStyle: text.bodyMedium?.copyWith(color: c.muted),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: ink),
        hintStyle: text.bodyMedium?.copyWith(color: c.muted),
        helperStyle: text.bodySmall?.copyWith(color: c.muted),
        errorStyle: text.bodySmall?.copyWith(color: c.bad),
        prefixIconColor: c.muted,
        suffixIconColor: c.muted,
        border: field(c.lineStrong),
        enabledBorder: field(c.lineStrong),
        disabledBorder: field(c.line),
        focusedBorder: field(ink, 2),
        errorBorder: field(c.bad),
        focusedErrorBorder: field(c.bad, 2),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: ink,
        selectionColor: c.tomato.withValues(alpha: 0.25),
        selectionHandleColor: c.tomato,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.page,
        modalBackgroundColor: c.page,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.lineStrong,
        dragHandleSize: const Size(36, 4),
        modalBarrierColor: const Color(0x7316191D),
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.page,
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shadowColor: const Color(0x8016191D),
        barrierColor: const Color(0x7316191D),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: dark ? hairline : BorderSide.none,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 8,
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0x6616191D),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: hairline),
        textStyle: text.bodyMedium,
        labelTextStyle: WidgetStatePropertyAll(text.bodyMedium),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        side: BorderSide(color: c.lineStrong),
        labelStyle: text.labelMedium?.copyWith(color: ink),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        iconTheme: IconThemeData(color: ink, size: 16),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: c.tomato,
        inactiveTrackColor: c.soot,
        thumbColor: c.faderRib,
        overlayColor: Colors.transparent,
        trackShape: FaderTrackShape(c),
        thumbShape: FaderThumbShape(c),
        tickMarkShape: SliderTickMarkShape.noTickMark,
        valueIndicatorColor: c.tube,
        valueIndicatorTextStyle: TextStyle(
          fontFamily: AppFonts.readout,
          fontSize: 18,
          color: c.phosphor,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: c.field,
        circularTrackColor: Colors.transparent,
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: c.tomato,
        textColor: Colors.white,
        textStyle: text.labelSmall?.copyWith(fontSize: 10),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: c.soot, borderRadius: BorderRadius.circular(5)),
        textStyle: text.bodySmall?.copyWith(color: StampColors.light.page),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.tube,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.phosphor),
        actionTextColor: c.phosphor,
        closeIconColor: c.phosphor,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Color(0xFF1E3A2B)),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.page,
        surfaceTintColor: Colors.transparent,
        headerHeadlineStyle: text.headlineSmall,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: c.page,
        dialBackgroundColor: c.field,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}
