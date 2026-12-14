/// 二代（Stick Ranger 2）的应用外壳。
///
/// 只负责声明「二代有哪些页、右栏放什么」，布局与视觉全部交给
/// [GameSiteShell]（对齐 dan-ball.jp 官网的页头/菜单条/内容井/页脚）。
library;

import 'package:flutter/material.dart';

import 'package:sr2editor/app_info.dart';
import 'package:sr2editor/games/sr2/ui/screens/characters_screen.dart';
import 'package:sr2editor/games/sr2/ui/screens/data_screen.dart';
import 'package:sr2editor/games/sr2/ui/screens/inventory_screen.dart';
import 'package:sr2editor/games/sr2/ui/screens/overview_screen.dart';
import 'package:sr2editor/games/sr2/ui/screens/progress_screen.dart';
import 'package:sr2editor/games/sr2/ui/screens/save_screen.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/common.dart';
import 'package:sr2editor/shared/ui/game_shell.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';
import 'package:sr2editor/shared/ui/site_frame.dart';

/// 兼容旧引用：其他文件可能还按旧名导入导航项类型。
typedef NavDestination = SiteNavItem;

class Sr2GameShell extends StatelessWidget {
  const Sr2GameShell({super.key});

  static final List<SiteNavItem> _destinations = [
    SiteNavItem('导入/导出', PixelIcons.save, (_) => const SaveScreen()),
    SiteNavItem('总览', PixelIcons.grid, (_) => const OverviewScreen()),
    SiteNavItem('角色档案', PixelIcons.person, (_) => const CharactersScreen()),
    SiteNavItem('物品数据库', PixelIcons.bag, (_) => const InventoryScreen()),
    SiteNavItem('进度档案', PixelIcons.trophy, (_) => const ProgressScreen()),
    SiteNavItem('数据源', PixelIcons.book, (_) => const DataScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final deps = AppDeps.of(context);
    return EditorScope(
      controller: deps.controller,
      child: GameSiteShell(
        destinations: _destinations,
        navIndex: deps.navIndex,
        side: _Sr2SideColumn(deps: deps),
        footerNote: 'Stick Ranger 2 存档编辑器 · 数据源可联网更新',
      ),
    );
  }
}

/// 官网 `#middle_ru` 右栏：存档概要。
class _Sr2SideColumn extends StatelessWidget {
  const _Sr2SideColumn({required this.deps});

  final AppDeps deps;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final c = deps.controller;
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
                  PixelInfoRow('物品', '${c.itemsTotal}', mono: true),
                PixelInfoRow('数据源', c.catalog.sourceLabel),
                const PixelInfoRow('版本', kAppVersion, mono: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
