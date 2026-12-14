/// 组件库：对齐 dan-ball.jp 官网形制的面板、按钮、表格、标签页、滑块、对话框。
///
/// 形制要点取自官网 `style.css`：
/// - 分隔靠 **1px 砖红细线**（`.si_ttl{border-bottom:1px solid #75120B}`），
///   不靠投影与粗黑框；
/// - 按钮是 **99px 圆角胶囊**（`.bt_v{border-radius:14px}` / `.wel_e{99px}`），
///   悬停时反色描边（`background:#0000;color:#711`）；
/// - 标题 **不加粗放大**，官网 `.si_ttl` 与 `.bttl` 都是 12px bold，
///   靠 `- 文本 -` 这类装饰字符区分层级。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';

abstract final class PixelLayout {
  /// 宽屏（显示侧边栏）。
  static const wide = 960.0;

  /// 双栏内容断点。
  static const twoColumn = 720.0;

  /// 内容最大宽度，对齐官网 `max-width:1064px`。
  static const contentMax = PixelSize.siteMaxWidth;
  static const gutter = 16.0;
  static const gutterCompact = 10.0;
}

/// 页面底纹：官方米色纸 + 极淡的纸纹噪点。
///
/// 官网 `body` 是纯 `#ECE4D1`；这里只加一层几乎看不见的 2px 棋盘噪点，
/// 避免大面积纯色在滚动时显得发飘。图案对比度刻意压到 ~2%，
/// 正文阅读不受干扰。
class PixelPaperBackground extends StatelessWidget {
  const PixelPaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return CustomPaint(
      painter: _PaperPainter(
        base: p.paper,
        speckDark: Color.lerp(p.paper, p.ink, 0.030)!,
        speckLight: Color.lerp(p.paper, Colors.white, 0.055)!,
      ),
      child: child,
    );
  }
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter({
    required this.base,
    required this.speckDark,
    required this.speckLight,
  });

  final Color base;
  final Color speckDark;
  final Color speckLight;

  /// 确定性伪随机，保证同一位置图案稳定，不随重绘跳动。
  int _hash(int x, int y, int salt) {
    var h = x * 73856093 ^ y * 19349663 ^ salt * 83492791;
    h = (h ^ (h >> 13)) * 1274126177;
    return (h ^ (h >> 16)) & 0x7fffffff;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, paint..color = base);

    // 2px 格子上的稀疏纸纹，只用来打破纯色，不构成可辨识图案。
    const cell = 2.0;
    final cols = (size.width / cell).ceil() + 1;
    final rows = (size.height / cell).ceil() + 1;
    for (var gy = 0; gy < rows; gy++) {
      for (var gx = 0; gx < cols; gx++) {
        final r = _hash(gx, gy, 11);
        if (r % 9 != 0) continue;
        paint.color = (r >> 3) % 2 == 0 ? speckDark : speckLight;
        canvas.drawRect(Rect.fromLTWH(gx * cell, gy * cell, cell, cell), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) =>
      oldDelegate.base != base ||
      oldDelegate.speckDark != speckDark ||
      oldDelegate.speckLight != speckLight;
}

/// 页面 / 页签切换时的淡入与轻微上移。
///
/// 所有子页面保持在树中，以保留各页面的滚动位置与筛选状态；
/// 非当前页会被忽略指针、排除语义并暂停 ticker。
class PixelPageSwitcher extends StatelessWidget {
  const PixelPageSwitcher({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 180),
  });

  final int index;
  final List<Widget> children;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          IgnorePointer(
            ignoring: i != index,
            child: AnimatedOpacity(
              opacity: i == index ? 1 : 0,
              duration: duration,
              curve: Curves.easeOut,
              child: AnimatedSlide(
                offset: i == index ? Offset.zero : const Offset(0, 0.012),
                duration: duration,
                curve: Curves.easeOutCubic,
                child: TickerMode(
                  enabled: i == index,
                  child: ExcludeFocus(
                    excluding: i != index,
                    child: ExcludeSemantics(
                      excluding: i != index,
                      child: RepaintBoundary(child: children[i]),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// 面板
// ============================================================================

/// 面板：1px 砖红细框 + 深红表头条。
///
/// 形制直接照搬官网两个结构：
/// - 外框用 `.si_ttl{border-bottom:1px solid #75120B}` 的同色细线；
/// - 表头用 `#sidefgm_b{background:#731008;color:#fff}` 的深红实心条。
///
/// 没有投影、没有斜面高光、没有草皮 —— 官网是纯扁平排版，
/// 层级完全靠色块与 1px 细线表达。
class PixelPanel extends StatelessWidget {
  const PixelPanel({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.icon,
    this.iconWidget,
    this.trailing,
    this.padding,
    this.shadow = false,
    this.accent,
    this.headerColor,
    this.bodyColor,
    this.borderColor,
    this.dense = false,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final PixelGlyphData? icon;
  final Widget? iconWidget;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  /// 保留参数：官网不用投影，默认关闭；只剩弹窗需要一丝分离感时才开。
  final bool shadow;
  final Color? accent;
  final Color? headerColor;
  final Color? bodyColor;
  final Color? borderColor;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final border = borderColor ?? p.border;
    final hasHeader = title != null;
    final body = bodyColor ?? p.panel;
    return Container(
      decoration: BoxDecoration(
        color: body,
        border: Border.all(color: border, width: PixelSize.border),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: p.shadow,
                  offset: const Offset(2, 2),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasHeader)
            Container(
              color: headerColor ?? p.topBar,
              padding: EdgeInsets.fromLTRB(
                8,
                dense ? 3 : 5,
                trailing == null ? 8 : 4,
                dense ? 3 : 5,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 表头已是深红实心条，再叠竖色块会显脏 —— 官网也是纯文字。
                  if (iconWidget != null) ...[
                    iconWidget!,
                    const SizedBox(width: 6),
                  ] else if (icon != null) ...[
                    PixelGlyph(
                      icon!,
                      size: 16,
                      color: p.topBarSoft,
                      accent: p.accent,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 官网 `.si_ttl` / `.bttl` 都是 12px bold + `- 文本 -`，
                        // 这里沿用同一手法：字不加粗放大，靠装饰字符分节。
                        Text(
                          '- $title -',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: PixelFont.family,
                            fontFamilyFallback: PixelFont.fallback,
                            fontSize: 12,
                            height: 1.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: p.topBarInk,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 1),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              fontFamily: PixelFont.family,
                              fontFamilyFallback: PixelFont.fallback,
                              fontSize: 12,
                              height: 1.4,
                              color: p.topBarSoft,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 6),
                    trailing!,
                  ],
                ],
              ),
            ),
          Padding(
            padding: padding ?? EdgeInsets.all(dense ? 8 : 10),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// 页面大标题 + 面包屑 + 快捷操作。
///
/// 面包屑对齐官网 `#pan`：一行文字 + 底下 1px 砖红细线，链接是纯蓝粗体，
/// 悬停才加下划线（官网 `#pan a:hover{text-decoration:underline}`）。
class WikiPageHeader extends StatelessWidget {
  const WikiPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.breadcrumb = const ['SR2 EDITOR'],
    this.icon,
    this.tags = const [],
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<String> breadcrumb;
  final PixelGlyphData? icon;
  final List<Widget> tags;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final theme = Theme.of(context);
    final compact = MediaQuery.sizeOf(context).width < 640;
    final titleSize = compact
        ? PixelSize.pageTitleCompact
        : PixelSize.pageTitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 官网 #pan：底部 1px 砖红线，链接纯蓝粗体。
        Container(
          width: double.infinity,
          padding: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.border, width: 1)),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              for (var i = 0; i < breadcrumb.length; i++) ...[
                if (i > 0)
                  Text(
                    '>',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.inkFaint,
                    ),
                  ),
                Text(
                  breadcrumb[i],
                  style: TextStyle(
                    fontFamily: PixelFont.family,
                    fontFamilyFallback: PixelFont.fallback,
                    fontSize: 12,
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                    color: i == breadcrumb.length - 1
                        ? p.inkSoft
                        : p.link,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 官网页面标题就是一行字（`#wel` 那种），不配图标 ——
            // 大字号旁边放 16px 剪影图标反而像乱码，这里直接省掉。
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: PixelFont.family,
                  fontFamilyFallback: PixelFont.fallback,
                  fontSize: titleSize,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: p.ink,
                ),
              ),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(width: 12),
              Wrap(spacing: 8, runSpacing: 8, children: actions),
            ],
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Text(
              subtitle!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.inkSoft,
                height: 1.75,
              ),
            ),
          ),
        ],
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: tags),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

/// 分节线：官网 `hr{border-top:1px solid #d86a24}` 的同色细线。
class PixelRule extends StatelessWidget {
  const PixelRule({super.key, this.color, this.width});

  final Color? color;

  /// 保留参数但不再使用：官网的分节线是通栏细线，不是短横 + 渐变。
  final double? width;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Container(
      height: 1,
      color: color ?? p.border.withValues(alpha: 0.55),
    );
  }
}

/// 小号分节标签：对齐官网 `.si_ttl`（`- 文本 -` + 底部 1px 砖红线）。
class PixelSectionLabel extends StatelessWidget {
  const PixelSectionLabel(this.label, {super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Container(
      padding: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.border, width: 1)),
      ),
      child: Row(
        children: [
          Text(
            '- $label -',
            style: TextStyle(
              fontFamily: PixelFont.family,
              fontFamilyFallback: PixelFont.fallback,
              fontSize: 12,
              height: 1.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              color: p.ink,
            ),
          ),
          if (trailing != null) ...[const Spacer(), trailing!],
        ],
      ),
    );
  }
}

// ============================================================================
// 按钮 / 标签
// ============================================================================

enum PixelButtonTone { primary, secondary, ghost, danger, accent }

enum PixelButtonSize { small, regular, large }

class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.tone = PixelButtonTone.secondary,
    this.size = PixelButtonSize.regular,
    this.expanded = false,
    this.iconOnly = false,
    this.tooltip,
    this.trailingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final PixelGlyphData? icon;
  final PixelButtonTone tone;
  final PixelButtonSize size;
  final bool expanded;
  final bool iconOnly;
  final String? tooltip;
  final PixelGlyphData? trailingIcon;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _hover = false;
  bool _focus = false;

  bool get _enabled => widget.onPressed != null;

  double get _height => switch (widget.size) {
    PixelButtonSize.small => 24,
    PixelButtonSize.regular => 28,
    PixelButtonSize.large => 34,
  };

  EdgeInsets get _padding => switch (widget.size) {
    PixelButtonSize.small => const EdgeInsets.symmetric(horizontal: 9),
    PixelButtonSize.regular => const EdgeInsets.symmetric(horizontal: 12),
    PixelButtonSize.large => const EdgeInsets.symmetric(horizontal: 16),
  };

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final (bg, fg, border) = _colors(p);
    final glyphSize = widget.size == PixelButtonSize.large ? 16.0 : 16.0;
    final content = Row(
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          PixelGlyph(widget.icon!, size: glyphSize, color: fg, accent: fg),
          if (!widget.iconOnly && widget.label.isNotEmpty)
            const SizedBox(width: 6),
        ],
        if (!widget.iconOnly)
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: PixelFont.family,
                fontFamilyFallback: PixelFont.fallback,
                fontSize: 12,
                height: 1.2,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                color: fg,
              ),
            ),
          ),
        if (widget.trailingIcon != null) ...[
          const SizedBox(width: 6),
          PixelGlyph(
            widget.trailingIcon!,
            size: glyphSize,
            color: fg,
            accent: fg,
          ),
        ],
      ],
    );

    // 官网按钮是扁平的胶囊：无投影、无位移，靠底色与描边反色表达状态
    // （`.bt_v:hover{background:#0000;color:#711}`）。
    Widget box = AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      height: _height,
      width: widget.iconOnly ? _height : null,
      padding: widget.iconOnly ? EdgeInsets.zero : _padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(PixelSize.pill),
        border: Border.all(color: _focus ? p.accent : border, width: 2),
      ),
      child: content,
    );

    if (widget.expanded) {
      box = SizedBox(width: double.infinity, child: box);
    }

    box = Opacity(opacity: _enabled ? 1 : 0.42, child: box);

    box = InkWell(
      onTap: widget.onPressed,
      onHover: _enabled ? (v) => setState(() => _hover = v) : null,
      onFocusChange: (v) => setState(() => _focus = v),
      canRequestFocus: _enabled,
      mouseCursor: _enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      customBorder: const StadiumBorder(),
      child: box,
    );

    if (widget.tooltip != null) {
      box = Tooltip(message: widget.tooltip!, child: box);
    }
    return box;
  }

  /// 官网按钮的两种主色：`#711`（主/危险）与 `#176`（绿）。
  /// 悬停时一律「填充变透明 + 文字取本色调」（`background:#0000;color:#711`）。
  (Color, Color, Color) _colors(PixelPalette p) {
    switch (widget.tone) {
      case PixelButtonTone.primary:
        return _hover
            ? (Colors.transparent, p.accentDeep, p.accentDeep)
            : (p.accentDeep, p.panel, p.accentDeep);
      case PixelButtonTone.danger:
        return _hover
            ? (Colors.transparent, p.danger, p.danger)
            : (p.danger, p.panel, p.danger);
      case PixelButtonTone.accent:
        return _hover
            ? (Colors.transparent, p.success, p.success)
            : (p.success, p.panel, p.success);
      case PixelButtonTone.ghost:
        return (
          _hover ? p.accentSoft : Colors.transparent,
          _hover ? p.accentDeep : p.ink,
          _hover ? p.accentDeep : Colors.transparent,
        );
      case PixelButtonTone.secondary:
        return (
          _hover ? p.accentSoft : p.panel,
          _hover ? p.accentDeep : p.ink,
          _hover ? p.accentDeep : p.inkFaint,
        );
    }
  }
}

