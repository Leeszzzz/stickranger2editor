/// 每一代的页面外壳：菜单条 + 内容井（主栏 + 右栏）+ 页脚。
///
/// 两代共用同一实现，差异只通过参数传入（导航项、标题、右栏内容、页脚行）。
/// 代际切换器不在这里 —— 它属于 `AppShell` 的页头，位置对应官网
/// `#header_lg` 的 JP/EN 角标。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:sr2editor/app_info.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';
import 'package:sr2editor/shared/ui/site_frame.dart';

class GameSiteShell extends StatelessWidget {
  const GameSiteShell({
    super.key,
    required this.destinations,
    required this.navIndex,
    required this.side,
    required this.footerNote,
  });

  /// 本代的导航项（决定菜单条与页面顺序）。
  final List<SiteNavItem> destinations;

  /// 本代独立的导航索引 —— 两代各一个，互不干扰。
  final ValueNotifier<int> navIndex;

  /// 右栏内容（对应官网 `#middle_ru`），可为空。
  final Widget? side;

  /// 页脚第一行的说明文字。
  final String footerNote;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 880;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: p.paper,
        systemNavigationBarIconBrightness:
            Theme.of(context).brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
      ),
      child: ListenableBuilder(
        listenable: navIndex,
        builder: (context, _) {
          final index = navIndex.value.clamp(0, destinations.length - 1);
          final content = PixelPageSwitcher(
            index: index,
            children: [
              for (final d in destinations)
                Builder(key: ValueKey(d.label), builder: d.builder),
            ],
          );

          return Column(
            children: [
              SiteMenuBar(
                labels: [for (final d in destinations) d.label],
                index: index,
                onSelect: (i) => navIndex.value = i,
              ),
              Expanded(
                child: SiteContentWell(
                  showSide: wide,
                  side: side,
                  child: content,
                ),
              ),
              if (!wide)
                _BottomNav(
                  destinations: destinations,
                  index: index,
                  onSelect: (i) => navIndex.value = i,
                ),
              if (wide)
                SiteFooter(
                  lines: [
                    '$footerNote · Copyright(C) 2006 DAN-BALL · $kAppVersion'
                        ' · 仅供学习与逆向研究',
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 窄屏底部导航：官网没有对应元素，沿用栗色条保持同一视觉体系。
class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.destinations,
    required this.index,
    required this.onSelect,
  });

  final List<SiteNavItem> destinations;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Container(
      color: p.topBar,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _BottomItem(
                    destination: destinations[i],
                    selected: i == index,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final SiteNavItem destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final fg = selected ? p.topBarInk : p.topBarSoft;
    return InkWell(
      onTap: onTap,
      mouseCursor: SystemMouseCursors.click,
      hoverColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: selected ? p.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PixelGlyph(destination.icon, size: 16, color: fg, accent: fg),
            const SizedBox(height: 2),
            Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: PixelFont.family,
                fontFamilyFallback: PixelFont.fallback,
                fontSize: 12,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
