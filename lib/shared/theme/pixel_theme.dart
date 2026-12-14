/// DAN-BALL 官网视觉体系（dan-ball.jp 风格）。
///
/// 色值与形制全部取自官网 `style.css` 的真实声明，不做臆测：
///
/// | 用途 | 官方值 |
/// |---|---|
/// | 页面底色 `body` | `#ECE4D1` |
/// | 内容井 `#middle` | `#F2BD6B` + 斜纹贴图 `main_bg.png` |
/// | 页头 / 页脚 `header,footer` | `#600` + 噪点贴图 `menu_bg.png` |
/// | 菜单条 `#menu` | `#F4BB25` + 方格贴图 `btn_bg.png` |
/// | 菜单字 `.menu_a` | `#600`，16px 粗体，悬停变白并出下划线贴图 |
/// | 分节线 `.si_ttl,.si_box,#pan` | `1px solid #75120B` |
/// | 页头字 `h1,h2` | `#F3C701` |
/// | 页脚字 `footer` | `#EEB160` |
/// | 链接 `a` | `#0000EE` 粗体，悬停才加下划线 |
/// | 主按钮 `.bt_v` `#711` / `.wel_e` `#176` | 胶囊形，悬停反色描边 |
/// | 输入框 | `#EEE` 底 / 1px 边框 / 聚焦 `#777` / 4px 圆角 |
/// | 正文 | `MS Gothic` 12px/14px 等宽 |
///
/// 三条硬性形制原则（当前设计最容易走偏的地方）：
///
/// 1. **扁平**。官网没有投影，没有斜面高光，块与块靠 1px 砖红细线分隔。
/// 2. **细线**。边框一律 1px `#75120B`，不用 2px 黑框。
/// 3. **胶囊**。按钮/语言切换是 99px 圆角胶囊，输入框 4px 圆角；
///    其余容器保持直角。
library;

import 'package:flutter/material.dart';

/// 字体家族名。
abstract final class PixelFont {
  /// Fusion Pixel 12px 比例字体（正文 / 标题）。
  static const family = 'FusionPixel';

  /// Fusion Pixel 12px 等宽字体（存档串 / 数值表格）。
  static const mono = 'FusionPixelMono';

  static const fallback = <String>[
    'MS Gothic',
    'Microsoft YaHei UI',
    'Microsoft YaHei',
    'Noto Sans CJK SC',
    'PingFang SC',
    'monospace',
  ];
}

/// DAN-BALL 调色板（ThemeExtension，深浅两套）。
///
/// 字段名沿用旧语义，实际配色已换成官网色：
/// - `paper` 页面底色（官方 body 米色）
/// - `paperAlt` 内容井 / 侧栏（官方 `#middle` 橙棕）
/// - `accent` 菜单条琥珀 `#F4BB25`
/// - `accentDeep` 分节线砖红 `#75120B`（也是可读的强调文字色）
/// - `accentSoft` 琥珀浅底（悬停填充）
/// - `topBar` 页头栗色 `#600`，`topBarInk` 页头金字 `#F3C701`
/// - `link` 官方链接蓝 `#0000EE`
/// - `success` 官方绿 `#176`，`danger` 官方红 `#711`
@immutable
class PixelPalette extends ThemeExtension<PixelPalette> {
  const PixelPalette({
    required this.paper,
    required this.paperAlt,
    required this.panel,
    required this.panelAlt,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.border,
    required this.shadow,
    required this.accent,
    required this.accentDeep,
    required this.accentSoft,
    required this.link,
    required this.danger,
    required this.success,
    required this.info,
    required this.topBar,
    required this.topBarInk,
    required this.topBarSoft,
    required this.selection,
  });

  /// 页面底色（官方 `body` 米色）。
  final Color paper;

  /// 内容井 / 侧栏（官方 `#middle` 橙棕）。
  final Color paperAlt;

