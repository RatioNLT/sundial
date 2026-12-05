// Sundial — 三套主题（浅色 / 深色 / OLED 纯黑）与色板
import 'package:flutter/material.dart';

class Palette {
  final String id;
  final String name;
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color inkMuted;
  final Color line;
  final Color accent;
  final Color now;
  final Brightness brightness;
  final bool pureBlack;

  const Palette({
    required this.id,
    required this.name,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.inkMuted,
    required this.line,
    required this.accent,
    required this.now,
    required this.brightness,
    this.pureBlack = false,
  });
}

const palettes = <String, Palette>{
  'light': Palette(
    id: 'light',
    name: '浅色',
    bg: Color(0xFFF6F3EC),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEFEAE0),
    ink: Color(0xFF1D2327),
    inkMuted: Color(0xFF6E7671),
    line: Color(0xFFE2DCD0),
    accent: Color(0xFF2F6F62),
    now: Color(0xFFD9534F),
    brightness: Brightness.light,
  ),
  'dark': Palette(
    id: 'dark',
    name: '深色',
    bg: Color(0xFF12151A),
    surface: Color(0xFF1A1F27),
    surfaceAlt: Color(0xFF232A34),
    ink: Color(0xFFE7EBF1),
    inkMuted: Color(0xFF8A96A6),
    line: Color(0xFF2A313C),
    accent: Color(0xFF6FBFB0),
    now: Color(0xFFFF7A6B),
    brightness: Brightness.dark,
  ),
  'oled': Palette(
    id: 'oled',
    name: 'OLED 纯黑',
    bg: Color(0xFF000000),
    surface: Color(0xFF07090B),
    surfaceAlt: Color(0xFF101317),
    ink: Color(0xFFEDEFF2),
    inkMuted: Color(0xFF7C8490),
    line: Color(0xFF1B2027),
    accent: Color(0xFF58C9B9),
    now: Color(0xFFFF6B5E),
    brightness: Brightness.dark,
    pureBlack: true,
  ),
};

Palette paletteOf(String id) => palettes[id] ?? palettes['light']!;

/// 块配色：索引 0..9，固定事件与任务共用。
class BlockColor {
  final Color fill;
  final Color strong;
  final Color onColor;
  const BlockColor(this.fill, this.strong, this.onColor);
}

List<BlockColor> blockColors(Palette p) {
  final dark = p.brightness == Brightness.dark;
  if (dark) {
    return const [
      BlockColor(Color(0xFF2A3646), Color(0xFF8FA6C9), Color(0xFFDCE7F7)), // 0 靛蓝
      BlockColor(Color(0xFF1F3A2E), Color(0xFF6FBF92), Color(0xFFD3F0E0)), // 1 绿
      BlockColor(Color(0xFF243349), Color(0xFF7FA8D8), Color(0xFFD8E6F8)), // 2 蓝（任务）
      BlockColor(Color(0xFF3A2F1C), Color(0xFFD8A55C), Color(0xFFF5E2C2)), // 3 琥珀（餐）
      BlockColor(Color(0xFF33253F), Color(0xFFB491D4), Color(0xFFE9DCF5)), // 4 紫
      BlockColor(Color(0xFF23272E), Color(0xFF7E8896), Color(0xFFCED6E0)), // 5 灰（睡眠）
      BlockColor(Color(0xFF3A2124), Color(0xFFD98A8A), Color(0xFFF6DADA)), // 6 红
      BlockColor(Color(0xFF1E3537), Color(0xFF63B9BE), Color(0xFFD4F0F1)), // 7 青
      BlockColor(Color(0xFF35301C), Color(0xFFC9BC62), Color(0xFFF2EEC6)), // 8 黄
      BlockColor(Color(0xFF2C2430), Color(0xFFB08CC0), Color(0xFFEADFF2)), // 9 藕
    ];
  }
  return const [
    BlockColor(Color(0xFFE3E9F3), Color(0xFF5D7CA6), Color(0xFF23364D)), // 0 靛蓝
    BlockColor(Color(0xFFE1F1E6), Color(0xFF4F8F6B), Color(0xFF1F3A2C)), // 1 绿
    BlockColor(Color(0xFFE2EDF9), Color(0xFF4C7FB8), Color(0xFF1D3550)), // 2 蓝
    BlockColor(Color(0xFFF7EBD5), Color(0xFFC08A3E), Color(0xFF4A3416)), // 3 琥珀
    BlockColor(Color(0xFFEDE4F6), Color(0xFF7A6BA8), Color(0xFF322550)), // 4 紫
    BlockColor(Color(0xFFE9E7E1), Color(0xFF7C7A72), Color(0xFF2F2E2A)), // 5 灰
    BlockColor(Color(0xFFF8E2E0), Color(0xFFC4766F), Color(0xFF4A221F)), // 6 红
    BlockColor(Color(0xFFDDEFEF), Color(0xFF3E8E92), Color(0xFF16393B)), // 7 青
    BlockColor(Color(0xFFF6F0CE), Color(0xFFB9A432), Color(0xFF3F370F)), // 8 黄
    BlockColor(Color(0xFFF0E6EF), Color(0xFF9C7E9B), Color(0xFF3B2A3A)), // 9 藕
  ];
}

BlockColor blockColor(Palette p, int index) {
  final list = blockColors(p);
  return list[index % list.length];
}

ThemeData buildTheme(Palette p) {
  final scheme = ColorScheme.fromSeed(
    seedColor: p.accent,
    brightness: p.brightness,
  ).copyWith(
    surface: p.surface,
    onSurface: p.ink,
    primary: p.accent,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    dividerColor: p.line,
    splashFactory: InkSparkle.splashFactory,
    textTheme: Typography.material2021(platform: TargetPlatform.android)
        .black
        .apply(bodyColor: p.ink, displayColor: p.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: p.ink,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.line),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.surfaceAlt,
      selectedColor: p.accent.withValues(alpha: 0.18),
      side: BorderSide(color: p.line),
      labelStyle: TextStyle(color: p.ink, fontSize: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.accent, width: 1.4),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.brightness == Brightness.dark
          ? p.surfaceAlt
          : const Color(0xFF2A2F35),
      contentTextStyle: TextStyle(color: p.brightness == Brightness.dark ? p.ink : Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