class PixelIconButton extends StatelessWidget {
  const PixelIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.tone = PixelButtonTone.secondary,
    this.size = PixelButtonSize.regular,
  });

  final PixelGlyphData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final PixelButtonTone tone;
  final PixelButtonSize size;

  @override
  Widget build(BuildContext context) {
    return PixelButton(
      label: '',
      icon: icon,
      iconOnly: true,
      tooltip: tooltip,
      onPressed: onPressed,
      tone: tone,
      size: size,
    );
  }
}

enum PixelBadgeTone { neutral, accent, link, danger, success, ink }

class PixelBadge extends StatelessWidget {
  const PixelBadge(
    this.text, {
    super.key,
    this.tone = PixelBadgeTone.neutral,
    this.icon,
    this.dot = false,
  });

  final String text;
  final PixelBadgeTone tone;
  final PixelGlyphData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final (fg, bg, border) = switch (tone) {
      PixelBadgeTone.accent => (p.panel, p.accentDeep, p.accentDeep),
      PixelBadgeTone.link => (p.link, p.panel, p.link),
      PixelBadgeTone.danger => (p.panel, p.danger, p.danger),
      PixelBadgeTone.success => (p.panel, p.success, p.success),
      PixelBadgeTone.ink => (p.panel, p.topBar, p.topBar),
      PixelBadgeTone.neutral => (p.inkSoft, p.panelAlt, p.inkFaint),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(PixelSize.pill),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(width: 5, height: 5, color: fg),
            const SizedBox(width: 4),
          ],
          if (icon != null) ...[
            PixelGlyph(icon!, size: 16, color: fg, accent: fg),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: TextStyle(
              fontFamily: PixelFont.family,
              fontFamilyFallback: PixelFont.fallback,
              fontSize: 12,
              height: 1.45,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// 分节线：官网用 1px 细线分隔区块（`hr{border-top:1px solid #d86a24}`），
/// 不做虚线 + 菱形装饰。
class PixelDivider extends StatelessWidget {
  const PixelDivider({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Container(
      height: 1,
      color: color ?? p.border.withValues(alpha: 0.45),
    );
  }
}

class PixelChip extends StatefulWidget {
  const PixelChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.dense = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final PixelGlyphData? icon;
  final bool dense;

  @override
  State<PixelChip> createState() => _PixelChipState();
}

class _PixelChipState extends State<PixelChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    // 官网的标签/按钮一律是胶囊：选中用深红填充，悬停转为浅琥珀底 + 深红字
    // （`.bt_v` 的 `background:#0000;color:#711` 反色手法）。
    final fg = widget.selected
        ? p.panel
        : (_hover ? p.accentDeep : p.ink);
    final bg = widget.selected
        ? p.accentDeep
        : (_hover ? p.accentSoft : p.panel);
    final border = widget.selected || _hover ? p.accentDeep : p.inkFaint;
    return InkWell(
      onTap: widget.onTap,
      onHover: (v) => setState(() => _hover = v),
      mouseCursor: SystemMouseCursors.click,
      hoverColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      customBorder: const StadiumBorder(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(
          horizontal: widget.dense ? 8 : 10,
          vertical: widget.dense ? 2 : 3,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(PixelSize.pill),
          border: Border.all(color: border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.icon != null) ...[
              PixelGlyph(widget.icon!, size: 16, color: fg, accent: fg),
              const SizedBox(width: 4),
            ],
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 90),
              style: TextStyle(
                fontFamily: PixelFont.family,
                fontFamilyFallback: PixelFont.fallback,
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
              child: Text(widget.label),
            ),
          ],
        ),
      ),
    );
  }
}

