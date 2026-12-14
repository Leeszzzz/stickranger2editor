import 'package:flutter/material.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_shell.dart';
import 'package:sr2editor/games/sr2/ui/screens/sr2_shell.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/site_frame.dart';

/// 顶层外壳：页头（含代际切换）+ 两代页面堆栈。
///
/// 布局对着 dan-ball.jp 官网来：
///
/// ```
/// ┌──────────────────────────────────────────────┐
/// │ #header  栗色 #600，金字 #F3C701     [一代][二代] │  ← 官网此处是 JP/EN
/// ├──────────────────────────────────────────────┤
/// │ #menu    琥珀 #F4BB25  存档 总览 角色 背包 ...  │
/// ├──────────────────────────────────────────────┤
/// │ #middle  橙棕 #F2BD6B ┌ 主栏 ┐ ┌ 右栏 300px ┐ │
/// ├──────────────────────────────────────────────┤
/// │ footer   栗色 #600 / #EEB160                 │
/// └──────────────────────────────────────────────┘
/// ```
///
/// 用 [IndexedStack] 而不是条件渲染，是为了让两代页面都保持存活：
/// 切走再切回来，滚动位置与输入框内容都还在。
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
              SiteHeader(
                title: 'STICK RANGER EDITOR',
                switcher: _GameSwitcher(deps: deps, current: game),
                compact: MediaQuery.sizeOf(context).width < 640,
              ),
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

/// 代际切换器：占据官网 `#header_lg`（JP / EN 国旗）的位置与尺寸。
///
/// 官网是两个 17×15 的小旗子并排；这里换成两枚小胶囊，
/// 选中项用琥珀填充，未选中只留描边 —— 与官网 `.bt_v` 的反色逻辑一致。
class _GameSwitcher extends StatelessWidget {
  const _GameSwitcher({required this.deps, required this.current});

  final AppDeps deps;
  final GameChoice current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final g in GameChoice.values)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: _GameChip(
              label: g.label,
              loaded: switch (g) {
                GameChoice.sr1 => deps.sr1Controller.hasSave,
                GameChoice.sr2 => deps.controller.hasSave,
              },
              selected: g == current,
              onTap: () => deps.gameChoice.value = g,
            ),
          ),
      ],
    );
  }
}

class _GameChip extends StatefulWidget {
  const _GameChip({
    required this.label,
    required this.loaded,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool loaded;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_GameChip> createState() => _GameChipState();
}

class _GameChipState extends State<_GameChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final selected = widget.selected;
    final fg = selected
        ? p.topBar
        : (_hover ? p.topBar : p.topBarInk);
    final bg = selected ? p.accent : Colors.transparent;
    return Tooltip(
      message: widget.loaded ? '${widget.label}：存档已载入' : '${widget.label}：空',
      child: InkWell(
        onTap: widget.onTap,
        onHover: (v) => setState(() => _hover = v),
        mouseCursor: SystemMouseCursors.click,
        hoverColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        customBorder: const StadiumBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          height: 22,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: _hover && !selected ? p.accent : bg,
            borderRadius: BorderRadius.circular(PixelSize.pill),
            border: Border.all(
              color: selected ? p.accent : p.topBarSoft,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 有存档的代际挂一个实心小点，一眼看清哪边已载入。
              if (widget.loaded) ...[
                Container(
                  width: 5,
                  height: 5,
                  color: selected ? p.topBar : p.accent,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: PixelFont.family,
                  fontFamilyFallback: PixelFont.fallback,
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
