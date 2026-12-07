import 'package:flutter/material.dart';

/// アプリ全体の色。画面ごとに色を直接書かず、ここから使う。
///
/// 文字色は白い面・canvas の上でどちらも 4.5:1 以上になるようにしてある。
abstract final class AppColors {
  // 面
  static const canvas = Color(0xFFF5F4F9); // 画面の地の色（ごく薄い藤色）
  static const surface = Colors.white;
  static const line = Color(0xFFE3E1EC);

  // 文字
  static const ink = Color(0xFF2F3349);
  static const inkSub = Color(0xFF5E6378);
  static const inkMuted = Color(0xFF6B6F84);

  // ボタンなど、アプリの基本色（藤）
  static const primary = Color(0xFF5B4DB0);
  static const primarySoft = Color(0xFFE9E5F8);

  // 意味ごとの色（同じ意味には、どの画面でも同じ色を使う）
  static const water = Color(0xFF2B77B7); // うがい
  static const waterSoft = Color(0xFFE1EEF8);
  static const hunger = Color(0xFFE08A2E); // 満腹度
  static const affection = Color(0xFFD9668C); // なつき度
  static const clean = Color(0xFF2E9C8E); // 清潔度
  static const coin = Color(0xFFE2A93B);
  static const coinSoft = Color(0xFFFBEFCF);
  static const good = Color(0xFF2E7D55); // できた・完了
  static const goodSoft = Color(0xFFE2F2E8);
  static const day = Color(0xFF9A5A2E); // 輸注日からの日数
  static const warnSoft = Color(0xFFFFF1E2);
  static const warnLine = Color(0xFFF2D2AE);
}

/// 角の丸み。大きい面ほど丸く、小さい部品ほど控えめにする。
abstract final class AppRadius {
  static const sheet = 28.0;
  static const panel = 20.0;
  static const control = 16.0;
  static const pill = 999.0;
}

/// 文字の大きさと太さ。いちばん小さい文字でも 12 にする。
abstract final class AppText {
  static const display = TextStyle(
      fontSize: 26, fontWeight: FontWeight.w800, height: 1.3, color: AppColors.ink);
  static const title = TextStyle(
      fontSize: 20, fontWeight: FontWeight.w800, height: 1.35, color: AppColors.ink);
  static const headline = TextStyle(
      fontSize: 17, fontWeight: FontWeight.w700, height: 1.4, color: AppColors.ink);
  static const body = TextStyle(
      fontSize: 15, fontWeight: FontWeight.w500, height: 1.6, color: AppColors.ink);
  static const bodySub = TextStyle(
      fontSize: 15, fontWeight: FontWeight.w500, height: 1.6, color: AppColors.inkSub);
  static const label = TextStyle(
      fontSize: 13, fontWeight: FontWeight.w600, height: 1.45, color: AppColors.inkSub);
  static const small = TextStyle(
      fontSize: 12, fontWeight: FontWeight.w600, height: 1.4, color: AppColors.inkMuted);
  static const button = TextStyle(fontSize: 16, fontWeight: FontWeight.w800);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.water,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    outline: AppColors.line,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.canvas,
  );

  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: AppText.title,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: AppText.button,
        shape: controlShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: AppColors.ink,
        textStyle: AppText.button.copyWith(fontSize: 15),
        side: const BorderSide(color: AppColors.line, width: 1.5),
        shape: controlShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        minimumSize: const Size(48, 44),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: AppText.body.copyWith(color: AppColors.inkMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.line, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.line, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primarySoft,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? AppColors.primary : AppColors.inkSub,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 26,
          color: selected ? AppColors.primary : AppColors.inkSub,
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(
          fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control)),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: AppColors.inkMuted, width: 2),
    ),
  );
}
