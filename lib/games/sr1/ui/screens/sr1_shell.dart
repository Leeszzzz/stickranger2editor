/// 一代（Stick Ranger）的应用外壳。
///
/// 与二代共用 [GameSiteShell] 的官网形制布局，只是导航项与右栏内容不同：
/// 一代没有「数据源」页 —— 游戏已停更，数据内置在 assets 里，
/// 右栏改为展示点数守恒状态（一代最关键的防卡死条件）。
library;

import 'package:flutter/material.dart';

import 'package:sr2editor/app_info.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_inventory_screen.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_overview_screen.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_party_screen.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_save_screen.dart';
import 'package:sr2editor/games/sr1/ui/screens/sr1_stages_screen.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/common.dart';
import 'package:sr2editor/shared/ui/game_shell.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';
import 'package:sr2editor/shared/ui/site_frame.dart';

class Sr1GameShell extends StatelessWidget {
  const Sr1GameShell({super.key});

  static final List<SiteNavItem> _destinations = [
    SiteNavItem('导入/导出', PixelIcons.save, (_) => const Sr1SaveScreen()),
    SiteNavItem('总览', PixelIcons.grid, (_) => const Sr1OverviewScreen()),
    SiteNavItem('队伍', PixelIcons.person, (_) => const Sr1PartyScreen()),
    SiteNavItem('背包', PixelIcons.bag, (_) => const Sr1InventoryScreen()),
    SiteNavItem('关卡进度', PixelIcons.trophy, (_) => const Sr1StagesScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final deps = AppDeps.of(context);
    return Sr1Scope(
      controller: deps.sr1Controller,
      child: GameSiteShell(
        destinations: _destinations,
        navIndex: deps.sr1NavIndex,
        side: _Sr1SideColumn(deps: deps),
        footerNote: 'Stick Ranger 存档编辑器 · 数据内置（游戏已停更）',
      ),
    );
  }
}

/// 一代右栏：存档概要 + 三条等式校验的实时状态。
class _Sr1SideColumn extends StatelessWidget {
  const _Sr1SideColumn({required this.deps});

  final AppDeps deps;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final c = deps.sr1Controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SiteSidePanel(
            title: '存档状态',
            child: PixelInfoTable(
              labelWidth: 56,
              rows: [
                PixelInfoRow(
                  '状态',
                  c.hasSave ? '已载入' : '未载入',
                  valueColor: c.hasSave ? p.success : p.inkFaint,
                ),
                if (c.hasSave) PixelInfoRow('等级', '${c.level}', mono: true),
                if (c.hasSave)
                  PixelInfoRow('金币', formatInt(c.gold), mono: true),
                if (c.hasSave)
                  PixelInfoRow(
                    '点数',
                    '${c.actualPoints}/${c.expectedPoints}',
                    mono: true,
                    valueColor: c.pointsBalanced ? p.success : p.danger,
                  ),
                const PixelInfoRow('数据', '内置（已停更）'),
                const PixelInfoRow('版本', kAppVersion, mono: true),
              ],
            ),
          ),
          if (c.hasSave)
            SiteSidePanel(
              title: 'md() 校验',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CheckLine(
                    ok: c.pointsBalanced,
                    label: '点数守恒',
                    detail: '8×(等级−1) = ${c.expectedPoints}',
                  ),
                  _CheckLine(
                    ok: c.level <= c.levelCap,
                    label: '等级闸门',
                    detail: '≤ ${c.levelCap}',
                  ),
                  _CheckLine(
                    ok: !c.hasRepair,
                    label: '字段范围',
                    detail: c.hasRepair ? '已自动修正' : '正常',
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  const _CheckLine({
    required this.ok,
    required this.label,
    required this.detail,
  });

  final bool ok;
  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final color = ok ? p.success : p.danger;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          PixelGlyph(
            ok ? PixelIcons.check : PixelIcons.warning,
            size: 16,
            color: color,
            accent: color,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: PixelFont.family,
                fontFamilyFallback: PixelFont.fallback,
                fontSize: 12,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
          ),
          Text(
            detail,
            style: TextStyle(
              fontFamily: PixelFont.mono,
              fontFamilyFallback: PixelFont.fallback,
              fontSize: 12,
              height: 1.5,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
