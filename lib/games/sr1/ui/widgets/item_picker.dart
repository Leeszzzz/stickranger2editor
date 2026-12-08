/// 一代物品选择器：按类别 / 职业 / 伤害属性 / 等级 / 关键字筛选。
///
/// 与二代的 `item_picker.dart` 保持同样的交互结构，但筛选维度按一代
/// 的数据扩展：一代武器按**职业**绑定（`t[i][5]`），伤害属性有五系
/// （`t[i][34]`），所以「职业」与「属性」是两个独立的筛选轴。
library;

import 'package:flutter/material.dart';
import 'package:sr2editor/games/sr1/models/catalog_core.dart';
import 'package:sr2editor/games/sr1/ui/widgets/item_icon.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';

/// 弹出物品选择器；取消返回 null，选中返回物品 id（0 表示清空）。
Future<int?> showSr1ItemPicker(
  BuildContext context, {
  required Sr1Catalog catalog,
  required int currentId,
  String title = '选择物品',
  /// 限定可选职业（武器筛选的默认值）；0 表示不限。
  int jobFilter = 0,
  /// 只允许选武器（用于装备槽）。
  bool weaponsOnly = false,
  /// 当前角色等级，用于标注「等级不足」。
  int? characterLevel,
}) {
  return showPixelDialog<int>(
    context: context,
    title: title,
    icon: PixelIcons.bag,
    maxWidth: 720,
    child: _Sr1ItemPickerBody(
      catalog: catalog,
      currentId: currentId,
      jobFilter: jobFilter,
      weaponsOnly: weaponsOnly,
      characterLevel: characterLevel,
    ),
  );
}

class _Sr1ItemPickerBody extends StatefulWidget {
  const _Sr1ItemPickerBody({
    required this.catalog,
    required this.currentId,
    required this.jobFilter,
    required this.weaponsOnly,
    required this.characterLevel,
  });

  final Sr1Catalog catalog;
  final int currentId;
  final int jobFilter;
  final bool weaponsOnly;
  final int? characterLevel;

  @override
  State<_Sr1ItemPickerBody> createState() => _Sr1ItemPickerBodyState();
}

class _Sr1ItemPickerBodyState extends State<_Sr1ItemPickerBody> {
  late String? _category;
  late int _job;
  int _damageType = -1;
  var _keyword = '';

  @override
  void initState() {
    super.initState();
    _job = widget.jobFilter;
    // 装备槽默认只看武器；背包默认看全部。
    _category = widget.weaponsOnly ? '武器' : null;
  }

