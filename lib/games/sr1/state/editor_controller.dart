/// 一代编辑器的全局状态。
///
/// 与二代不同，一代的存档校验是「等式型」的：改等级必须同步改加点，
/// 否则进游戏直接卡死。所以这里所有会破坏守恒的 setter 都在**同一次**
/// 修改里补齐等式，UI 层不需要关心。
library;

import 'package:flutter/foundation.dart';

import '../codec/game_guard.dart';
import '../codec/game_limits.dart';
import '../codec/save_codec.dart';
import '../models/game_data.dart';

/// 一代存档里的一个角色（4 人小队）。
class Sr1Character {
  const Sr1Character({
    required this.index,
    required this.job,
    required this.skillPoints,
    required this.vit,
    required this.str,
    required this.dex,
    required this.mag,
    required this.hp,
    required this.weapons,
  });

  final int index;
  final int job;
  final int skillPoints;
  final int vit;
  final int str;
  final int dex;
  final int mag;
  final int hp;

  /// 3 个武器 / 饰品槽的物品 id。
  final List<int> weapons;

  int get statTotal => vit + str + dex + mag;
  int get pointTotal => statTotal + skillPoints;
  int weaponAt(int slot) =>
      slot >= 0 && slot < weapons.length ? weapons[slot] : 0;
}

class Sr1EditorController extends ChangeNotifier {
  Sr1EditorController({required Sr1Catalog catalog}) : _catalog = catalog;

  Sr1Catalog _catalog;
  List<int>? _cells;
  List<int>? _stages;
  String? _sourceString;
  String? _decodeWarning;
  List<String> _repairLog = const [];

  Sr1Catalog get catalog => _catalog;
  bool get hasSave => _cells != null;
  String? get sourceString => _sourceString;
  String? get decodeWarning => _decodeWarning;
  List<String> get repairLog => _repairLog;
  bool get hasRepair => _repairLog.isNotEmpty;

  void replaceCatalog(Sr1Catalog catalog) {
    _catalog = catalog;
    notifyListeners();
  }

  /// 仅供测试：直接拿到内部 cells 以便制造非法状态。
  List<int> get rawCellsForTest => _cells!;

  /// 解析存档；失败返回错误消息。
  String? loadFromString(String saveStr) {
    final Sr1DecodeResult r;
    try {
      r = sr1Decode(saveStr);
    } on FormatException catch (e) {
      return e.message;
    } catch (e) {
      return '解码失败：$e';
    }

    // 先把关卡位挂上去，levelCap 才能基于本存档的进度算闸门。
    _cells = r.cells;
    _stages = r.stageValues;
    final cap = levelCap;

    final repair = sr1Repair(
      r.cells,
      r.stageValues,
      stageMaxMonsterLevels: [
        for (var i = 0; i < sr1StageCount; i++) _catalog.stageMaxMonsterLevel(i),
      ],
      weaponJob: _weaponJobOf,
      levelCapOverride: cap,
    );

    _sourceString = saveStr.trim();
    _decodeWarning = r.checksumWarning;
    _repairLog = repair.changes;
    notifyListeners();
    return null;
  }

  void unload() {
    _cells = null;
    _stages = null;
    _sourceString = null;
    _decodeWarning = null;
    _repairLog = const [];
    notifyListeners();
  }

  /// 编码为存档字符串；未载入时返回 null。
  String? encode() {
    final cells = _cells;
    final stages = _stages;
    if (cells == null || stages == null) return null;
    return sr1Encode(cells, stages);
  }

  void _edit(void Function(List<int> cells, List<int> stages) fn) {
    final cells = _cells;
    final stages = _stages;
    if (cells == null || stages == null) return;
    fn(cells, stages);
    notifyListeners();
  }

  // ==================== 总览 ====================

  String get userKey => [
        for (var i = 0; i < 8; i++)
          sr1Alphabet[_cells![Sr1Fields.userKey + i] & 63],
      ].join();

  int get level => _cells == null ? 0 : sr1ReadBits(_cells!, Sr1Fields.playerLevel, 2);
  /// 当前所在关卡（k，开局读图的起点）。
  int get currentStage =>
      _cells == null ? 0 : sr1ReadBits(_cells!, Sr1Fields.currentStage, 2);
  int get exp => _cells == null ? 0 : sr1ReadBits(_cells!, Sr1Fields.exp, 4);
  int get gold => _cells == null ? 0 : sr1ReadBits(_cells!, Sr1Fields.gold, 4);

