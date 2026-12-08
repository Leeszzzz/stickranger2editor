/// 一代总览页：等级 / 经验 / 金币 / 点数守恒 / 进度。
///
/// 与二代最大的不同是这里必须把**点数守恒**摆在显眼位置：
/// `Σ(SP + VIT+STR+DEX+MAG) == 8 × (等级−1)`，一旦不守恒游戏就会卡死。
library;

import 'package:flutter/material.dart';
import 'package:sr2editor/games/sr1/codec/game_limits.dart';
import 'package:sr2editor/games/sr1/codec/save_codec.dart';
import 'package:sr2editor/games/sr1/state/editor_controller.dart';
import 'package:sr2editor/games/sr1/ui/widgets/save_actions.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/common.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';

class Sr1OverviewScreen extends StatelessWidget {
  const Sr1OverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Sr1Scope.watch(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: PixelLayout.contentMax),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 24, 40),
          children: [
            const WikiPageHeader(
              title: '总览',
              breadcrumb: ['SR EDITOR', '总览'],
              icon: PixelIcons.grid,
            ),
            if (!controller.hasSave)
              _EmptyState()
            else ...[
              _StatStrip(controller: controller),
              const SizedBox(height: 16),
              if (controller.hasRepair || !controller.pointsBalanced)
                _RepairNotice(controller: controller),
              if (controller.hasRepair || !controller.pointsBalanced)
                const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final left = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ProgressPanel(controller: controller),
                      const SizedBox(height: 16),
                      _QuickPanel(controller: controller),
                    ],
                  );
                  final right = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _RulesPanel(controller: controller),
                    ],
                  );
                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [left, const SizedBox(height: 16), right],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: left),
                      const SizedBox(width: 16),
                      SizedBox(width: 320, child: right),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final deps = AppDeps.of(context);
    return PixelPanel(
      title: '尚未载入存档',
      icon: PixelIcons.warning,
      accent: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '一代存档请从游戏内的「EXPORT」复制字符串后粘贴进来。\n'
            '导入后会自动检查点数守恒、经验区间与等级闸门。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: p.inkSoft,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PixelButton(
                label: '导入存档',
                icon: PixelIcons.download,
                tone: PixelButtonTone.primary,
                onPressed: () => sr1ImportWithDialog(context),
              ),
              PixelButton(
                label: '前往导入/导出',
                icon: PixelIcons.save,
                tone: PixelButtonTone.ghost,
                onPressed: () => deps.sr1NavIndex.value = 0,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatStrip extends StatelessWidget {
  const _StatStrip({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final stats = [
      (
        '等级',
        '${controller.level}',
        '上限 ${controller.levelCap}',
        PixelIcons.person,
        p.accent,
      ),
      (
        '经验',
        formatInt(controller.exp),
        '${Sr1Limits.expFloor(controller.level)}..${Sr1Limits.expCeil(controller.level)}',
        PixelIcons.spark,
        p.link,
      ),
      (
        '金币',
        formatInt(controller.gold),
        '上限 ${Sr1Limits.goldMax}',
        PixelIcons.coin,
        p.accentDeep,
      ),
      (
        '通关',
        '${controller.clearedStageCount}',
        '共 $sr1StageCount 关',
        PixelIcons.trophy,
        p.success,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 860
            ? 4
            : (constraints.maxWidth >= 460 ? 2 : 1);
        final gap = 12.0;
        final w = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, value, hint, icon, color) in stats)
              SizedBox(
                width: w,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.panel,
                    border: Border.all(color: p.border, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: p.shadow,
                        offset: const Offset(3, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          PixelGlyph(icon, size: 16, color: color),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: p.inkSoft,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: PixelFont.mono,
                          fontFamilyFallback: PixelFont.fallback,
                          fontSize: 24,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: p.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RepairNotice extends StatelessWidget {
  const _RepairNotice({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    return PixelCallout(
      title: '已按游戏上限收敛',
      message: controller.hasRepair
          ? '以下字段超出游戏可接受范围，导入时已自动修正'
              '（否则进游戏会卡死）：\n${controller.repairLog.join('\n')}'
          : '点数不守恒：实际 ${controller.actualPoints} / '
              '应为 ${controller.expectedPoints}。请调整加点或等级。',
      icon: PixelIcons.warning,
      tone: PixelBadgeTone.danger,
    );
  }
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final stage = controller.currentStage;
    final expLo = Sr1Limits.expFloor(controller.level);
    final expHi = Sr1Limits.expCeil(controller.level);
    final span = (expHi - expLo).clamp(1, 99999999);
    final ratio = ((controller.exp - expLo) / span).clamp(0.0, 1.0);

    return PixelPanel(
      title: '当前状态',
      icon: PixelIcons.grid,
      accent: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelInfoTable(
            rows: [
              PixelInfoRow(
                '当前关卡',
                '$stage · ${controller.catalog.stageName(stage)}',
              ),
              PixelInfoRow(
                '最高已解锁',
                controller.catalog.stageName(controller.highestUnlockedStage),
              ),
              PixelInfoRow(
                '可解锁关卡',
                '最高怪等级 ${controller.levelCap - Sr1Limits.levelGateBonus}'
                    ' → 等级上限 ${controller.levelCap}',
              ),
              PixelInfoRow('User Key', controller.userKey, mono: true),
              PixelInfoRow(
                '密文长度',
                '${controller.sourceString?.length ?? 0} 字符',
                mono: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '经验进度',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: p.inkSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${(ratio * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  fontFamily: PixelFont.mono,
                  fontSize: 12,
                  color: p.accentDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          PixelProgressBar(value: ratio, color: p.accent),
          const SizedBox(height: 4),
          Text(
            '$expLo .. $expHi',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontFamily: PixelFont.mono,
              color: p.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPanel extends StatelessWidget {
  const _QuickPanel({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return PixelPanel(
      title: '快捷操作',
      icon: PixelIcons.spark,
      accent: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '以下操作会自动维持点数守恒，不会触发卡死。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: p.inkSoft,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PixelButton(
                label: '金币拉满',
                icon: PixelIcons.coin,
                size: PixelButtonSize.small,
                onPressed: () => controller.setGold(Sr1Limits.goldMax),
              ),
              PixelButton(
                label: '经验拉满',
                icon: PixelIcons.spark,
                size: PixelButtonSize.small,
                onPressed: () => controller.setExp(
                  Sr1Limits.expCeil(controller.level),
                ),
              ),
              PixelButton(
                label: '解锁全部关卡',
                icon: PixelIcons.unlock,
                size: PixelButtonSize.small,
                tone: PixelButtonTone.accent,
                onPressed: controller.unlockAllStages,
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

class _RulesPanel extends StatelessWidget {
  const _RulesPanel({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final ok = controller.pointsBalanced;
    return PixelPanel(
      title: '游戏校验规则',
      icon: PixelIcons.lock,
      accent: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '一代每帧都会跑一遍 md() 校验，任一条件不满足就把画面缓冲置空，'
            '下一帧写入时抛异常 —— 表现就是游戏卡死。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: p.inkSoft,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 12),
          _RuleRow(
            ok: ok,
            title: '点数守恒',
            detail: '${controller.actualPoints} / ${controller.expectedPoints}'
                '（8 × (等级−1)）',
          ),
          _RuleRow(
            ok: controller.level <= controller.levelCap,
            title: '等级闸门',
            detail: '等级 ${controller.level} ≤ 上限 ${controller.levelCap}',
          ),
          _RuleRow(
            ok: controller.exp >= Sr1Limits.expFloor(controller.level) &&
                controller.exp <= Sr1Limits.expCeil(controller.level),
            title: '经验区间',
            detail: '${controller.exp} 在 '
                '${Sr1Limits.expFloor(controller.level)}..'
                '${Sr1Limits.expCeil(controller.level)}',
          ),
          _RuleRow(
            ok: controller.gold >= 0 && controller.gold <= Sr1Limits.goldMax,
            title: '金币上限',
            detail: '${controller.gold} ≤ ${Sr1Limits.goldMax}',
          ),
          const SizedBox(height: 10),
          Text(
            '导出时还会重算头部与尾部校验和，无需手动处理。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: p.inkFaint,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.ok,
    required this.title,
    required this.detail,
  });

  final bool ok;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PixelGlyph(
            ok ? PixelIcons.check : PixelIcons.warning,
            size: 16,
            color: ok ? p.success : p.danger,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ok ? p.ink : p.danger,
                  ),
                ),
                Text(
                  detail,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.inkFaint,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
