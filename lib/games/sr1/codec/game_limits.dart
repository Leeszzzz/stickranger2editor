/// Stick Ranger（一代）的硬性上限与防卡死约束。
///
/// 全部取自 `ranger.js` 的 `md()`：该函数每帧执行，任一条件不满足就会
/// 把渲染缓冲置空，下一帧写像素时抛异常，表现为游戏卡死。
///
/// 一代比二代严格得多，其中最关键的是**点数守恒等式**：
/// `Σ(skillPoint + VIT + STR + DEX + MAG) == 8 × (等级 − 1)`。
/// 也就是说单纯改等级必然触发校验，必须同时把加点补足/回收。
library;

/// 状态与修改日志里用到的字段标识。
enum Sr1FieldViolation {
  level('等级'),
  currentStage('当前关卡'),
  exp('经验'),
  gold('金币'),
  skillPoint('技能点'),
  stat('属性点'),
  pointPool('点数总和'),
  jobClass('职业'),
  equipment('装备'),
  stageGate('进度与等级'),
  hp('HP');

  const Sr1FieldViolation(this.label);
  final String label;
}

abstract final class Sr1Limits {
  /// 队伍人数：一代固定 4 人（存档里还留了 4 个空槽）。
  static const partyMin = 1;
  static const partyMax = 4;

  static const levelMin = 1;
  static const levelMax = 99;

  /// 经验与金币上限（`md()` 里直接判 `9999999`）。
  static const expMin = 0;
  static const expMax = 9999999;
  static const goldMin = 0;
  static const goldMax = 9999999;

  /// 单项属性（VIT / STR / DEX / MAG）与技能点上限。
  static const statMin = 0;
  static const statMax = 196;
  static const skillPointMin = 0;
  static const skillPointMax = 196;

  /// HP 上限：存档里占 3 个 6-bit（18 位）。
  static const hpMin = 0;
  static const hpMax = 262143;

  /// 关卡总数（`Zc`）。
  static const stageCount = 90;
  static const stageMin = 0;
  static const stageMax = 89;

  /// **等级闸门**：等级不得超过「已通关卡最高怪等级 + 12」。
  ///
  /// 原版判定写死 +10/12 两处，实测（用原版 `md()` 逐档验证）真正生效的
  /// 门槛是 `已通关最高怪等级 + 12`：`L13` 只通 Town（怪 Lv0）会被拦，
  /// `L12` 通过；`L29` 只通 Castle Gate（怪 Lv16）会被拦，`L28` 通过。
  static const levelGateBonus = 12;

  /// 每升一级获得的点数（`Xd()` 里 `Gb[0] = Fb[0]`，每级 +8）。
  static const pointsPerLevel = 8;

  /// 等级 L 允许的经验下限：`1000·(L-1)·L/2`；L ≥ 98 之后收敛到 4753000。
  static int expFloor(int level) {
    if (level >= 98) return 4753000;
    if (level <= 1) return 0;
    return 1000 * (level - 1) * level ~/ 2;
  }

  /// 等级 L 允许的经验上限：下限 + `1000·L`；L ≥ 98 之后放开到 9999999。
  static int expCeil(int level) {
    if (level >= 98) return expMax;
    return expFloor(level) + 1000 * level;
  }

  /// 该等级应有的总点数。
  static int pointPool(int level) => pointsPerLevel * (level - 1);

  /// 单人点数池上限（4 项属性 × 196）。
  static const singleCharacterPointMax = statMax * 4;

  /// 已通关卡里怪物的最高等级；关卡 data 由 catalog 提供。
  static int levelCapForCleared(Iterable<int> clearedStageMaxLevels) {
    var maxMonsterLevel = 0;
    for (final lv in clearedStageMaxLevels) {
      if (lv > maxMonsterLevel) maxMonsterLevel = lv;
    }
    return maxMonsterLevel + levelGateBonus;
  }

  /// 某职业可用的武器 job 值。
  ///
  /// 一代里武器的 `job` 必须与角色职业严格相等（`md()` 里
  /// `v(r[4+a],5) != bc[a]` 直接判非法），所以这里只是把「装备类」的
  /// 判定收拢到一处，方便 UI 过滤。
  static bool weaponFitsJob(int weaponJob, int characterJob) =>
      weaponJob == characterJob;
}