class PixelSegment<T> {
  const PixelSegment(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final PixelGlyphData? icon;
}

/// 连体分段选择器（队伍人数 / 角色 / 图鉴等级）。
class PixelSegmented<T> extends StatelessWidget {
  const PixelSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expanded = true,
  });

  final List<PixelSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final children = <Widget>[];
    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      final isSelected = s.value == selected;
      children.add(
        Expanded(
          flex: expanded ? 1 : 0,
          child: InkWell(
            onTap: () => onChanged(s.value),
            mouseCursor: SystemMouseCursors.click,
            hoverColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: isSelected ? p.accentDeep : p.panel,
                border: i == segments.length - 1
                    ? null
                    : Border(
                        right: BorderSide(
                          color: p.inkFaint,
                          width: PixelSize.border,
                        ),
                      ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (s.icon != null) ...[
                    PixelGlyph(
                      s.icon!,
                      size: 16,
                      color: isSelected ? p.panel : p.ink,
                      accent: isSelected ? p.accent : p.accentDeep,
                    ),
                    const SizedBox(width: 5),
                  ],
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 110),
                    style: TextStyle(
                      fontFamily: PixelFont.family,
                      fontFamilyFallback: PixelFont.fallback,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? p.panel : p.ink,
                    ),
                    child: Text(
                      s.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.inkFaint, width: PixelSize.border),
      ),
      child: Row(children: children),
    );
  }
}

