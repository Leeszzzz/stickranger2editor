/// 一代（Stick Ranger）的应用外壳。
///
/// 结构与二代保持一致（顶栏 + 侧栏 / 底栏 + 页面切换），
/// 但导航项按一代存档里真实存在的字段设计：
/// 导入导出、总览、角色、背包、进度。
///
/// 一代没有「数据源」页 —— 游戏已停更，数据内置在 assets 里。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sr2editor/app_info.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_overview_screen.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_party_screen.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_inventory_screen.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_stages_screen.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_save_screen.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/common.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';

class Sr1NavDestination {
  const Sr1NavDestination(
    this.label,
    this.shortLabel,
    this.icon,
    this.builder,
  );

  final String label;
  final String shortLabel;
  final PixelGlyphData icon;
  final WidgetBuilder builder;
}

class Sr1GameShell extends StatelessWidget {
  const Sr1GameShell({super.key});

  static final List<Sr1NavDestination> _destinations = [
    Sr1NavDestination(
      '导入/导出',
      '存档',
      PixelIcons.save,
      (_) => const Sr1SaveScreen(),
    ),
    Sr1NavDestination(
      '总览',
      '总览',
      PixelIcons.grid,
      (_) => const Sr1OverviewScreen(),
    ),
    Sr1NavDestination(
      '队伍',
      '队伍',
      PixelIcons.person,
      (_) => const Sr1PartyScreen(),
    ),
    Sr1NavDestination(
      '背包',
      '背包',
      PixelIcons.bag,
      (_) => const Sr1InventoryScreen(),
    ),
    Sr1NavDestination(
      '关卡进度',
      '关卡',
      PixelIcons.trophy,
      (_) => const Sr1StagesScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final deps = AppDeps.of(context);
    final controller = deps.sr1Controller;
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= PixelLayout.wide;

    return Sr1Scope(
      controller: controller,
      child: ListenableBuilder(
        listenable: deps.sr1NavIndex,
        builder: (context, _) {
          final index =
              deps.sr1NavIndex.value.clamp(0, _destinations.length - 1);

          final content = PixelPageSwitcher(
            index: index,
            children: [
              for (final d in _destinations)
                Builder(key: ValueKey(d.label), builder: d.builder),
            ],
          );

          return Scaffold(
            backgroundColor: PixelPalette.of(context).paper,
            body: PixelPaperBackground(
              child: Column(
                children: [
                  _Sr1TopBar(deps: deps, compact: !wide),
                  Expanded(
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Sr1Sidebar(
                                destinations: _destinations,
                                index: index,
                                onSelect: (i) => deps.sr1NavIndex.value = i,
                              ),
                              Expanded(child: content),
                            ],
                          )
                        : content,
                  ),
                  if (!wide)
                    _Sr1BottomNav(
                      destinations: _destinations,
                      index: index,
                      onSelect: (i) => deps.sr1NavIndex.value = i,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// 顶栏
// ============================================================================

class _Sr1TopBar extends StatelessWidget {
  const _Sr1TopBar({required this.deps, required this.compact});

  final AppDeps deps;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: p.paper,
        systemNavigationBarIconBrightness:
            Theme.of(context).brightness == Brightness.light
                ? Brightness.dark
                : Brightness.light,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: p.topBar,
          border: Border(bottom: BorderSide(color: p.accent, width: 4)),
          boxShadow: [
            BoxShadow(
              color: p.shadow,
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: SizedBox(
          height: compact ? 56 : 68,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 20),
            child: Row(
              children: [
                Container(
                  width: compact ? 36 : 44,
                  height: compact ? 36 : 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.topBar,
                    border: Border.all(color: p.topBarSoft, width: 2),
                  ),
                  child: PixelGlyph(
                    PixelIcons.logo,
                    size: compact ? 24 : 32,
                    color: p.topBarInk,
                    accent: p.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SR EDITOR',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: PixelFont.family,
                          fontFamilyFallback: PixelFont.fallback,
                          fontSize: 24,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: compact ? 1.0 : 2.0,
                          color: p.topBarInk,
                        ),
                      ),
                      if (!compact)
                        Text(
                          'STICK RANGER · 一代存档编辑器',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: PixelFont.family,
                            fontFamilyFallback: PixelFont.fallback,
                            fontSize: 12,
                            height: 1.4,
                            letterSpacing: 1.4,
                            color: p.topBarSoft,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ListenableBuilder(
                  listenable: deps.sr1Controller,
                  builder: (context, _) => _Sr1SaveStatus(
                    loaded: deps.sr1Controller.hasSave,
                    compact: compact,
                  ),
                ),
                const SizedBox(width: 8),
                const _Sr1ThemeMenu(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Sr1SaveStatus extends StatelessWidget {
  const _Sr1SaveStatus({required this.loaded, required this.compact});

  final bool loaded;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final color = loaded ? p.success : p.topBarSoft;
    return Tooltip(
      message: loaded ? '存档已载入' : '尚未载入存档',
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 7, vertical: 5),
        decoration: BoxDecoration(
          border: Border.all(color: p.topBarSoft, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 6, height: 6, color: color),
            if (!compact) ...[
              const SizedBox(width: 5),
              Text(
                loaded ? '已载入' : '未载入',
                style: TextStyle(
                  fontFamily: PixelFont.family,
                  fontFamilyFallback: PixelFont.fallback,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.topBarInk,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Sr1ThemeMenu extends StatelessWidget {
  const _Sr1ThemeMenu();

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final settings = AppDeps.of(context).settings;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final icon = switch (settings.themeMode) {
          ThemeMode.light => PixelIcons.sun,
          ThemeMode.dark => PixelIcons.moon,
          ThemeMode.system => PixelIcons.monitor,
        };
        return PopupMenuButton<ThemeMode>(
          tooltip: '主题模式',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 8),
          color: p.panel,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: p.border, width: 2),
          ),
          onSelected: settings.setThemeMode,
          itemBuilder: (context) => [
            _item(context, ThemeMode.light, '浅色模式', PixelIcons.sun),
            _item(context, ThemeMode.dark, '深色模式', PixelIcons.moon),
            _item(context, ThemeMode.system, '跟随系统', PixelIcons.monitor),
          ],
          child: Container(
            width: 36,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.topBar,
              border: Border.all(color: p.topBarSoft, width: 2),
            ),
            child: PixelGlyph(
              icon,
              key: ValueKey(icon),
              size: 16,
              color: p.topBarInk,
              accent: p.accent,
            ),
          ),
        );
      },
    );
  }

  PopupMenuItem<ThemeMode> _item(
    BuildContext context,
    ThemeMode mode,
    String label,
    PixelGlyphData icon,
  ) {
    final p = PixelPalette.of(context);
    final selected = AppDeps.of(context).settings.themeMode == mode;
    return PopupMenuItem<ThemeMode>(
      value: mode,
      height: 36,
      child: Row(
        children: [
          PixelGlyph(
            icon,
            size: 16,
            color: selected ? p.accentDeep : p.inkSoft,
            accent: selected ? p.accent : p.inkSoft,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: PixelFont.family,
              fontFamilyFallback: PixelFont.fallback,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? p.ink : p.inkSoft,
            ),
          ),
          const Spacer(),
          if (selected) PixelGlyph(PixelIcons.check, size: 16, color: p.accentDeep),
        ],
      ),
    );
  }
}

// ============================================================================
// 侧栏 / 底栏
// ============================================================================

class _Sr1Sidebar extends StatelessWidget {
  const _Sr1Sidebar({
    required this.destinations,
    required this.index,
    required this.onSelect,
  });

  final List<Sr1NavDestination> destinations;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final controller = AppDeps.of(context).sr1Controller;
    return Container(
      width: 228,
      decoration: BoxDecoration(
        color: p.paperAlt,
        border: Border(right: BorderSide(color: p.border, width: 2)),
      ),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PixelSectionLabel('导 航'),
              const SizedBox(height: 8),
              for (var i = 0; i < destinations.length; i++) ...[
                _Sr1NavItem(
                  destination: destinations[i],
                  selected: i == index,
                  onTap: () => onSelect(i),
                ),
                const SizedBox(height: 4),
              ],
              const SizedBox(height: 12),
              PixelDivider(color: p.border.withValues(alpha: 0.35)),
              const SizedBox(height: 12),
              const PixelSectionLabel('存 档'),
              const SizedBox(height: 8),
              PixelInfoTable(
                labelWidth: 52,
                rows: [
                  PixelInfoRow(
                    '状态',
                    controller.hasSave ? '已载入' : '未载入',
                    valueColor: controller.hasSave ? p.success : p.inkFaint,
                  ),
                  if (controller.hasSave)
                    PixelInfoRow('等级', '${controller.level}', mono: true),
                  if (controller.hasSave)
                    PixelInfoRow('金币', formatInt(controller.gold), mono: true),
                  if (controller.hasSave)
                    PixelInfoRow(
                      '点数',
                      '${controller.actualPoints}/${controller.expectedPoints}',
                      mono: true,
                      valueColor:
                          controller.pointsBalanced ? p.success : p.danger,
                    ),
                  const PixelInfoRow('数据', '内置（已停更）'),
                  const PixelInfoRow('版本', kAppVersion, mono: true),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: p.border.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        PixelGlyph(PixelIcons.lock, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          '本地离线',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '一代已停更，数据内置；全程不联网。',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: p.inkSoft,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PixelGlyph(
                    PixelIcons.info,
                    size: 16,
                    color: p.inkFaint,
                    accent: p.accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '仅供学习与逆向研究，请支持正版游戏。',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: p.inkFaint,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sr1NavItem extends StatefulWidget {
  const _Sr1NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final Sr1NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_Sr1NavItem> createState() => _Sr1NavItemState();
}

class _Sr1NavItemState extends State<_Sr1NavItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final selected = widget.selected;
    final fg = selected ? p.panel : p.ink;
    return InkWell(
      onTap: widget.onTap,
      onHover: (v) => setState(() => _hover = v),
      mouseCursor: SystemMouseCursors.click,
      hoverColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        height: 38,
        decoration: BoxDecoration(
          color:
              selected ? p.ink : (_hover ? p.accentSoft : Colors.transparent),
          border: Border.all(
            color: selected ? p.ink : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              width: 4,
              height: 38,
              color: selected ? p.accent : Colors.transparent,
            ),
            const SizedBox(width: 8),
            PixelGlyph(
              widget.destination.icon,
              size: 16,
              color: selected ? p.accent : p.inkSoft,
              accent: selected ? p.accent : p.inkSoft,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: PixelFont.family,
                  fontFamilyFallback: PixelFont.fallback,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sr1BottomNav extends StatelessWidget {
  const _Sr1BottomNav({
    required this.destinations,
    required this.index,
    required this.onSelect,
  });

  final List<Sr1NavDestination> destinations;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.paperAlt,
        border: Border(top: BorderSide(color: p.border, width: 2)),
        boxShadow: [
          BoxShadow(color: p.shadow, offset: const Offset(0, -2), blurRadius: 0),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _Sr1BottomItem(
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

class _Sr1BottomItem extends StatelessWidget {
  const _Sr1BottomItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final Sr1NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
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
              width: 3,
            ),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PixelGlyph(
              destination.icon,
              size: 16,
              color: selected ? p.accentDeep : p.inkSoft,
              accent: selected ? p.accent : p.inkSoft,
            ),
            const SizedBox(height: 4),
            Text(
              destination.shortLabel,
              style: TextStyle(
                fontFamily: PixelFont.family,
                fontFamilyFallback: PixelFont.fallback,
                fontSize: 12,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: selected ? p.ink : p.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