  /// 面板底（比纸略亮，保证长文可读）。
  final Color panel;

  /// 表头 / 嵌套块（压暗一档的纸色）。
  final Color panelAlt;

  /// 正文墨色。官网正文是纯黑。
  final Color ink;

  /// 次级文字。
  final Color inkSoft;

  /// 弱化文字 / 未激活。
  final Color inkFaint;

  /// 分节线 / 面板边框（官方砖红 `#75120B`）。
  final Color border;

  /// 投影。官网不用投影，这里只给弹窗留一丝极淡的分离感。
  final Color shadow;

  /// 菜单条琥珀（官方 `#F4BB25`）。
  final Color accent;

  /// 砖红强调（官方 `#75120B`）：分节线、可读强调文字、聚焦边框。
  final Color accentDeep;

  /// 琥珀浅底：悬停填充、选中底。
  final Color accentSoft;

  /// 官方链接蓝 `#0000EE`。
  final Color link;

  final Color danger;

  /// 官方绿 `#176`（Register now 那枚胶囊）。
  final Color success;

  final Color info;

  /// 页头 / 页脚栗色（官方 `#600`）。
  final Color topBar;

  /// 页头金字（官方 `#F3C701`）。
  final Color topBarInk;

  /// 页头次级字 / 描边（官方 `#EEB160`）。
  final Color topBarSoft;

  /// 文本选中色。
  final Color selection;

  static const light = PixelPalette(
    paper: Color(0xFFECE4D1),
    paperAlt: Color(0xFFF2BD6B),
    panel: Color(0xFFFBF3E0),
    panelAlt: Color(0xFFE9DCC1),
    ink: Color(0xFF000000),
    inkSoft: Color(0xFF5A4632),
    inkFaint: Color(0xFF8B7A63),
    border: Color(0xFF75120B),
    shadow: Color(0x14000000),
    accent: Color(0xFFF4BB25),
    accentDeep: Color(0xFF75120B),
    accentSoft: Color(0xFFF6D79B),
    link: Color(0xFF0000EE),
    danger: Color(0xFF771111),
    success: Color(0xFF117766),
    info: Color(0xFF0000EE),
    topBar: Color(0xFF660000),
    topBarInk: Color(0xFFF3C701),
    topBarSoft: Color(0xFFEEB160),
    selection: Color(0x33F4BB25),
  );

  /// 官网没有深色模式，这里按同一套色相压暗推导，
  /// 保持砖红细线与琥珀菜单条的识别度。
  static const dark = PixelPalette(
    paper: Color(0xFF17130E),
    paperAlt: Color(0xFF241C12),
    panel: Color(0xFF201A12),
    panelAlt: Color(0xFF2C2318),
    ink: Color(0xFFF0E7D2),
    inkSoft: Color(0xFFC0AE90),
    inkFaint: Color(0xFF8A7A62),
    border: Color(0xFFB4562F),
    shadow: Color(0x33000000),
    accent: Color(0xFFF4BB25),
    accentDeep: Color(0xFFE89268),
    accentSoft: Color(0xFF3A2C14),
    link: Color(0xFF8FB8FF),
    danger: Color(0xFFE08478),
    success: Color(0xFF6FC0A8),
    info: Color(0xFF8FB8FF),
    topBar: Color(0xFF4A0A05),
    topBarInk: Color(0xFFF3C701),
    topBarSoft: Color(0xFFC89A62),
    selection: Color(0x55F4BB25),
  );

  static PixelPalette of(BuildContext context) =>
      Theme.of(context).extension<PixelPalette>() ?? light;

