/// 一代关卡进度页：90 个关卡的解锁 / 通关状态。
///
/// 关卡状态直接决定等级闸门（等级 ≤ 已解锁关卡最高怪等级 + 12），
/// 所以这一页会实时显示「当前进度允许的最高等级」。
library;

import 'package:flutter/material.dart';
import 'package:sr2editor/games/sr1/codec/game_limits.dart';
import 'package:sr2editor/games/sr1/codec/save_codec.dart';
import 'package:sr2editor/games/sr1/state/editor_controller.dart';
import 'package:sr2editor/games/sr1/ui/widgets/save_actions.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';

class Sr1StagesScreen extends StatelessWidget {
  const Sr1StagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Sr1Scope.watch(context);
    final p = PixelPalette.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: PixelLayout.contentMax),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 24, 40),
          children: [
            WikiPageHeader(
              title: '关卡进度',
              breadcrumb: const ['SR EDITOR', '关卡进度'],
              icon: PixelIcons.trophy,
              tags: [
                if (controller.hasSave)
                  PixelBadge(
                    '${controller.clearedStageCount} / $sr1StageCount',
                    tone: PixelBadgeTone.neutral,
                  ),
              ],
              actions: const [Sr1SaveQuickActions()],
            ),
            if (!controller.hasSave)
              PixelPanel(
                title: '尚未载入存档',
                icon: PixelIcons.warning,
                accent: p.accent,
                child: Text(
                  '先导入存档才能编辑关卡进度。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.inkSoft,
                  ),
                ),
              )
            else ...[
              _GatePanel(controller: controller),
              const SizedBox(height: 14),
              _StageGrid(controller: controller),
            ],
          ],
        ),
      ),
    );
  }
}

/// 等级闸门提示条。
class _GatePanel extends StatelessWidget {
  const _GatePanel({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final highest = controller.highestUnlockedStage;
    final maxMonster =
        controller.catalog.stageMaxMonsterLevel(highest);
    return PixelPanel(
      title: '等级闸门',
      icon: PixelIcons.lock,
      accent: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelInfoTable(
            rows: [
              PixelInfoRow(
                '最高已解锁',
                '$highest · ${controller.catalog.stageName(highest)}',
              ),
              PixelInfoRow('该关最高怪', 'Lv $maxMonster', mono: true),
              PixelInfoRow(
                '允许等级上限',
                'Lv ${controller.levelCap}'
                    '（= $maxMonster + ${Sr1Limits.levelGateBonus}）',
                mono: true,
                valueColor: p.accentDeep,
              ),
              PixelInfoRow(
                '当前等级',
                'Lv ${controller.level}',
                mono: true,
                valueColor:
                    controller.level <= controller.levelCap ? p.success : p.danger,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PixelButton(
                label: '全部解锁并通关',
                icon: PixelIcons.unlock,
                size: PixelButtonSize.small,
                tone: PixelButtonTone.accent,
                onPressed: controller.unlockAllStages,
              ),
              PixelButton(
                label: '全部重置',
                icon: PixelIcons.close,
                size: PixelButtonSize.small,
                tone: PixelButtonTone.ghost,
                onPressed: controller.clearAllStages,
              ),
              PixelButton(
                label: '导出存档',
                icon: PixelIcons.upload,
                size: PixelButtonSize.small,
                onPressed: () => sr1ExportWithDialog(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StageGrid extends StatelessWidget {
  const _StageGrid({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return PixelPanel(
      title: '关卡列表',
      icon: PixelIcons.grid,
      accent: p.accent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth >= 900
              ? 4
              : (constraints.maxWidth >= 640
                  ? 3
                  : (constraints.maxWidth >= 430 ? 2 : 1));
          const gap = 8.0;
          // 同上：90 个关卡格用 GridView.builder 按需构建，
          // 避免整页一次性生成大量 widget 与语义节点。
          return GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              mainAxisExtent: 52,
            ),
            itemCount: sr1StageCount,
            itemBuilder: (context, i) =>
                _StageTile(controller: controller, id: i),
          );
        },
      ),
    );
  }
}

class _StageTile extends StatelessWidget {
  const _StageTile({required this.controller, required this.id});

  final Sr1EditorController controller;
  final int id;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final unlocked = controller.stageUnlocked(id);
    final cleared = controller.stageCleared(id);
    final name = controller.catalog.stageName(id);
    final maxLv = controller.catalog.stageMaxMonsterLevel(id);

    final bg = cleared
        ? p.accentSoft
        : (unlocked ? p.panel : p.paperAlt);
    return InkWell(
      onTap: () => _toggle(context, unlocked, cleared),
      mouseCursor: SystemMouseCursors.click,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(
            color: unlocked ? p.border : p.border.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '$id'.padLeft(2, '0'),
                style: TextStyle(
                  fontFamily: PixelFont.mono,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.inkFaint,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: unlocked ? p.ink : p.inkFaint,
                    ),
                  ),
                  Text(
                    '怪 Lv$maxLv',
                    style: TextStyle(
                      fontFamily: PixelFont.mono,
                      fontSize: 12,
                      color: p.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
            PixelGlyph(
              cleared
                  ? PixelIcons.check
                  : (unlocked ? PixelIcons.unlock : PixelIcons.lock),
              size: 16,
              color: cleared
                  ? p.accentDeep
                  : (unlocked ? p.inkSoft : p.inkFaint),
            ),
          ],
        ),
      ),
    );
  }

  /// 单击循环：未解锁 → 已解锁 → 已通关 → 未解锁。
  Future<void> _toggle(
    BuildContext context,
    bool unlocked,
    bool cleared,
  ) async {
    if (!unlocked) {
      controller.setStageUnlocked(id, true);
      return;
    }
    if (!cleared) {
      controller.setStageCleared(id, true);
      return;
    }
    // 已通关：弹选择，避免误触把进度清掉。
    await showPixelDialog<void>(
      context: context,
      title: '关卡 $id · ${controller.catalog.stageName(id)}',
      icon: PixelIcons.trophy,
      maxWidth: 420,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          PixelInfoTable(
            rows: [
              PixelInfoRow('状态', '已通关'),
              PixelInfoRow(
                '最高怪等级',
                '${controller.catalog.stageMaxMonsterLevel(id)}',
                mono: true,
              ),
            ],
          ),
        ],
      ),
      actions: [
        PixelButton(
          label: '取消为已解锁',
          tone: PixelButtonTone.ghost,
          onPressed: () {
            controller.setStageCleared(id, false);
            Navigator.of(context).pop();
          },
        ),
        PixelButton(
          label: '全部重置',
          icon: PixelIcons.close,
          tone: PixelButtonTone.danger,
          onPressed: () {
            controller.setStageCleared(id, false);
            controller.setStageUnlocked(id, false);
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