  List<int> get _results => widget.catalog.searchItems(
        category: _category,
        job: _job,
        damageType: _damageType,
        keyword: _keyword,
      );

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final results = _results;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // ---- 类别 ----
        _FilterRow(
          label: '类别',
          children: [
            PixelChip(
              label: '全部',
              dense: true,
              selected: _category == null,
              onTap: () => setState(() => _category = null),
            ),
            for (final c in Sr1Catalog.categories)
              PixelChip(
                label: c,
                dense: true,
                selected: _category == c,
                onTap: () => setState(() => _category = c),
              ),
          ],
        ),
        // ---- 职业（只有武器才有意义）----
        if (!widget.weaponsOnly && (_category == null || _category == '武器'))
          _FilterRow(
            label: '职业',
            children: [
              PixelChip(
                label: '不限',
                dense: true,
                selected: _job == 0,
                onTap: () => setState(() => _job = 0),
              ),
              for (final j in widget.catalog.jobs)
                if (j.id >= 1 && j.id <= 8)
                  PixelChip(
                    label: '${j.name} · ${widget.catalog.weaponSubtypeOfJob(j.id)}',
                    dense: true,
                    selected: _job == j.id,
                    onTap: () => setState(() => _job = j.id),
                  ),
            ],
          ),
        // ---- 伤害属性 ----
        if (_category == null || _category == '武器')
          _FilterRow(
            label: '属性',
            children: [
              PixelChip(
                label: '不限',
                dense: true,
                selected: _damageType == -1,
                onTap: () => setState(() => _damageType = -1),
              ),
              for (var i = 0; i < sr1DamageTypeLabels.length; i++)
                PixelChip(
                  label: sr1DamageTypeLabels[i],
                  dense: true,
                  selected: _damageType == i,
                  onTap: () => setState(() => _damageType = i),
                ),
            ],
          ),
        // ---- 关键字 ----
        const SizedBox(height: 6),
        PixelTextField(
          hint: '按名称搜索…',
          mono: false,
          onChanged: (v) => setState(() => _keyword = v),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            PixelBadge(
              '${results.length} 项',
              tone: PixelBadgeTone.neutral,
            ),
            const Spacer(),
            Text(
              '等级不足的物品也能写入，但游戏内无法使用',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: p.inkFaint,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // ---- 结果网格 ----
        SizedBox(
          height: 330,
          child: results.isEmpty
              ? Center(
                  child: Text(
                    '没有符合条件的物品',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: p.inkFaint,
                    ),
                  ),
                )
              // 用 GridView.builder 做虚拟化：物品有 500+ 项，
              // 之前的 Wrap 会把它们全部构建出来（每个都带图片和动画），
              // 一打开就卡死。现在只构建可视区域内的格子。
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 620
                        ? 4
                        : (constraints.maxWidth >= 440 ? 3 : 2);
                    const gap = 8.0;
                    const rowHeight = 52.0;
                    return GridView.builder(
                      padding: EdgeInsets.zero,
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: gap,
                        crossAxisSpacing: gap,
                        mainAxisExtent: rowHeight,
                      ),
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final id = results[index];
                        return _ItemTile(
                          catalog: widget.catalog,
                          itemId: id,
                          selected: id == widget.currentId,
                          onTap: () => Navigator.of(context).pop(id),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: p.inkSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Wrap(spacing: 5, runSpacing: 5, children: children),
          ),
        ],
      ),
    );
  }
}

/// 单个物品格。
///
/// 刻意做成 StatelessWidget：物品列表有 500+ 项，虽然已用 GridView 虚拟化，
/// 但每格都持有 hover 状态并跑 100ms 动画依然会拖慢滚动。这里直接用
/// 装饰色区分选中/未选中，hover 交给 InkWell 处理。
class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.catalog,
    required this.itemId,
    required this.selected,
    required this.onTap,
  });

  final Sr1Catalog catalog;
  final int itemId;
  final bool selected;
  final VoidCallback onTap;

  /// 非武器：优先显示游戏自带的效果说明（石头的 LP+50 等），
  /// 没有就退回「类别 + 等级」。
  String _nonWeaponLine() {
    final effect = catalog.effectLabel(itemId);
    final grade = catalog.item(itemId)?.grade ?? 0;
    if (effect.isNotEmpty) return 'Lv$grade · $effect';
    return '${catalog.categoryLabel(itemId)} Lv$grade';
  }

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final stats = catalog.item(itemId);
    final dmgLabel = catalog.damageTypeLabel(itemId);
    final isWeapon = catalog.isWeapon(itemId);

    return InkWell(
      onTap: onTap,
      mouseCursor: SystemMouseCursors.click,
      hoverColor: p.panelAlt,
      splashFactory: NoSplash.splashFactory,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : p.panel,
          border: Border.all(
            color: selected ? p.ink : p.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Sr1ItemIcon(
              catalog: catalog,
              itemId: itemId,
              size: 38,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    stats?.name ?? 'ID$itemId',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    isWeapon && dmgLabel.isNotEmpty
                        ? '${catalog.weaponSubtype(itemId)} '
                              'Lv${stats?.grade ?? 0} · $dmgLabel'
                        : _nonWeaponLine(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: PixelFont.mono,
                      fontSize: 12,
                      color: p.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
            if (selected) PixelGlyph(PixelIcons.check, size: 16, color: p.ink),
          ],
        ),
      ),
    );
  }
}