  @override
  PixelPalette copyWith({
    Color? paper,
    Color? paperAlt,
    Color? panel,
    Color? panelAlt,
    Color? ink,
    Color? inkSoft,
    Color? inkFaint,
    Color? border,
    Color? shadow,
    Color? accent,
    Color? accentDeep,
    Color? accentSoft,
    Color? link,
    Color? danger,
    Color? success,
    Color? info,
    Color? topBar,
    Color? topBarInk,
    Color? topBarSoft,
    Color? selection,
  }) {
    return PixelPalette(
      paper: paper ?? this.paper,
      paperAlt: paperAlt ?? this.paperAlt,
      panel: panel ?? this.panel,
      panelAlt: panelAlt ?? this.panelAlt,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      inkFaint: inkFaint ?? this.inkFaint,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      accent: accent ?? this.accent,
      accentDeep: accentDeep ?? this.accentDeep,
      accentSoft: accentSoft ?? this.accentSoft,
      link: link ?? this.link,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      info: info ?? this.info,
      topBar: topBar ?? this.topBar,
      topBarInk: topBarInk ?? this.topBarInk,
      topBarSoft: topBarSoft ?? this.topBarSoft,
      selection: selection ?? this.selection,
    );
  }

  @override
  PixelPalette lerp(ThemeExtension<PixelPalette>? other, double t) {
    if (other is! PixelPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return PixelPalette(
      paper: mix(paper, other.paper),
      paperAlt: mix(paperAlt, other.paperAlt),
      panel: mix(panel, other.panel),
      panelAlt: mix(panelAlt, other.panelAlt),
      ink: mix(ink, other.ink),
      inkSoft: mix(inkSoft, other.inkSoft),
      inkFaint: mix(inkFaint, other.inkFaint),
      border: mix(border, other.border),
      shadow: mix(shadow, other.shadow),
      accent: mix(accent, other.accent),
      accentDeep: mix(accentDeep, other.accentDeep),
      accentSoft: mix(accentSoft, other.accentSoft),
      link: mix(link, other.link),
      danger: mix(danger, other.danger),
      success: mix(success, other.success),
      info: mix(info, other.info),
      topBar: mix(topBar, other.topBar),
      topBarInk: mix(topBarInk, other.topBarInk),
      topBarSoft: mix(topBarSoft, other.topBarSoft),
      selection: mix(selection, other.selection),
    );
  }
}

/// 文中常用的尺寸（字号为 12 的整数倍，保证像素字体清晰）。
abstract final class PixelSize {
  static const pageTitle = 36.0;
  static const pageTitleCompact = 24.0;
  static const sectionTitle = 24.0;
  static const value = 24.0;
  static const valueCompact = 24.0;
  static const body = 12.0;
  static const label = 12.0;

  /// 官网所有边框都是 1px 细线。
  static const border = 1.0;

  /// 胶囊圆角（官方 `.bt_v` 是 `border-radius:99px`）。
  static const pill = 99.0;

  /// 输入框圆角（官方 `4px`）。
  static const fieldRadius = 4.0;

  static const radius = 0.0;
  static const shadowOffset = 2.0;

  /// 菜单条高度（官方 `#menu{height:27px}`，与 `underline.png` 每态等高）。
  static const menuBarHeight = 27.0;

  /// 内容井最大宽度（官方 `max-width:1064px`）。
  static const siteMaxWidth = 1064.0;

  /// 官网右侧栏宽度（官方 `#middle_ru{width:300px}`）。
  static const sideColumnWidth = 300.0;
}

abstract final class PixelTheme {
  static ThemeData get light => _build(Brightness.light, PixelPalette.light);
  static ThemeData get dark => _build(Brightness.dark, PixelPalette.dark);