  /// 当前等级应有的点数总和。
  int get expectedPoints => Sr1Limits.pointPool(level);

  /// 实际点数总和（4 角色 × 4 属性 + 技能点）。
  int get actualPoints {
    final c = _cells;
    if (c == null) return 0;
    var sum = 0;
    for (var ch = 0; ch < sr1PartySize; ch++) {
      sum += sr1ReadBits(c, Sr1Fields.skillPoints + ch * 2, 2);
      for (var s = 0; s < 4; s++) {
        sum += sr1ReadBits(c, Sr1Fields.stats + (ch * 4 + s) * 2, 2);
      }
    }
    return sum;
  }

  /// 点数是否守恒（守恒才不会被游戏拦下）。
  bool get pointsBalanced => actualPoints == expectedPoints;
  int get pointsDelta => actualPoints - expectedPoints;

  /// 当前允许的等级上限（由已解锁关卡的最高怪等级推出）。
  int get levelCap {
    final stages = _stages;
    if (stages == null) return Sr1Limits.levelMax;
    var maxMonster = 0;
    for (var i = 0; i < sr1StageCount; i++) {
      if (i >= stages.length || stages[i] == 0) continue;
      final lv = _catalog.stageMaxMonsterLevel(i);
      if (lv > maxMonster) maxMonster = lv;
    }
    // 没有任何关卡数据（例如离线占位）时不设闸门，否则会被卡在 12 级。
    if (maxMonster == 0 && _catalog.stages.isEmpty) return Sr1Limits.levelMax;
    return (maxMonster + Sr1Limits.levelGateBonus)
        .clamp(Sr1Limits.levelMin, Sr1Limits.levelMax);
  }

  /// 最高已解锁关卡（用于总览展示）。
  int get highestUnlockedStage {
    final stages = _stages;
    if (stages == null) return 0;
    var last = 0;
    for (var i = 0; i < stages.length; i++) {
      if (stages[i] != 0) last = i;
    }
    return last;
  }

  int get clearedStageCount {
    final stages = _stages;
    if (stages == null) return 0;
    var n = 0;
    for (final v in stages) {
      if (v & sr1StageClearedBit != 0) n++;
    }
    return n;
  }

  /// 设置等级，同时把加点补/收到 `8 × (等级 − 1)`。
  void setLevel(int value) => _edit((c, _) {
        final target = value.clamp(Sr1Limits.levelMin, levelCap);
        sr1WriteBits(c, Sr1Fields.playerLevel, 2, target);
        _rebalance(c, target);
        _clampExpTo(c, target);
      });

  void setExp(int value) => _edit((c, _) {
        final lv = sr1ReadBits(c, Sr1Fields.playerLevel, 2);
        sr1WriteBits(
          c,
          Sr1Fields.exp,
          4,
          value.clamp(Sr1Limits.expFloor(lv), Sr1Limits.expCeil(lv)),
        );
      });

  void setGold(int value) => _edit(
        (c, _) => sr1WriteBits(
          c,
          Sr1Fields.gold,
          4,
          value.clamp(Sr1Limits.goldMin, Sr1Limits.goldMax),
        ),
      );

  /// 设置当前关卡。只允许选已解锁的关卡。
  void setCurrentStage(int value) => _edit((c, stages) {
        final v = value.clamp(0, sr1StageCount - 1);
        if (v > 0 && (v >= stages.length || stages[v] == 0)) return;
        sr1WriteBits(c, Sr1Fields.currentStage, 2, v);
      });