class PixelCheckbox extends StatefulWidget {
  const PixelCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.size = 18,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final double size;

  @override
  State<PixelCheckbox> createState() => _PixelCheckboxState();
}

class _PixelCheckboxState extends State<PixelCheckbox> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final enabled = widget.onChanged != null;
    return Semantics(
      checked: widget.value,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? () => widget.onChanged!(!widget.value) : null,
        onHover: enabled ? (v) => setState(() => _hover = v) : null,
        canRequestFocus: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        hoverColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.value ? p.ink : p.panel,
            border: Border.all(
              color: _hover ? p.accent : p.border,
              width: PixelSize.border,
            ),
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: widget.value ? 1 : 0),
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            builder: (context, progress, _) => CustomPaint(
              painter: _CheckPainter(color: p.panel, progress: progress),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({required this.color, this.progress = 1});
  final Color color;
  final double progress;

  static const _points = [
    (2, 6),
    (3, 7),
    (4, 8),
    (5, 7),
    (6, 6),
    (7, 5),
    (8, 4),
    (9, 3),
    (10, 2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 12;
    final paint = Paint()
      ..isAntiAlias = false
      ..color = color;
    final count = (_points.length * progress.clamp(0.0, 1.0)).ceil().clamp(
      0,
      _points.length,
    );
    for (var i = 0; i < count; i++) {
      final (x, y) = _points[i];
      canvas.drawRect(Rect.fromLTWH(x * unit, y * unit, unit, unit), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progress != progress;
}

class PixelSwitch extends StatefulWidget {
  const PixelSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.width = 42,
    this.height = 22,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final double width;
  final double height;

  @override
  State<PixelSwitch> createState() => _PixelSwitchState();
}

class _PixelSwitchState extends State<PixelSwitch> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final enabled = widget.onChanged != null;
    final knob = widget.height - 8;
    return Semantics(
      toggled: widget.value,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? () => widget.onChanged!(!widget.value) : null,
        onHover: enabled ? (v) => setState(() => _hover = v) : null,
        canRequestFocus: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        hoverColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          width: widget.width,
          height: widget.height,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: widget.value ? p.accent : p.panelAlt,
            border: Border.all(
              color: _hover ? p.ink : p.border,
              width: PixelSize.border,
            ),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 110),
            curve: Curves.linear,
            alignment: widget.value
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              width: knob,
              height: knob,
              color: widget.value ? p.ink : p.inkFaint,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 滑块 / 进度
// ============================================================================

class PixelSlider extends StatelessWidget {
  const PixelSlider({
    super.key,
    required this.value,
    required this.max,
    required this.onChanged,
    this.min = 0,
    this.divisions,
    this.color,
  });

  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double>? onChanged;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 10,
        trackShape: _PixelTrackShape(
          border: p.border,
          active: color ?? p.accent,
          inactive: p.panelAlt,
        ),
        thumbShape: _PixelThumbShape(border: p.ink, fill: color ?? p.accent),
        overlayShape: SliderComponentShape.noOverlay,
        tickMarkShape: _PixelTickMarkShape(color: p.inkFaint),
        activeTickMarkColor: p.accentSoft,
        inactiveTickMarkColor: p.inkFaint,
      ),
      child: SizedBox(
        height: 34,
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _PixelTrackShape extends SliderTrackShape {
  const _PixelTrackShape({
    required this.border,
    required this.active,
    required this.inactive,
  });

  final Color border;
  final Color active;
  final Color inactive;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final height = sliderTheme.trackHeight ?? 10;
    return Rect.fromLTWH(
      offset.dx + 2,
      offset.dy + (parentBox.size.height - height) / 2,
      parentBox.size.width - 4,
      height,
    );
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final paint = Paint()..isAntiAlias = false;
    canvasFill(context.canvas, rect, border);
    final inner = rect.deflate(PixelSize.border);
    canvasFill(context.canvas, inner, inactive);
    final activeRect = Rect.fromLTRB(
      inner.left,
      inner.top,
      thumbCenter.dx.clamp(inner.left, inner.right),
      inner.bottom,
    );
    canvasFill(context.canvas, activeRect, active);
    // 轨道上的刻度（10px 一格）。
    paint.color = border.withValues(alpha: 0.18);
    for (var x = inner.left + 10; x < inner.right; x += 10) {
      context.canvas.drawRect(
        Rect.fromLTWH(x, inner.top, 1, inner.height),
        paint,
      );
    }
  }

  void canvasFill(Canvas canvas, Rect rect, Color color) {
    canvas.drawRect(
      rect,
      Paint()
        ..isAntiAlias = false
        ..color = color,
    );
  }

  @override
  bool get isRounded => false;
}

class _PixelThumbShape extends SliderComponentShape {
  const _PixelThumbShape({required this.border, required this.fill});

  final Color border;
  final Color fill;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(12, 20);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final rect = Rect.fromCenter(center: center, width: 12, height: 20);
    final paint = Paint()..isAntiAlias = false;
    paint.color = border;
    context.canvas.drawRect(rect, paint);
    paint.color = fill;
    context.canvas.drawRect(rect.deflate(2), paint);
    paint.color = Colors.white.withValues(alpha: 0.35);
    context.canvas.drawRect(
      Rect.fromLTWH(rect.left + 2, rect.top + 2, 2, 4),
      paint,
    );
  }
}

class _PixelTickMarkShape extends SliderTickMarkShape {
  const _PixelTickMarkShape({required this.color});

  final Color color;

  @override
  Size getPreferredSize({
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
  }) => const Size(1, 1);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    bool isEnabled = false,
  }) {
    context.canvas.drawRect(
      Rect.fromLTWH(center.dx.floorToDouble(), center.dy - 1, 1, 2),
      Paint()
        ..isAntiAlias = false
        ..color = color.withValues(alpha: 0.65),
    );
  }
}

class PixelProgressBar extends StatelessWidget {
  const PixelProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 10,
  });

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value.clamp(0.0, 1.0).toDouble()),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, animated, _) => CustomPaint(
          painter: _ProgressPainter(
            value: animated,
            border: p.border,
            track: p.panelAlt,
            fill: color ?? p.accent,
          ),
        ),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  const _ProgressPainter({
    required this.value,
    required this.border,
    required this.track,
    required this.fill,
  });

  final double value;
  final Color border;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, paint..color = border);
    final inner = (Offset.zero & size).deflate(2);
    canvas.drawRect(inner, paint..color = track);
    if (value > 0) {
      canvas.drawRect(
        Rect.fromLTWH(inner.left, inner.top, inner.width * value, inner.height),
        paint..color = fill,
      );
    }
    paint.color = border.withValues(alpha: 0.18);
    for (var x = inner.left + 6; x < inner.right; x += 6) {
      canvas.drawRect(Rect.fromLTWH(x, inner.top, 1, inner.height), paint);
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.border != border ||
      oldDelegate.track != track ||
      oldDelegate.fill != fill;
}