  static TextTheme _textTheme(PixelPalette p) {
    TextStyle s(
      double size,
      double height,
      FontWeight weight, {
      double spacing = 0,
    }) => TextStyle(
      fontSize: size,
      height: height,
      fontWeight: weight,
      letterSpacing: spacing,
      color: p.ink,
      fontFamily: PixelFont.family,
      fontFamilyFallback: PixelFont.fallback,
    );

    return TextTheme(
      displayLarge: s(36, 1.2, FontWeight.w700),
      displayMedium: s(24, 1.3, FontWeight.w700),
      displaySmall: s(24, 1.3, FontWeight.w700),
      headlineLarge: s(24, 1.3, FontWeight.w700),
      headlineMedium: s(24, 1.3, FontWeight.w700),
      headlineSmall: s(18, 1.4, FontWeight.w700),
      titleLarge: s(18, 1.4, FontWeight.w700),
      // 官网标题全是 12px 粗体（`.si_ttl` / `.bttl` 都是 bold 12px）。
      titleMedium: s(12, 1.6, FontWeight.w700, spacing: 0.2),
      titleSmall: s(12, 1.5, FontWeight.w700),
      bodyLarge: s(12, 1.85, FontWeight.w400),
      bodyMedium: s(12, 1.75, FontWeight.w400),
      bodySmall: s(12, 1.65, FontWeight.w400),
      labelLarge: s(12, 1.4, FontWeight.w700, spacing: 0.6),
      labelMedium: s(12, 1.4, FontWeight.w700, spacing: 0.4),
      labelSmall: s(12, 1.4, FontWeight.w400, spacing: 0.2),
    );
  }

  static ThemeData _build(Brightness brightness, PixelPalette p) {
    final base = ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: brightness,
    );
    final scheme = base.copyWith(
      primary: p.accentDeep,
      onPrimary: p.panel,
      primaryContainer: p.accentSoft,
      onPrimaryContainer: p.ink,
      secondary: p.accent,
      onSecondary: p.topBar,
      secondaryContainer: p.accentSoft,
      onSecondaryContainer: p.ink,
      tertiary: p.link,
      onTertiary: p.panel,
      error: p.danger,
      onError: p.panel,
      surface: p.panel,
      onSurface: p.ink,
      surfaceContainerHighest: p.panelAlt,
      surfaceContainerHigh: p.paperAlt,
      surfaceContainerLow: p.panel,
      onSurfaceVariant: p.inkSoft,
      outline: p.border,
      outlineVariant: p.inkFaint,
      shadow: p.shadow,
      scrim: Colors.black54,
      inverseSurface: p.topBar,
      onInverseSurface: p.topBarInk,
      inversePrimary: p.accent,
      surfaceTint: Colors.transparent,
    );

