/// 一代队伍页：4 个角色的职业、属性、技能点、装备与 HP。
///
/// 关键设计：属性编辑不会破坏点数守恒。改动某项属性时，差额会从
/// 「技能点 → 其它属性」里吸收，所以 UI 层可以像普通表单一样直接改。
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

class Sr1PartyScreen extends StatelessWidget {
  const Sr1PartyScreen({super.key});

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
              title: '队伍',
              breadcrumb: const ['SR EDITOR', '队伍'],
              icon: PixelIcons.person,
              actions: const [Sr1SaveQuickActions()],
            ),
            if (!controller.hasSave)
              PixelPanel(
                title: '尚未载入存档',
                icon: PixelIcons.warning,
                accent: p.accent,
                child: Text(
                  '先导入存档才能编辑队伍。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.inkSoft,
                  ),
                ),
              )
            else ...[
              _PointPoolBar(controller: controller),
              const SizedBox(height: 16),
              for (var ch = 0; ch < sr1PartySize; ch++) ...[
                _CharacterCard(controller: controller, index: ch),
                const SizedBox(height: 14),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// 顶部点数池状态条。
class _PointPoolBar extends StatelessWidget {
  const _PointPoolBar({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final ok = controller.pointsBalanced;
    final delta = controller.pointsDelta;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ok ? p.panel : p.danger.withValues(alpha: 0.08),
        border: Border.all(
          color: ok ? p.border : p.danger,
          width: PixelSize.border,
        ),
      ),
      child: Row(
        children: [
          PixelGlyph(
            ok ? PixelIcons.check : PixelIcons.warning,
            size: 16,
            color: ok ? p.success : p.danger,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              ok
                  ? '点数守恒：${controller.actualPoints} / '
                      '${controller.expectedPoints}'
                  : '点数失衡：${controller.actualPoints} / '
                      '${controller.expectedPoints}'
                      '（${delta > 0 ? '多 $delta' : '少 ${-delta}'}）',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: ok ? p.ink : p.danger,
              ),
            ),
          ),
          Text(
            '等级 ${controller.level}',
            style: TextStyle(
              fontFamily: PixelFont.mono,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: p.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({required this.controller, required this.index});

  final Sr1EditorController controller;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final ch = controller.character(index);
    final jobName = controller.catalog.jobName(ch.job);
    return PixelPanel(
      title: '角色 ${index + 1} · $jobName',
      icon: PixelIcons.person,
      accent: p.accent,
      grassSeed: index * 37,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 780;
          final statsPanel = _StatsBlock(
            controller: controller,
            index: index,
            character: ch,
          );
          final rightPanel = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _JobAndHp(controller: controller, index: index, character: ch),
              const SizedBox(height: 12),
              _WeaponsBlock(controller: controller, index: index, character: ch),
            ],
          );
          if (!wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                statsPanel,
                const SizedBox(height: 12),
                rightPanel,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: statsPanel),
              const SizedBox(width: 14),
              Expanded(child: rightPanel),
            ],
          );
        },
      ),
    );
  }
}

class _StatsBlock extends StatelessWidget {
  const _StatsBlock({
    required this.controller,
    required this.index,
    required this.character,
  });

  final Sr1EditorController controller;
  final int index;
  final Sr1Character character;