// ============================================================================
// 文本 / 表格
// ============================================================================

class PixelInfoRow {
  const PixelInfoRow(
    this.label,
    this.value, {
    this.icon,
    this.mono = false,
    this.valueColor,
    this.trailing,
  });

  final String label;
  final String value;
  final PixelGlyphData? icon;
  final bool mono;
  final Color? valueColor;
  final Widget? trailing;
}

/// 信息表：对齐官网 `.ctbl`（标签后跟 `：`，值左对齐，行间 1px 细线）。
class PixelInfoTable extends StatelessWidget {
  const PixelInfoTable({super.key, required this.rows, this.labelWidth = 86});

  final List<PixelInfoRow> rows;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (rows[i].icon != null) ...[
                  PixelGlyph(rows[i].icon!, size: 16),
                  const SizedBox(width: 4),
                ],
                SizedBox(
                  width: labelWidth,
                  child: Text(
                    rows[i].label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: p.inkSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    rows[i].value,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: rows[i].mono
                          ? PixelFont.mono
                          : PixelFont.family,
                      fontFamilyFallback: PixelFont.fallback,
                      fontSize: 12,
                      height: 1.5,
                      color: rows[i].valueColor ?? p.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (rows[i].trailing != null) ...[
                  const SizedBox(width: 4),
                  rows[i].trailing!,
                ],
              ],
            ),
          ),
          if (i != rows.length - 1)
            Container(height: 1, color: p.border.withValues(alpha: 0.16)),
        ],
      ],
    );
  }
}

