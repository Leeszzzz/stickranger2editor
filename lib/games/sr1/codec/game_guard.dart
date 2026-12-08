/// 一代存档的「进游戏不卡死」收敛器。
///
/// 复刻 `ranger.js` 的 `md()` 全部硬性检查。一代的检查大多是**等式型**的，
/// 不能只做 clamp，必须成对修正：
///
/// 1. 等级闸门：`等级 ≤ 已解锁关卡最高怪等级 + 12`
/// 2. 点数守恒：`Σ(SP + VIT+STR+DEX+MAG) == 8 × (等级 − 1)`
/// 3. 经验区间：`expFloor(等级) ≤ exp ≤ expCeil(等级)`
/// 4. 装备职业：武器 `job` 必须等于角色职业
///
/// 顺序很关键：先把等级压到闸门允许的上限 → 再按新等级补/收加点 →
/// 最后钳经验。反过来的话会先判「经验对得上旧等级」再降级，产生新的违规。
library;

import 'game_limits.dart';
import 'save_codec.dart';

/// 收敛结果。
class Sr1RepairResult {
  Sr1RepairResult({required this.changes});

  /// 人类可读的修正说明；空表示原数据本就合法。
  final List<String> changes;

  bool get isClean => changes.isEmpty;
}

/// 把 [cells]（固定前缀）与 [stageValues]（90 关）就地收敛到合法范围。
///
/// [stageMaxMonsterLevels] 是「已解锁关卡」的怪物最高等级，用于等级闸门。
/// [levelCapOverride] 若非空则直接用它当等级上限 —— 调用方（controller）
/// 已经算过闸门，并且知道「关卡表为空时不该设闸门」这类语境信息，
/// 由它下结论比让 guard 再猜一遍更可靠。
/// [weaponJob] 把物品 id 映射到武器 job（1..8）；返回 0 表示非武器。
Sr1RepairResult sr1Repair(
  List<int> cells,
  List<int> stageValues, {
  required List<int> stageMaxMonsterLevels,
  required int Function(int itemId) weaponJob,
  int? levelCapOverride,
}) {
  final changes = <String>[];

  // ---------- 1. 职业合法性 ----------
  for (var ch = 0; ch < sr1PartySize; ch++) {
    final job = cells[Sr1Fields.jobClass + ch] & 63;
    if (job > 8) {
      cells[Sr1Fields.jobClass + ch] = 0;
      changes.add('角色${ch + 1} 职业 $job → 0（无此职业）');
    }
  }

  // ---------- 2. 等级闸门 ----------
  // 原版只统计「已通关」关卡（bit1）的怪物等级；但解锁位同理生效，
  // 这里保守地同时计入已解锁关卡，避免出现「解锁了高关但等级超上限」。
  var maxMonsterLevel = 0;
  for (var i = 0; i < sr1StageCount; i++) {
    final v = i < stageValues.length ? stageValues[i] : 0;
    if (v == 0) continue;
    final lv = i < stageMaxMonsterLevels.length
        ? stageMaxMonsterLevels[i]
        : 0;
    if (lv > maxMonsterLevel) maxMonsterLevel = lv;
  }
  final gateCap = (levelCapOverride ??
          (maxMonsterLevel + Sr1Limits.levelGateBonus))
      .clamp(Sr1Limits.levelMin, Sr1Limits.levelMax);

  var level = sr1ReadBits(cells, Sr1Fields.playerLevel, 2);
  if (level < Sr1Limits.levelMin || level > Sr1Limits.levelMax) {
    final fixed = level.clamp(Sr1Limits.levelMin, Sr1Limits.levelMax);
    sr1WriteBits(cells, Sr1Fields.playerLevel, 2, fixed);
    changes.add('等级 $level → $fixed（超出 1..99）');
    level = fixed;
  }
  if (level > gateCap) {
    sr1WriteBits(cells, Sr1Fields.playerLevel, 2, gateCap);
    changes.add(levelCapOverride != null
        ? '等级 $level → $gateCap（按当前进度允许的上限收敛）'
        : '等级 $level → $gateCap（已解锁关卡最高怪等级 $maxMonsterLevel，'
            '上限为 $maxMonsterLevel + ${Sr1Limits.levelGateBonus}）');
    level = gateCap;
  }

  // 当前关卡（k）必须落在已解锁范围内，否则开局读图会失败。
  final curStage = sr1ReadBits(cells, Sr1Fields.currentStage, 2);
  if (curStage >= sr1StageCount) {
    sr1WriteBits(cells, Sr1Fields.currentStage, 2, sr1StageCount - 1);
    changes.add('当前关卡 $curStage → ${sr1StageCount - 1}（超出关卡总数）');
  } else if (curStage > 0) {
    final v = curStage < stageValues.length ? stageValues[curStage] : 0;
    if (v == 0) {
      sr1WriteBits(cells, Sr1Fields.currentStage, 2, 0);
      changes.add('当前关卡 $curStage 未解锁，已回到 0');
    }
  }

  // ---------- 3. 点数守恒 ----------
  _repairPointPool(cells, level, changes);

  // ---------- 4. 经验 ----------
  final exp = sr1ReadBits(cells, Sr1Fields.exp, 4);
  final expLo = Sr1Limits.expFloor(level);
  final expHi = Sr1Limits.expCeil(level);
  if (exp < expLo || exp > expHi) {
    final fixed = exp.clamp(expLo, expHi);
    sr1WriteBits(cells, Sr1Fields.exp, 4, fixed);
    changes.add('经验 $exp → $fixed（等级 $level 要求 $expLo..$expHi）');
  }

  // ---------- 5. 金币 ----------
  final gold = sr1ReadBits(cells, Sr1Fields.gold, 4);
  if (gold < Sr1Limits.goldMin || gold > Sr1Limits.goldMax) {
    final fixed = gold.clamp(Sr1Limits.goldMin, Sr1Limits.goldMax);
    sr1WriteBits(cells, Sr1Fields.gold, 4, fixed);
    changes.add('金币 $gold → $fixed（上限 ${Sr1Limits.goldMax}）');
  }

  // ---------- 6. HP ----------
  for (var ch = 0; ch < sr1PartySize; ch++) {
    final hp = sr1ReadBits(cells, Sr1Fields.hp + ch * 3, 3);
    if (hp < Sr1Limits.hpMin || hp > Sr1Limits.hpMax) {
      final fixed = hp.clamp(Sr1Limits.hpMin, Sr1Limits.hpMax);
      sr1WriteBits(cells, Sr1Fields.hp + ch * 3, 3, fixed);
      changes.add('角色${ch + 1} HP $hp → $fixed');
    }
  }

  // ---------- 7. 装备职业 ----------
  for (var ch = 0; ch < sr1PartySize; ch++) {
    final job = cells[Sr1Fields.jobClass + ch] & 63;
    for (var slot = 0; slot < sr1WeaponSlots; slot++) {
      final off = Sr1Fields.weapons + (ch * sr1WeaponSlots + slot) * 2;
      final itemId = sr1ReadBits(cells, off, 2);
      if (itemId == 0) continue;
      final itemJob = weaponJob(itemId);
      // 0 表示非武器（宝石 / 饰品），md() 对它们没有职业约束。
      if (itemJob != 0 && itemJob != job) {
        sr1WriteBits(cells, off, 2, 0);
        changes.add(
          '角色${ch + 1} 槽 ${slot + 1} 物品 $itemId 与职业 $job 不符，已清空',
        );
      }
    }
  }

  return Sr1RepairResult(changes: changes);
}

