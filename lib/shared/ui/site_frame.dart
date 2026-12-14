/// dan-ball.jp 官网形制的外壳三段式：页头 / 菜单条 / 内容井 / 页脚。
///
/// 底色与纹理**全部使用官网原素材**，不再自绘：
///
/// | 区块 | 官方底色 | 官方贴图 |
/// |---|---|---|
/// | `header` / `footer` | `#600` | `menu_bg.png`（60×30 栗色噪点） |
/// | `#menu` | `#F4BB25` | `btn_bg.png`（60×25 琥珀格纹） |
/// | `#middle` | `#F2BD6B` | `main_bg.png`（64×64 橙棕斜纹） |
/// | 菜单悬停下划 | — | `underline_hover.png` / `_active.png` |
///
/// 贴图从官网 `style.css` 的 `url(data:...)` 中提取，见 `tool/png_tool.py`。
/// 铺贴方式用 `ImageRepeat.repeat`（官网是 `background-repeat` 默认平铺）。
///
/// 本编辑器把官网的「JP / EN 语言切换」换成「一代 / 二代」代际切换 ——
/// 位置、尺寸、形制一致，语义也对应（同一站点的两套内容）。
library;

import 'package:flutter/material.dart';

import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';

/// 官方贴图路径。
abstract final class SiteTexture {
  /// 栗色噪点底（页头 / 页脚）。
  static const menuBg = 'assets/site/menu_bg.png';

  /// 琥珀格纹（菜单条）。
  static const btnBg = 'assets/site/btn_bg.png';

  /// 橙棕斜纹（内容井）。
  static const mainBg = 'assets/site/main_bg.png';

  /// 菜单项常态下划。
  static const underline = 'assets/site/underline_normal_strip.png';

  /// 菜单项悬停下划。
  static const underlineHover = 'assets/site/underline_hover_strip.png';

  /// 菜单项当前项下划。
  static const underlineActive = 'assets/site/underline_active_strip.png';
}

/// 菜单条上的一项。
class SiteNavItem {
  const SiteNavItem(this.label, this.icon, this.builder);

  final String label;
  final PixelGlyphData icon;
  final WidgetBuilder builder;
}

/// 用官方贴图平铺作底的容器（对应官网 `background:#xxx url(...) repeat`）。
class SiteTextureBox extends StatelessWidget {
  const SiteTextureBox({
    super.key,
    required this.asset,
    required this.fallback,
    required this.child,
  });

  /// 贴图资源路径。
  final String asset;

  /// 贴图加载前/失败时的底色（官网同时也声明了背景色）。
  final Color fallback;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // 官网贴图是 1x 像素素材，必须按原始像素比铺贴，否则会被缩放糊掉。
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fallback,
        image: DecorationImage(
          image: AssetImage(asset),
          repeat: ImageRepeat.repeat,
          filterQuality: FilterQuality.none,
          scale: 1.0,
        ),
      ),
      child: child,
    );
  }
}

// ============================================================================
// 页头
// ============================================================================

/// 官网 `header`：栗色噪点底 + 金色站名 + 右下角切换器。
///
/// 官网这里还有一个 logo 图；本站不使用它（会与编辑器标题抢视觉重心），
/// 只保留 `h1` 金字与 `#hcmt` 副标题的排布。
class SiteHeader extends StatelessWidget {
  const SiteHeader({
    super.key,
    required this.title,
    required this.switcher,
    this.compact = false,
  });

  /// 站名（对应官网 `h1`：`Free game site 'DAN-BALL'`）。
  final String title;