  /// 把加点在 4 个角色之间重新均摊到 `8 × (等级 − 1)`。
  void _rebalance(List<int> c, int level) {
    final target = Sr1Limits.pointPool(level);
    final slots = <int>[
      for (var ch = 0; ch < sr1PartySize; ch++) Sr1Fields.skillPoints + ch * 2,
      for (var ch = 0; ch < sr1PartySize; ch++)
        for (var s = 0; s < 4; s++) Sr1Fields.stats + (ch * 4 + s) * 2,
    ];

    var current = 0;
    for (final off in slots) {
      current += sr1ReadBits(c, off, 2);
    }
    if (current == target) return;

    if (current > target) {
      var excess = current - target;
      for (final off in slots) {
        if (excess <= 0) break;
        final v = sr1ReadBits(c, off, 2);
        final take = v < excess ? v : excess;
        sr1WriteBits(c, off, 2, v - take);
        excess -= take;
      }
      return;
    }

    var missing = target - current;
    // 补点优先均匀铺开，让每个角色都有分。
    for (final off in slots) {
      if (missing <= 0) break;
      final v = sr1ReadBits(c, off, 2);
      final cap = Sr1Limits.statMax;
      final room = cap - v;
      if (room <= 0) continue;
      final add = room < missing ? room : missing;
      sr1WriteBits(c, off, 2, v + add);
      missing -= add;
    }
  }

  void _clampExpTo(List<int> c, int level) {
    final exp = sr1ReadBits(c, Sr1Fields.exp, 4);
    final lo = Sr1Limits.expFloor(level);
    final hi = Sr1Limits.expCeil(level);
    if (exp < lo || exp > hi) {
      sr1WriteBits(c, Sr1Fields.exp, 4, exp.clamp(lo, hi));
    }
  }

  // ==================== 角色 ====================

  List<Sr1Character> get characters {
    final c = _cells;
    if (c == null) return const [];
    return [
      for (var ch = 0; ch < sr1PartySize; ch++)
        Sr1Character(
          index: ch,
          job: c[Sr1Fields.jobClass + ch] & 63,
          skillPoints: sr1ReadBits(c, Sr1Fields.skillPoints + ch * 2, 2),
          vit: sr1ReadBits(c, Sr1Fields.stats + (ch * 4 + Sr1Stat.vit) * 2, 2),
          str: sr1ReadBits(c, Sr1Fields.stats + (ch * 4 + Sr1Stat.str) * 2, 2),
          dex: sr1ReadBits(c, Sr1Fields.stats + (ch * 4 + Sr1Stat.dex) * 2, 2),
          mag: sr1ReadBits(c, Sr1Fields.stats + (ch * 4 + Sr1Stat.mag) * 2, 2),
          hp: sr1ReadBits(c, Sr1Fields.hp + ch * 3, 3),
          weapons: [
            for (var slot = 0; slot < sr1WeaponSlots; slot++)
              sr1ReadBits(c, Sr1Fields.weapons + (ch * sr1WeaponSlots + slot) * 2, 2),
          ],
        ),
    ];
  }

  Sr1Character character(int index) => characters[index];

  /// 改职业。换职业会清空该角色的武器（否则职业校验不过）。
  void setJob(int ch, int job) => _edit((c, _) {
        final j = job.clamp(0, 8);
        c[Sr1Fields.jobClass + ch] = j;
        for (var slot = 0; slot < sr1WeaponSlots; slot++) {
          final off = Sr1Fields.weapons + (ch * sr1WeaponSlots + slot) * 2;
          final id = sr1ReadBits(c, off, 2);
          if (id == 0) continue;
          final wj = _weaponJobOf(id);
          if (wj != 0 && wj != j) sr1WriteBits(c, off, 2, 0);
        }
      });

  /// 改属性点。会自动从其它属性借/还，保持点数守恒。
  void setStat(int ch, int stat, int value) => _edit((c, _) {
        final off = Sr1Fields.stats + (ch * 4 + stat) * 2;
        _setWithBalance(c, off, value, Sr1Limits.statMax);
      });

  void setSkillPoint(int ch, int value) => _edit((c, _) {
        final off = Sr1Fields.skillPoints + ch * 2;
        _setWithBalance(c, off, value, Sr1Limits.skillPointMax);
      });

  /// 把 [off] 设为 [value]，并保证总点数不变。
  ///
  /// 加点的上限不是硬上限 196，而是「当前值 + 其它槽位可让出的总量」——
  /// 否则会出现「这一项加满了，但总账多出来」的失衡。
  void _setWithBalance(List<int> c, int off, int value, int hardMax) {
    final old = sr1ReadBits(c, off, 2);
    var v = value.clamp(Sr1Limits.statMin, hardMax);
    if (v == old) return;

    if (v > old) {
      final available = _availableFromOthers(c, off);
      final maxAddable = old + available;
      if (v > maxAddable) v = maxAddable;
    }
    if (v == old) return;

    sr1WriteBits(c, off, 2, v);
    _absorbDelta(c, v - old, skipOff: off);
  }