class PixelCallout extends StatelessWidget {
  const PixelCallout({
    super.key,
    required this.message,
    this.icon = PixelIcons.info,
    this.tone = PixelBadgeTone.link,
    this.title,
  });

  final String message;
  final PixelGlyphData icon;
  final PixelBadgeTone tone;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final accent = switch (tone) {
      PixelBadgeTone.accent => p.accentDeep,
      PixelBadgeTone.link => p.link,
      PixelBadgeTone.danger => p.danger,
      PixelBadgeTone.success => p.success,
      PixelBadgeTone.ink => p.ink,
      PixelBadgeTone.neutral => p.inkSoft,
    };
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        border: Border(
          left: BorderSide(color: accent, width: 4),
          top: BorderSide(color: accent.withValues(alpha: 0.35), width: 1),
          right: BorderSide(color: accent.withValues(alpha: 0.35), width: 1),
          bottom: BorderSide(color: accent.withValues(alpha: 0.35), width: 1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PixelGlyph(icon, size: 16, color: accent, accent: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: TextStyle(
                      fontFamily: PixelFont.family,
                      fontFamilyFallback: PixelFont.fallback,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                if (title != null) const SizedBox(height: 2),
                Text(
                  message,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: p.ink, height: 1.65),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PixelLink extends StatefulWidget {
  const PixelLink(this.label, {super.key, this.onTap, this.color});

  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  State<PixelLink> createState() => _PixelLinkState();
}

class _PixelLinkState extends State<PixelLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final c = _hover ? p.accentDeep : (widget.color ?? p.link);
    return Semantics(
      link: true,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (v) => setState(() => _hover = v),
        mouseCursor: SystemMouseCursors.click,
        hoverColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 100),
          style: TextStyle(
            fontFamily: PixelFont.family,
            fontFamilyFallback: PixelFont.fallback,
            fontSize: 12,
            color: c,
            decoration: TextDecoration.underline,
            decorationColor: c.withValues(alpha: 0.45),
          ),
          child: Text(widget.label),
        ),
      ),
    );
  }
}