  static const _labels = ['VIT', 'STR', 'DEX', 'MAG'];

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final values = [
      character.vit,
      character.str,
      character.dex,
      character.mag,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const PixelSectionLabel('属性加点'),
            const Spacer(),
            Text(
              '合计 ${character.pointTotal}',
              style: TextStyle(
                fontFamily: PixelFont.mono,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.accentDeep,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < _labels.length; i++) ...[
          _StatRow(
            label: _labels[i],
            value: values[i],
            onChanged: (v) => controller.setStat(index, i, v),
          ),
          const SizedBox(height: 4),
        ],
        const SizedBox(height: 4),
        _StatRow(
          label: '技能点',
          value: character.skillPoints,
          max: Sr1Limits.skillPointMax,
          onChanged: (v) => controller.setSkillPoint(index, v),
          highlight: true,
        ),
        const SizedBox(height: 2),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.max = Sr1Limits.statMax,
    this.highlight = false,
  });

  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: PixelFont.mono,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: highlight ? p.accentDeep : p.inkSoft,
            ),
          ),
        ),
        Expanded(
          child: PixelSlider(
            value: value.toDouble(),
            min: 0,
            max: max.toDouble(),
            divisions: max,
            color: highlight ? p.accentDeep : p.accent,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: PixelFont.mono,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
        ),
        const SizedBox(width: 4),
        PixelIconButton(
          icon: PixelIcons.minus,
          size: PixelButtonSize.small,
          tooltip: '减 1',
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
        ),
        PixelIconButton(
          icon: PixelIcons.plus,
          size: PixelButtonSize.small,
          tooltip: '加 1',
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

class _JobAndHp extends StatelessWidget {
  const _JobAndHp({
    required this.controller,
    required this.index,
    required this.character,
  });

  final Sr1EditorController controller;
  final int index;
  final Sr1Character character;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final jobs = controller.catalog.jobs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelSectionLabel('职业'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final job in jobs)
              PixelChip(
                label: job.name,
                selected: character.job == job.id,
                onTap: () => controller.setJob(index, job.id),
              ),
          ],
        ),
        if (character.weapons.any((w) => w != 0))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                PixelGlyph(PixelIcons.info, size: 16, color: p.inkFaint),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '换职业会清空不匹配的武器。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: p.inkFaint,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        const PixelSectionLabel('当前 HP'),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: PixelSlider(
                value: character.hp.toDouble(),
                min: 0,
                max: Sr1Limits.hpMax.toDouble(),
                onChanged: (v) => controller.setHp(index, v.round()),
              ),
            ),
            SizedBox(
              width: 64,
              child: Text(
                '${character.hp}',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: PixelFont.mono,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WeaponsBlock extends StatelessWidget {
  const _WeaponsBlock({
    required this.controller,
    required this.index,
    required this.character,
  });

  final Sr1EditorController controller;
  final int index;
  final Sr1Character character;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelSectionLabel('装备'),
        const SizedBox(height: 6),
        for (var slot = 0; slot < sr1WeaponSlots; slot++) ...[
          _WeaponSlot(
            controller: controller,
            index: index,
            slot: slot,
            itemId: character.weaponAt(slot),
            job: character.job,
          ),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 2),
        Text(
          '武器必须与职业一致',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: p.inkFaint,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _WeaponSlot extends StatelessWidget {
  const _WeaponSlot({
    required this.controller,
    required this.index,
    required this.slot,
    required this.itemId,
    required this.job,
  });

  final Sr1EditorController controller;
  final int index;
  final int slot;
  final int itemId;
  final int job;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final name = itemId == 0 ? '（空）' : controller.catalog.itemName(itemId);
    return InkWell(
      onTap: () => _pick(context),
      mouseCursor: SystemMouseCursors.click,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: p.paperAlt,
          border: Border.all(color: p.border.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.panel,
                border: Border.all(color: p.border, width: 1),
              ),
              child: Text(
                '${slot + 1}',
                style: TextStyle(
                  fontFamily: PixelFont.mono,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.inkSoft,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: itemId == 0 ? p.inkFaint : p.ink,
                ),
              ),
            ),
            if (itemId != 0)
              PixelIconButton(
                icon: PixelIcons.close,
                size: PixelButtonSize.small,
                tooltip: '清空',
                onPressed: () => controller.setWeapon(index, slot, 0),
              )
            else
              PixelGlyph(PixelIcons.plus, size: 16, color: p.inkFaint),
          ],
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final weaponIds = controller.weaponsFor(index);
    if (weaponIds.isEmpty) {
      showAppSnackBar(context, '该职业没有可用武器，请先选职业', error: true);
      return;
    }
    await showPixelDialog<void>(
      context: context,
      title: '选择武器 · 角色 ${index + 1}',
      icon: PixelIcons.bag,
      maxWidth: 560,
      child: SizedBox(
        height: 340,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PixelChip(
                label: '清空此槽',
                selected: itemId == 0,
                onTap: () {
                  controller.setWeapon(index, slot, 0);
                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 8),
              for (final id in weaponIds)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: PixelChip(
                    label: controller.catalog.itemName(id),
                    selected: id == itemId,
                    onTap: () {
                      controller.setWeapon(index, slot, id);
                      Navigator.of(context).pop();
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