/// 点数守恒：把总点数调成 `8 × (等级 − 1)`。
///
/// 回收优先动技能点与 MAG/DEX，补足优先加 VIT，尽量少影响手感。
void _repairPointPool(List<int> cells, int level, List<String> changes) {
  final target = Sr1Limits.pointPool(level);
  final statOffsets = <List<int>>[
    [for (var c = 0; c < 4; c++) Sr1Fields.stats + (c * 4 + Sr1Stat.vit) * 2],
    [for (var c = 0; c < 4; c++) Sr1Fields.stats + (c * 4 + Sr1Stat.str) * 2],
    [for (var c = 0; c < 4; c++) Sr1Fields.stats + (c * 4 + Sr1Stat.dex) * 2],
    [for (var c = 0; c < 4; c++) Sr1Fields.stats + (c * 4 + Sr1Stat.mag) * 2],
  ];
  final spOffsets = [
    for (var c = 0; c < 4; c++) Sr1Fields.skillPoints + c * 2,
  ];

  // 先钳单项上限。
  for (final offs in statOffsets) {
    for (final off in offs) {
      final v = sr1ReadBits(cells, off, 2);
      if (v > Sr1Limits.statMax) {
        sr1WriteBits(cells, off, 2, Sr1Limits.statMax);
        changes.add('属性 $v → ${Sr1Limits.statMax}（单项上限）');
      }
    }
  }
  for (final off in spOffsets) {
    final v = sr1ReadBits(cells, off, 2);
    if (v > Sr1Limits.skillPointMax) {
      sr1WriteBits(cells, off, 2, Sr1Limits.skillPointMax);
      changes.add('技能点 $v → ${Sr1Limits.skillPointMax}（单项上限）');
    }
  }

  int total() {
    var sum = 0;
    for (final offs in statOffsets) {
      for (final off in offs) {
        sum += sr1ReadBits(cells, off, 2);
      }
    }
    for (final off in spOffsets) {
      sum += sr1ReadBits(cells, off, 2);
    }
    return sum;
  }

  var sum = total();
  if (sum == target) return;

  if (sum > target) {
    var excess = sum - target;
    // 回收顺序：技能点 → MAG → DEX → STR → VIT
    final order = <(List<int>, int)>[
      (spOffsets, Sr1Limits.skillPointMax),
      (statOffsets[Sr1Stat.mag], Sr1Limits.statMax),
      (statOffsets[Sr1Stat.dex], Sr1Limits.statMax),
      (statOffsets[Sr1Stat.str], Sr1Limits.statMax),
      (statOffsets[Sr1Stat.vit], Sr1Limits.statMax),
    ];
    for (final (offs, _) in order) {
      for (final off in offs) {
        if (excess <= 0) break;
        final v = sr1ReadBits(cells, off, 2);
        final take = v < excess ? v : excess;
        if (take > 0) {
          sr1WriteBits(cells, off, 2, v - take);
          excess -= take;
        }
      }
    }
  } else {
    var missing = target - sum;
    // 补足顺序：VIT → 技能点 → STR → DEX → MAG
    final order = <(List<int>, int)>[
      (statOffsets[Sr1Stat.vit], Sr1Limits.statMax),
      (spOffsets, Sr1Limits.skillPointMax),
      (statOffsets[Sr1Stat.str], Sr1Limits.statMax),
      (statOffsets[Sr1Stat.dex], Sr1Limits.statMax),
      (statOffsets[Sr1Stat.mag], Sr1Limits.statMax),
    ];
    for (final (offs, cap) in order) {
      for (final off in offs) {
        if (missing <= 0) break;
        final v = sr1ReadBits(cells, off, 2);
        final room = cap - v;
        if (room <= 0) continue;
        final add = room < missing ? room : missing;
        sr1WriteBits(cells, off, 2, v + add);
        missing -= add;
      }
    }
  }

  final after = total();
  changes.add(
    '点数总和 $sum → $after（等级 $level 要求恰好 $target，已自动调整加点）',
  );
}