// ============================================================================
// 折叠 / 标签页
// ============================================================================

class PixelExpansion extends StatefulWidget {
  const PixelExpansion({
    super.key,
    required this.header,
    required this.child,
    this.initiallyExpanded = false,
    this.headerColor,
  });

  final Widget header;
  final Widget child;
  final bool initiallyExpanded;
  final Color? headerColor;

  @override
  State<PixelExpansion> createState() => _PixelExpansionState();
}

class _PixelExpansionState extends State<PixelExpansion> {
  late bool _open = widget.initiallyExpanded;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          onHover: (v) => setState(() => _hover = v),
          mouseCursor: SystemMouseCursors.click,
          hoverColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            curve: Curves.easeOut,
            color: _hover ? p.accentSoft : (widget.headerColor ?? p.panelAlt),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(child: widget.header),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: PixelGlyph(
                    PixelIcons.chevronDown,
                    size: 16,
                    color: p.inkSoft,
                    accent: p.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _open
              ? Container(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: p.border, width: 1)),
                  ),
                  child: widget.child,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class PixelTab {
  const PixelTab(this.label, {this.icon});
  final String label;
  final PixelGlyphData? icon;
}

/// 百科页签（MediaWiki 风格）。
class PixelTabs extends StatelessWidget {
  const PixelTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onChanged,
    this.expanded = false,
  });

  final List<PixelTab> tabs;
  final int selected;
  final ValueChanged<int> onChanged;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final row = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (var i = 0; i < tabs.length; i++)
          if (expanded) Expanded(child: _tab(context, i)) else _tab(context, i),
      ],
    );
    final strip = Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.border, width: 2)),
      ),
      child: expanded
          ? row
          : SingleChildScrollView(scrollDirection: Axis.horizontal, child: row),
    );
    return strip;
  }

  Widget _tab(BuildContext context, int i) {
    final p = PixelPalette.of(context);
    final selectedNow = i == selected;
    return InkWell(
      onTap: () => onChanged(i),
      mouseCursor: SystemMouseCursors.click,
      hoverColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selectedNow ? p.topBar : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: selectedNow ? p.accent : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (tabs[i].icon != null) ...[
              PixelGlyph(
                tabs[i].icon!,
                size: 16,
                color: selectedNow ? p.topBarInk : p.inkSoft,
                accent: selectedNow ? p.accent : p.inkSoft,
              ),
              const SizedBox(width: 5),
            ],
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 110),
              style: TextStyle(
                fontFamily: PixelFont.family,
                fontFamilyFallback: PixelFont.fallback,
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: selectedNow ? p.topBarInk : p.inkSoft,
              ),
              child: Text(tabs[i].label),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 输入
// ============================================================================

class PixelTextField extends StatelessWidget {
  const PixelTextField({
    super.key,
    this.controller,
    this.hint,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.onSubmitted,
    this.mono = false,
    this.prefixIcon,
    this.suffix,
    this.readOnly = false,
    this.autofocus = false,
    this.keyboardType,
    this.style,
    this.inputFormatters,
  });

  final TextEditingController? controller;
  final String? hint;
  final int maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool mono;
  final PixelGlyphData? prefixIcon;
  final Widget? suffix;
  final bool readOnly;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextStyle? style;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return TextField(
      controller: controller,
      maxLines: maxLines,
      minLines: minLines,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      readOnly: readOnly,
      autofocus: autofocus,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textAlignVertical: maxLines > 1
          ? TextAlignVertical.top
          : TextAlignVertical.center,
      style:
          style ??
          TextStyle(
            fontFamily: mono ? PixelFont.mono : PixelFont.family,
            fontFamilyFallback: PixelFont.fallback,
            fontSize: 12,
            height: maxLines > 1 ? 1.55 : 1.4,
            color: p.ink,
          ),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: prefixIcon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 10, right: 6),
                child: PixelGlyph(prefixIcon!, size: 16),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: suffix,
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      ),
    );
  }
}

