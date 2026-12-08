import 'package:flutter/material.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_shell.dart';
import 'package:sr2editor/games/sr2/ui/screens/sr2_shell.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';

/// 顶层外壳：只负责选「哪一代」，两代的导航状态与编辑器状态彻底隔离。
///
/// 用 [IndexedStack] 而不是条件渲染，是为了让两代页面都保持存活：
/// 切走再切回来，滚动位置与输入框内容都还在，体验才连贯。
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppDeps.of(context);
    return ListenableBuilder(
      listenable: deps.gameChoice,
      builder: (context, _) {
        final game = deps.gameChoice.value;
        return Scaffold(
          backgroundColor: PixelPalette.of(context).paper,
          body: Column(
            children: [
              _GameSwitcher(deps: deps, current: game),
              Expanded(
                child: IndexedStack(
                  index: game.index,
                  children: const [
                    Sr2GameShell(),
                    Sr1GameShell(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 顶部「一代 / 二代」切换条。
///
/// 单独占一条而不是塞进各代顶栏，是为了让两代顶栏保持原有布局不被挤压。
class _GameSwitcher extends StatelessWidget {
  const _GameSwitcher({required this.deps, required this.current});

  final AppDeps deps;
  final GameChoice current;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.only(top: topInset),
      decoration: BoxDecoration(
        color: p.ink,
        border: Border(bottom: BorderSide(color: p.accent, width: 3)),
      ),
      child: SizedBox(
        height: 34,
        child: Row(
          children: [
            const SizedBox(width: 12),
            PixelGlyph(PixelIcons.book, size: 16, color: p.topBarSoft),
            const SizedBox(width: 6),
            Text(
              '游戏',
              style: TextStyle(
                fontFamily: PixelFont.family,
                fontFamilyFallback: PixelFont.fallback,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.topBarSoft,
              ),
            ),
            const SizedBox(width: 10),
            for (final g in GameChoice.values)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: _GameTab(
                  game: g,
                  selected: g == current,
                  onTap: () => deps.gameChoice.value = g,
                ),
              ),
            const Spacer(),
            // 两代的载入状态并排显示，一眼看清哪边有存档。
            _LoadedBadge(
              label: '二代',
              loaded: deps.controller.hasSave,
            ),
            const SizedBox(width: 6),
            _LoadedBadge(
              label: '一代',
              loaded: deps.sr1Controller.hasSave,
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

class _GameTab extends StatefulWidget {
  const _GameTab({
    required this.game,
    required this.selected,
    required this.onTap,
  });

  final GameChoice game;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_GameTab> createState() => _GameTabState();
}

class _GameTabState extends State<_GameTab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final selected = widget.selected;
    return InkWell(
      onTap: widget.onTap,
      onHover: (v) => setState(() => _hover = v),
      mouseCursor: SystemMouseCursors.click,
      hoverColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? p.accent
              : (_hover
                  ? p.topBarSoft.withValues(alpha: 0.25)
                  : Colors.transparent),
          border: Border.all(
            color: selected ? p.accentSoft : p.topBarSoft,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelGlyph(
              selected ? PixelIcons.check : PixelIcons.grid,
              size: 16,
              color: selected ? p.ink : p.topBarSoft,
            ),
            const SizedBox(width: 5),
            Text(
              widget.game.label,
              style: TextStyle(
                fontFamily: PixelFont.family,
                fontFamilyFallback: PixelFont.fallback,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: selected ? p.ink : p.topBarInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadedBadge extends StatelessWidget {
  const _LoadedBadge({required this.label, required this.loaded});

  final String label;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final color = loaded ? p.success : p.topBarSoft;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 6, height: 6, color: color),
        const SizedBox(width: 4),
        Text(
          '$label ${loaded ? '已载入' : '空'}',
          style: TextStyle(
            fontFamily: PixelFont.family,
            fontFamilyFallback: PixelFont.fallback,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: p.topBarInk,
          ),
        ),
      ],
    );
  }
}