  /// 其它槽位还能让出多少点（用于给单项加点的上限）。
  int _availableFromOthers(List<int> c, int skipOff) {
    var available = 0;
    for (final off in _allPointSlots()) {
      if (off == skipOff) continue;
      available += sr1ReadBits(c, off, 2);
    }
    return available;
  }

  /// 所有参与点数守恒的槽位（4 角色 × (技能点 + 4 属性)）。
  List<int> _allPointSlots() => [
        for (var ch = 0; ch < sr1PartySize; ch++)
          Sr1Fields.skillPoints + ch * 2,
        for (var ch = 0; ch < sr1PartySize; ch++)
          for (var s = 0; s < 4; s++)
            Sr1Fields.stats + (ch * 4 + s) * 2,
      ];

  /// 把 [delta] 的差额从其它槽位吸收掉（正数表示刚加了点，需要从别处扣）。
  void _absorbDelta(List<int> c, int delta, {required int skipOff}) {
    if (delta == 0) return;
    final others = _allPointSlots()..remove(skipOff);

    if (delta > 0) {
      var excess = delta;
      for (final off in others) {
        if (excess <= 0) break;
        final v = sr1ReadBits(c, off, 2);
        final take = v < excess ? v : excess;
        sr1WriteBits(c, off, 2, v - take);
        excess -= take;
      }
    } else {
      var missing = -delta;
      for (final off in others) {
        if (missing <= 0) break;
        final v = sr1ReadBits(c, off, 2);
        final room = Sr1Limits.statMax - v;
        if (room <= 0) continue;
        final add = room < missing ? room : missing;
        sr1WriteBits(c, off, 2, v + add);
        missing -= add;
      }
    }
  }

  void setHp(int ch, int value) => _edit(
        (c, _) => sr1WriteBits(
          c,
          Sr1Fields.hp + ch * 3,
          3,
          value.clamp(Sr1Limits.hpMin, Sr1Limits.hpMax),
        ),
      );

  /// 设置武器槽。会校验职业，不匹配的武器拒收。
  void setWeapon(int ch, int slot, int itemId) => _edit((c, _) {
        final off = Sr1Fields.weapons + (ch * sr1WeaponSlots + slot) * 2;
        if (itemId == 0) {
          sr1WriteBits(c, off, 2, 0);
          return;
        }
        final job = c[Sr1Fields.jobClass + ch] & 63;
        final wj = _weaponJobOf(itemId);
        // 非武器（宝石等）无职业限制；武器必须同职业。
        final safe = (wj == 0 || wj == job) ? itemId : 0;
        sr1WriteBits(c, off, 2, safe.clamp(0, 4095));
      });

  // ==================== 背包 ====================

  int itemInfo(int slot) {
    final c = _cells;
    if (c == null) return 0;
    return sr1ReadBits(
      c,
      Sr1Fields.items + slot * 6,
      2,
    );
  }

  /// 背包第 [slot] 格的物品 id。
  int inventoryItem(int slot) {
    final c = _cells;
    if (c == null || slot < 0 || slot >= sr1InventorySlots) return 0;
    return sr1ReadBits(c, Sr1Fields.items + slot * 6, 2);
  }

  /// 背包第 [slot] 格的等级（第二字段，`Ac[16..40]`）。
  int inventoryLevel(int slot) {
    final c = _cells;
    if (c == null || slot < 0 || slot >= sr1InventorySlots) return 0;
    return sr1ReadBits(c, Sr1Fields.items + slot * 6 + 2, 2);
  }

  int get inventoryTotal {
    var n = 0;
    for (var i = 0; i < sr1InventorySlots; i++) {
      if (inventoryItem(i) != 0) n++;
    }
    return n;
  }

  void setInventoryItem(int slot, int itemId) => _edit((c, _) {
        if (slot < 0 || slot >= sr1InventorySlots) return;
        final off = Sr1Fields.items + slot * 6;
        sr1WriteBits(c, off, 2, itemId.clamp(0, 4095));
        if (itemId == 0) sr1WriteBits(c, off + 2, 2, 0);
      });