// ============================================================================
// 对话框 / 底部抽屉 / 提示
// ============================================================================

class PixelDialog extends StatelessWidget {
  const PixelDialog({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.subtitle,
    this.actions = const [],
    this.onClose,
    this.maxWidth = 460,
  });

  final String title;
  final Widget child;
  final PixelGlyphData? icon;
  final String? subtitle;
  final List<Widget> actions;
  final VoidCallback? onClose;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: PixelPanel(
          title: title,
          subtitle: subtitle,
          icon: icon ?? PixelIcons.scroll,
          shadow: true,
          trailing: PixelIconButton(
            icon: PixelIcons.close,
            tooltip: '关闭',
            tone: PixelButtonTone.ghost,
            size: PixelButtonSize.small,
            onPressed: onClose ?? () => Navigator.of(context).pop(),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(child: SingleChildScrollView(child: child)),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> showPixelDialog<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  String? subtitle,
  PixelGlyphData? icon,
  List<Widget> actions = const [],
  double maxWidth = 460,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: Colors.black54,
    barrierLabel: '关闭对话框',
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (dialogContext, animation, secondaryAnimation) => PixelDialog(
      title: title,
      subtitle: subtitle,
      icon: icon,
      maxWidth: maxWidth,
      onClose: () => Navigator.of(dialogContext).pop(),
      actions: actions,
      child: child,
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

Future<T?> showPixelSheet<T>({
  required BuildContext context,
  required Widget child,
  bool isScrollControlled = true,
  double maxWidth = 640,
}) {
  final p = PixelPalette.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black54,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    builder: (sheetContext) => Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.9,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: p.paper,
            border: Border(
              top: BorderSide(color: p.accent, width: 4),
              left: BorderSide(color: p.border, width: 2),
              right: BorderSide(color: p.border, width: 2),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  color: p.inkFaint,
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showPixelToast(
  BuildContext context,
  String message, {
  bool error = false,
  PixelGlyphData? icon,
}) {
  final p = PixelPalette.of(context);
  final bg = error ? p.danger : p.ink;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: bg,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: p.accent, width: PixelSize.border),
        ),
        content: Row(
          children: [
            PixelGlyph(
              icon ?? (error ? PixelIcons.warning : PixelIcons.check),
              size: 16,
              color: p.panel,
              accent: p.accent,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: PixelFont.family,
                  fontFamilyFallback: PixelFont.fallback,
                  fontSize: 12,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                  color: p.panel,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
