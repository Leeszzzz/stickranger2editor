/// 一代物品图标：从 `item.gif` 切出的 24×24 图块 + 按物品色染色。
///
/// 游戏原版渲染链（`ranger.js` 的 `me(Oa, x, y, 24, 24, 24*v(h,4), 0, 24, 24, color)`）：
/// 第 6 个参数是源图 X 偏移，等于 `24 × t[i][4]` —— 也就是说
/// **图块索引是 `kind`（`t[i][4]`），不是 `icon`（`t[i][3]`）**。
/// 取出 24×24 图块后，再用物品的 `color`（`t[i][6]`，0xAARRGGBB）
/// 做**正片叠底**着色。同一 kind 的各个等级与颜色变体共用同一图块，
/// 只靠 color 区分（白石头 / 红石头都来自 kind 6 的同一张石头图）。
///
/// 这里用 `BlendMode.modulate` 复现同一效果：图块是灰度模版
/// （黑描边 / 白高光 / 灰阴影），乘上物品色后就得到该物品的配色。
/// 千位透明像素保持透明，因此不需要额外的遮罩。
library;

import 'package:flutter/material.dart';
import 'package:sr2editor/games/sr1/models/catalog_core.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';

/// `assets/sr1/icons/` 下的图块数量（`item.gif` 为 1536×24，即 64 格）。
const int sr1IconSheetCount = 64;

String sr1IconAssetPath(int index) =>
    'assets/sr1/icons/icon_${index.clamp(0, sr1IconSheetCount - 1).toString().padLeft(3, '0')}.png';

/// 位图是否可作为图标（索引在表内且非 0 号空图）。
bool sr1HasIcon(int iconIndex) =>
    iconIndex >= 0 && iconIndex < sr1IconSheetCount;

class Sr1ItemIcon extends StatelessWidget {
  const Sr1ItemIcon({
    super.key,
    required this.catalog,
    required this.itemId,
    this.size = 36,
    this.showFrame = true,
  });

  final Sr1Catalog catalog;
  final int itemId;
  final double size;
  final bool showFrame;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final stats = catalog.item(itemId);
    final empty = itemId == 0 || stats == null;
    final iconIndex = stats?.kind ?? 0;
    final hasAsset = !empty && sr1HasIcon(iconIndex);

    // 图标底板一律黑色：游戏里物品图就是叠在黑色画面上渲染的，
    // 半透明/抗锯齿边缘在黑底上才不会出现灰边。空槽也保持黑底，
    // 整个背包/列表的格子视觉才统一。
    final frame = BoxDecoration(
      color: const Color(0xFF000000),
      border: Border.all(
        color: empty ? p.inkFaint.withValues(alpha: 0.45) : p.inkFaint,
        width: 1,
      ),
    );

    final Widget inner;
    if (hasAsset) {
      // scale: 1 让 24px 素材按原始像素比绘制 —— 否则会被当作 1x 位图
      // 再按 devicePixelRatio 缩下去，在桌面上看起来只有一半大。
      Widget img = Image.asset(
        sr1IconAssetPath(iconIndex),
        width: size,
        height: size,
        scale: 1.0,
        filterQuality: FilterQuality.none,
        fit: BoxFit.contain,
      );
      final tint = stats.color;
      // color 为 0 或纯白时不染色（原版那样直接贴图）。
      if (tint != 0 && (tint & 0xFFFFFF) != 0xFFFFFF) {
        img = ColorFiltered(
          colorFilter: ColorFilter.mode(_tintColor(tint), BlendMode.modulate),
          child: img,
        );
      }
      inner = img;
    } else {
      // 回退：类别首字徽章。
      final label = catalog.categoryLabel(itemId);
      inner = Text(
        empty ? '—' : (label.isEmpty ? '?' : label.characters.first),
        style: TextStyle(
          fontFamily: PixelFont.family,
          fontFamilyFallback: PixelFont.fallback,
          fontSize: size * (empty ? 0.5 : 0.4),
          fontWeight: FontWeight.w700,
          color: empty
              ? const Color(0xFF6B6B6B)
              : Color.lerp(Colors.white, p.accent, 0.35)!,
        ),
      );
    }

    if (!showFrame) return inner;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: frame,
      child: inner,
    );
  }

  /// `t[i][6]` 是 0xAARRGGBB，可能带高位，统一取低 24 位。
  static Color _tintColor(int color) => Color(0xFF000000 | (color & 0xFFFFFF));
}
