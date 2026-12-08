/// 一代背包页：25 个格子（t[16..40]），记录物品 id 与等级。
library;

import 'package:flutter/material.dart';
import 'package:sr2editor/games/sr1/codec/game_limits.dart';
import 'package:sr2editor/games/sr1/codec/save_codec.dart';
import 'package:sr2editor/games/sr1/state/editor_controller.dart';
import 'package:sr2editor/games/sr1/ui/widgets/item_icon.dart';
import 'package:sr2editor/games/sr1/ui/widgets/item_picker.dart';
import 'package:sr2editor/games/sr1/ui/widgets/save_actions.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';

class Sr1InventoryScreen extends StatelessWidget {
  const Sr1InventoryScreen({super.key});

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
              title: '背包',
              breadcrumb: const ['SR EDITOR', '背包'],
              icon: PixelIcons.bag,
              tags: [
                if (controller.hasSave)
                  PixelBadge(
                    '${controller.inventoryTotal} / $sr1InventorySlots',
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
                  '先导入存档才能查看背包。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.inkSoft,
                  ),
                ),
              )
            else ...[
              _InventoryToolbar(controller: controller),
              const SizedBox(height: 14),
              _InventoryGrid(controller: controller),
            ],
          ],
        ),
      ),
    );
  }
}

class _InventoryToolbar extends StatelessWidget {
  const _InventoryToolbar({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return PixelPanel(
      title: '操作',
      icon: PixelIcons.spark,
      accent: p.accent,
      dense: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          PixelButton(
            label: '清空背包',
            icon: PixelIcons.close,
            size: PixelButtonSize.small,
            tone: PixelButtonTone.ghost,
            onPressed: controller.clearInventory,
          ),
          PixelButton(
            label: '导出存档',
            icon: PixelIcons.upload,
            size: PixelButtonSize.small,
            onPressed: () => sr1ExportWithDialog(context),
          ),
        ],
      ),
    );
  }
}

class _InventoryGrid extends StatelessWidget {
  const _InventoryGrid({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return PixelPanel(
      title: '物品格',
      icon: PixelIcons.bag,
      accent: p.accent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth >= 820
              ? 5
              : (constraints.maxWidth >= 620
                  ? 4
                  : (constraints.maxWidth >= 420 ? 3 : 2));
          const gap = 10.0;
          // GridView.builder 而非 Wrap：Wrap 会把全部格子一次性建成
          // widget + 语义节点，格子一多就明显掉帧。这里只建可视区域。
          return GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              mainAxisExtent: 86,
            ),
            itemCount: sr1InventorySlots,
            itemBuilder: (context, i) =>
                _SlotCard(controller: controller, slot: i),
          );
        },
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({required this.controller, required this.slot});

  final Sr1EditorController controller;
  final int slot;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final id = controller.inventoryItem(slot);
    final lv = controller.inventoryLevel(slot);
    final name = id == 0 ? '（空）' : controller.catalog.itemName(id);
    final category = id == 0 ? '' : controller.catalog.categoryLabel(id);

    return InkWell(
      onTap: () => _edit(context),
      mouseCursor: SystemMouseCursors.click,
      child: Container(
        height: 86,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: p.panel,
          border: Border.all(
            color: id == 0 ? p.border.withValues(alpha: 0.35) : p.border,
            width: 2,
          ),
          boxShadow: id == 0
              ? null
              : [
                  BoxShadow(
                    color: p.shadow,
                    offset: const Offset(2, 2),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${slot + 1}'.padLeft(2, '0'),
                  style: TextStyle(
                    fontFamily: PixelFont.mono,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.inkFaint,
                  ),
                ),
                const SizedBox(height: 3),
                Sr1ItemIcon(
                  catalog: controller.catalog,
                  itemId: id,
                  size: 34,
                ),
              ],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: id == 0 ? p.inkFaint : p.ink,
                            height: 1.3,
                          ),
                        ),
                      ),
                      if (id != 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 1,
                          ),
                          color: p.accentSoft,
                          child: Text(
                            category,
                            style: TextStyle(
                              fontFamily: PixelFont.family,
                              fontFamilyFallback: PixelFont.fallback,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.accentDeep,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  if (id != 0)
                    Text(
                      'ID $id · LV $lv',
                      style: TextStyle(
                        fontFamily: PixelFont.mono,
                        fontSize: 12,
                        color: p.inkSoft,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final p = PixelPalette.of(context);
    var selectedLv = controller.inventoryLevel(slot);
    final id = controller.inventoryItem(slot);

    // 先选物品，再调等级——避免用户选了物品却忘了给等级。
    final picked = await showSr1ItemPicker(
      context,
      catalog: controller.catalog,
      currentId: id,
      title: '第 ${slot + 1} 格 · 选择物品',
      characterLevel: controller.level,
    );
    if (picked == null || !context.mounted) return;

    if (picked == 0) {
      controller.setInventoryItem(slot, 0);
      return;
    }

    if (selectedLv == 0) selectedLv = 1;
    var pickedLv = selectedLv;

    await showPixelDialog<void>(
      context: context,
      title: controller.catalog.itemName(picked),
      icon: PixelIcons.gear,
      maxWidth: 460,
      child: StatefulBuilder(
        builder: (context, setState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Sr1ItemIcon(
                  catalog: controller.catalog,
                  itemId: picked,
                  size: 44,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.catalog.categoryLabel(picked),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: p.inkSoft,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        controller.catalog.categoryLabel(picked) == '武器'
                            ? '等级 ${controller.catalog.item(picked)?.grade ?? 0}'
                                  ' · ${controller.catalog.damageTypeLabel(picked)}'
                            : 'ID $picked',
                        style: TextStyle(
                          fontFamily: PixelFont.mono,
                          fontSize: 12,
                          color: p.inkFaint,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  '阶数',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.inkSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Expanded(
                  child: PixelSlider(
                    value: pickedLv.toDouble(),
                    min: 0,
                    max: Sr1Limits.statMax.toDouble(),
                    divisions: Sr1Limits.statMax,
                    onChanged: (v) => setState(() => pickedLv = v.round()),
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: Text(
                    '$pickedLv',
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
        ),
      ),
      actions: [
        PixelButton(
          label: '取消',
          tone: PixelButtonTone.ghost,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PixelButton(
          label: '保存',
          icon: PixelIcons.check,
          tone: PixelButtonTone.primary,
          onPressed: () {
            controller.setInventoryItem(slot, picked);
            controller.setInventoryLevel(slot, pickedLv);
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