  void setInventoryLevel(int slot, int value) => _edit((c, _) {
        if (slot < 0 || slot >= sr1InventorySlots) return;
        sr1WriteBits(
          c,
          Sr1Fields.items + slot * 6 + 2,
          2,
          value.clamp(0, Sr1Limits.statMax),
        );
      });

  /// 清空背包。
  void clearInventory() => _edit((c, _) {
        for (var i = 0; i < sr1InventorySlots; i++) {
          final off = Sr1Fields.items + i * 6;
          sr1WriteBits(c, off, 2, 0);
          sr1WriteBits(c, off + 2, 2, 0);
        }
      });

  // ==================== 进度 ====================

  bool stageUnlocked(int id) =>
      _stages != null && id >= 0 && id < _stages!.length
          ? (_stages![id] & sr1StageUnlockedBit) != 0
          : false;

  bool stageCleared(int id) =>
      _stages != null && id >= 0 && id < _stages!.length
          ? (_stages![id] & sr1StageClearedBit) != 0
          : false;

  void setStageUnlocked(int id, bool unlocked) => _edit((c, stages) {
        if (id < 0 || id >= stages.length) return;
        stages[id] = unlocked
            ? stages[id] | sr1StageUnlockedBit
            : stages[id] & ~sr1StageUnlockedBit;
      });

  void setStageCleared(int id, bool cleared) => _edit((c, stages) {
        if (id < 0 || id >= stages.length) return;
        // 通关必然解锁。
        stages[id] = cleared
            ? stages[id] | sr1StageClearedBit | sr1StageUnlockedBit
            : stages[id] & ~sr1StageClearedBit;
        // 通关高关会让等级闸门放宽，顺手把经验/等级重新收敛一遍。
        _clampExpTo(c, sr1ReadBits(c, Sr1Fields.playerLevel, 2));
      });

  /// 解锁并通关全部关卡。
  void unlockAllStages() => _edit((c, stages) {
        for (var i = 0; i < stages.length; i++) {
          stages[i] = sr1StageUnlockedBit | sr1StageClearedBit;
        }
        _clampExpTo(c, sr1ReadBits(c, Sr1Fields.playerLevel, 2));
      });

  void clearAllStages() => _edit((c, stages) {
        for (var i = 0; i < stages.length; i++) {
          stages[i] = 0;
        }
        final lv = sr1ReadBits(c, Sr1Fields.playerLevel, 2);
        final cap = levelCap;
        if (lv > cap) {
          sr1WriteBits(c, Sr1Fields.playerLevel, 2, cap);
          _rebalance(c, cap);
        }
        _clampExpTo(c, sr1ReadBits(c, Sr1Fields.playerLevel, 2));
      });

  // ==================== 选项 ====================

  bool autoMove(int ch) => _cells![Sr1Fields.options + ch] > 0;

  void setAutoMove(int ch, bool v) =>
      _edit((c, _) => c[Sr1Fields.options + ch] = v ? 1 : 0);

  int get miscRaw => _cells == null ? 0 : _cells![Sr1Fields.misc];

  // ==================== 内部 ====================

  /// 物品 → 武器 job；非武器返回 0。
  int _weaponJobOf(int itemId) {
    final s = _catalog.item(itemId);
    if (s == null) return 0;
    return s.job >= 1 && s.job <= 8 ? s.job : 0;
  }

  /// 该角色可装备的武器列表。
  List<int> weaponsFor(int ch) {
    final job = character(ch).job;
    if (job < 1 || job > 8) return const [];
    return _catalog.weaponsForJob(job);
  }

  /// 载入后的自我检查（用于 UI 提示）。
  List<String> audit() {
    final issues = <String>[];
    if (!hasSave) return issues;
    if (!pointsBalanced) {
      issues.add(
        '点数不守恒：实际 $actualPoints / 应为 $expectedPoints'
        '（差 ${pointsDelta > 0 ? '+' : ''}$pointsDelta）',
      );
    }
    if (level > levelCap) {
      issues.add('等级 $level 超过当前进度允许的上限 $levelCap');
    }
    final lo = Sr1Limits.expFloor(level);
    final hi = Sr1Limits.expCeil(level);
    if (exp < lo || exp > hi) {
      issues.add('经验 $exp 不在 $lo..$hi 区间');
    }
    return issues;
  }
}