    final textTheme = _textTheme(p).apply(bodyColor: p.ink, displayColor: p.ink);
    final flat = RoundedRectangleBorder(
      borderRadius: BorderRadius.zero,
      side: BorderSide(color: p.border, width: PixelSize.border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: PixelFont.family,
      fontFamilyFallback: PixelFont.fallback,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      scaffoldBackgroundColor: p.paper,
      canvasColor: p.paper,
      cardColor: p.panel,
      dividerColor: p.border,
      shadowColor: p.shadow,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: p.accentSoft,
      focusColor: p.accent.withValues(alpha: 0.16),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [p],
      iconTheme: IconThemeData(color: p.ink, size: 18),
      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: PixelSize.border,
        space: PixelSize.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.topBar,
        foregroundColor: p.topBarInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: p.topBarInk),
      ),
      // 官方输入框：#EEE 底 / 1px 边框 / 聚焦 #777 / 4px 圆角。
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.panel,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 9,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: p.inkFaint),
        labelStyle: textTheme.bodyMedium?.copyWith(color: p.inkSoft),
        helperStyle: textTheme.bodySmall?.copyWith(color: p.inkSoft),
        errorStyle: textTheme.bodySmall?.copyWith(color: p.danger),
        prefixIconColor: p.inkSoft,
        suffixIconColor: p.inkSoft,
        border: _fieldBorder(p.inkFaint),
        enabledBorder: _fieldBorder(p.inkFaint),
        focusedBorder: _fieldBorder(p.accentDeep, width: 2),
        errorBorder: _fieldBorder(p.danger),
        focusedErrorBorder: _fieldBorder(p.danger, width: 2),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accentDeep,
        selectionColor: p.selection,
        selectionHandleColor: p.accentDeep,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        shape: flat,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyLarge,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.topBar,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.topBarInk),
        actionTextColor: p.accent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: p.accent, width: PixelSize.border),
        ),
        insetPadding: const EdgeInsets.all(16),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: p.border, width: PixelSize.border),
        ),
        textStyle: textTheme.bodyMedium,
        labelTextStyle: WidgetStatePropertyAll(textTheme.bodyMedium),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        // 边框由 showPixelSheet 自己绘制；这里不能再加边框，
        // 否则 isScrollControlled 的全高 Material 会在抽屉上方多出一条线。
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        dragHandleColor: p.inkFaint,
        dragHandleSize: const Size(40, 3),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.accentDeep,
        unselectedLabelColor: p.inkSoft,
        labelStyle: textTheme.titleSmall,
        unselectedLabelStyle: textTheme.bodyMedium,
        indicator: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.accentDeep, width: 2)),
        ),
        dividerColor: Colors.transparent,
        overlayColor: WidgetStatePropertyAll(p.accent.withValues(alpha: 0.1)),
        splashFactory: NoSplash.splashFactory,
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: p.accent,
        inactiveTrackColor: p.panelAlt,
        disabledActiveTrackColor: p.inkFaint,
        disabledInactiveTrackColor: p.paperAlt,
        thumbColor: p.accentDeep,
        overlayColor: p.accent.withValues(alpha: 0.14),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 1.5),
        activeTickMarkColor: p.topBar,
        inactiveTickMarkColor: p.inkFaint,
        valueIndicatorColor: p.topBar,
        valueIndicatorTextStyle: textTheme.bodyMedium?.copyWith(
          color: p.topBarInk,
        ),
        showValueIndicator: ShowValueIndicator.never,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.panel : p.ink,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.success : p.panelAlt,
        ),
        trackOutlineColor: WidgetStatePropertyAll(p.inkFaint),
        trackOutlineWidth: const WidgetStatePropertyAll(PixelSize.border),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        side: BorderSide(color: p.inkFaint, width: PixelSize.border),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.accentDeep : p.panel,
        ),
        checkColor: WidgetStatePropertyAll(p.panel),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.panel,
        selectedColor: p.accentDeep,
        disabledColor: p.panelAlt,
        labelStyle: textTheme.bodyMedium,
        secondaryLabelStyle: textTheme.bodyMedium?.copyWith(color: p.panel),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PixelSize.pill),
          side: BorderSide(color: p.border, width: PixelSize.border),
        ),
        side: BorderSide(color: p.border, width: PixelSize.border),
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.panelAlt,
        linearMinHeight: 6,
        refreshBackgroundColor: p.paperAlt,
      ),
      cardTheme: CardThemeData(
        color: p.panel,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: p.border, width: PixelSize.border),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(p.inkFaint),
        trackColor: WidgetStatePropertyAll(p.panelAlt),
        radius: Radius.zero,
        thickness: WidgetStatePropertyAll(6),
        crossAxisMargin: 2,
        mainAxisMargin: 2,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.topBar,
          borderRadius: BorderRadius.zero,
          border: Border.all(color: p.accent, width: PixelSize.border),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: p.topBarInk),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        waitDuration: const Duration(milliseconds: 400),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.link,
          textStyle: textTheme.labelLarge,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(PixelSize.pill)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.accentDeep,
          side: BorderSide(color: p.accentDeep, width: 2),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(PixelSize.pill)),
          ),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accentDeep,
          foregroundColor: p.panel,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(PixelSize.pill)),
          ),
          textStyle: textTheme.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.inkSoft,
        textColor: p.ink,
        titleTextStyle: textTheme.bodyMedium,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(color: p.inkSoft),
        dense: true,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  static OutlineInputBorder _fieldBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(PixelSize.fieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