  /// 右下角切换器（对应官网 `#header_lg` 的 JP/EN）。
  final Widget switcher;

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return SiteTextureBox(
      asset: SiteTexture.menuBg,
      fallback: p.topBar,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: PixelSize.siteMaxWidth),
          child: SizedBox(
            height: compact ? 44 : 48,
            child: Stack(
              children: [
                Positioned(
                  left: 8,
                  top: 0,
                  bottom: 0,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontFamily: PixelFont.family,
                        fontFamilyFallback: PixelFont.fallback,
                        fontSize: compact ? 14 : 18,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: p.topBarInk,
                      ),
                    ),
                  ),
                ),
                // #header_lg：右下角切换器。
                Positioned(
                  right: 8,
                  top: 0,
                  bottom: 0,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: switcher,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 菜单条
// ============================================================================

/// 官网 `#menu`：琥珀格纹底，菜单项 16px 粗体栗色。
class SiteMenuBar extends StatelessWidget {
  const SiteMenuBar({
    super.key,
    required this.labels,
    required this.index,
    required this.onSelect,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return SiteTextureBox(
      asset: SiteTexture.btnBg,
      fallback: p.accent,
      child: Container(
        height: PixelSize.menuBarHeight,
        decoration: BoxDecoration(
          // 官网 #menu 顶部有一条 1px 深色描边。
          border: Border(
            top: BorderSide(color: p.topBar, width: 1),
            bottom: BorderSide(color: p.topBar, width: 1),
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: PixelSize.siteMaxWidth),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      _MenuItem(
                        label: labels[i],
                        selected: i == index,
                        onTap: () => onSelect(i),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatefulWidget {
  const _MenuItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_MenuItem> createState() => _MenuItemState();
}

class _MenuItemState extends State<_MenuItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final selected = widget.selected;
    // 官网 .menu_a：常态栗色字；悬停 `color:#fff` + 深色下划贴图；
    // 当前项 `color:#f4c572` + `background-position:0 -56px`。
    final fg = selected
        ? const Color(0xFFF4C572)
        : (_hover ? Colors.white : p.topBar);
    final showUnderline = selected || _hover;
    return InkWell(
      onTap: widget.onTap,
      onHover: (v) => setState(() => _hover = v),
      mouseCursor: SystemMouseCursors.click,
      hoverColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      child: Container(
        height: PixelSize.menuBarHeight,
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          // 官网 `.menu_a:hover` 是「深色块 + 底部锯齿下划」。
          // 这里上方用纯 #600 填充，底部单独铺官方锯齿条（6px），
          // 不能整块平铺 43px 的贴图 —— 那会在文字四周形成杂色框。
          color: showUnderline ? p.topBar : Colors.transparent,
        ),
        foregroundDecoration: showUnderline
            ? BoxDecoration(
                image: DecorationImage(
                  image: AssetImage(
                    selected
                        ? SiteTexture.underlineActive
                        : SiteTexture.underlineHover,
                  ),
                  repeat: ImageRepeat.repeatX,
                  alignment: Alignment.bottomCenter,
                  filterQuality: FilterQuality.none,
                  scale: 1.0,
                ),
              )
            : null,
        alignment: Alignment.center,
        child: Text(
          widget.label,
          style: TextStyle(
            fontFamily: PixelFont.family,
            fontFamilyFallback: PixelFont.fallback,
            fontSize: 14,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 内容井
// ============================================================================

/// 官网 `#middle`：橙棕斜纹底，1064px 居中，主栏 + 300px 右栏。
class SiteContentWell extends StatelessWidget {
  const SiteContentWell({
    super.key,
    required this.child,
    this.side,
    this.showSide = true,
  });

  final Widget child;

  /// 右栏内容（对应官网 `#middle_ru`）。
  final Widget? side;
  final bool showSide;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return SiteTextureBox(
      asset: SiteTexture.mainBg,
      fallback: p.paperAlt,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: PixelSize.siteMaxWidth),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 官网 #middle 有 `padding:0 12px`。
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(12, 8, showSide ? 0 : 12, 0),
                  child: child,
                ),
              ),
              if (showSide && side != null)
                SizedBox(
                  width: PixelSize.sideColumnWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: SingleChildScrollView(child: side),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 右栏小组件（对齐官网 `.si_ttl` / `.si_box`）
// ============================================================================

/// 官网右栏条目：标题行底部 1px 砖红线，正文一行。
class SiteSidePanel extends StatelessWidget {
  const SiteSidePanel({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 1),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.border, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '- $title -',
                    style: TextStyle(
                      fontFamily: PixelFont.family,
                      fontFamilyFallback: PixelFont.fallback,
                      fontSize: 12,
                      height: 1.6,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.only(top: 4), child: child),
        ],
      ),
    );
  }
}

// ============================================================================
// 页脚
// ============================================================================

/// 官网 `footer`：栗色噪点底，`#EEB160` 细节字。
class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key, required this.lines});

  /// 每行是一组可点击的文字（官网 `Terms of Use / Q&A / ...`）。
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return SiteTextureBox(
      asset: SiteTexture.menuBg,
      fallback: p.topBar,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: PixelSize.siteMaxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final line in lines)
                  Text(
                    line,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: PixelFont.family,
                      fontFamilyFallback: PixelFont.fallback,
                      fontSize: 12,
                      height: 1.5,
                      color: p.topBarSoft,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
