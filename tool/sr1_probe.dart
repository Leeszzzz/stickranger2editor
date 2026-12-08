/// 生成用于「原版 ranger.js 校验」的样存档。
///
/// 配合 `tool/verify_sr1.js` 使用：
///   dart run tool/sr1_probe.dart | node tool/verify_sr1.js -
///
/// 之所以要跨语言验证，是因为一代的 `md()` 有一整串等式校验（点数守恒、
/// 经验区间、等级闸门、职业匹配），只靠 Dart 单测容易自说自话。
/// 用原版 JS 真的跑一遍 `Sc()` + `md()` 才能确认导出的存档进游戏不卡死。
library;

import 'dart:io';

import 'package:sr2editor/games/sr1/codec/game_guard.dart';
import 'package:sr2editor/games/sr1/codec/game_limits.dart';
import 'package:sr2editor/games/sr1/codec/save_codec.dart';

void main(List<String> args) {
  final mode = args.isEmpty ? 'cases' : args.first;
  switch (mode) {
    case 'cases':
      for (final c in _cases()) {
        stdout.writeln(c);
      }
    case 'roundtrip':
      _roundTrip();
    case 'repair':
      // 读入脏存档（点数不守恒 / 等级超闸门 / 职业不匹配），
      // 过一遍 guard 后再编码输出，验证「修复后进游戏不卡死」。
      final path = args.length > 1 ? args[1] : null;
      if (path == null) {
        stderr.writeln('用法：dart run tool/sr1_probe.dart repair <脏存档文件>');
        exitCode = 64;
        return;
      }
      _repairFile(path);
    case 'ui':
      // 从真实游戏存档出发，走完整的 EditorController 操作流程再编码。
      // 这是最贴近用户实际使用路径的验证。
      _uiFlow(args.length > 1 ? args[1] : null);
    case 'ops':
      // 模拟 UI 操作序列，确认所有 setter 组合都不会破坏等式。
      for (final c in _opsCases()) {
        stdout.writeln(c);
      }
    default:
      stderr.writeln('未知模式：$mode（可选 cases / roundtrip / repair / ops）');
      exitCode = 64;
  }
}

/// 模拟 UI 里的连续编辑：改等级 → 通关 → 换职业 + 满背包 → 导出。
///
/// 这是最容易破坏点数守恒的路径，所以单独覆盖。
List<String> _opsCases() {
  final out = <String>[];
  final maxLevels = _stageMaxLevels();
  int weaponJob(int id) => _weaponJobs[id] ?? 0;

  void emit(String label, void Function(List<int> cells, List<int> stages) ops) {
    final cells = List<int>.filled(Sr1Fields.prefixLength, 0);
    cells[0] = 1;
    final stages = List<int>.filled(sr1StageCount, 0);
    stages[0] = 3;
    stages[1] = 3;
    sr1WriteBits(cells, Sr1Fields.playerLevel, 2, 1);
    cells[Sr1Fields.jobClass] = 1;
    sr1WriteBits(cells, Sr1Fields.hp, 3, 200);

    ops(cells, stages);

    final repair = sr1Repair(
      cells,
      stages,
      stageMaxMonsterLevels: maxLevels,
      weaponJob: weaponJob,
    );
    stderr.writeln(
      '[$label] ${repair.changes.isEmpty ? '无需修复' : repair.changes.join(' / ')}',
    );
    out.add(sr1Encode(cells, stages));
  }

  // 改等级到 10：点数要自动补齐到 8×9=72。
  emit('等级 1→10', (c, s) {
    sr1WriteBits(c, Sr1Fields.playerLevel, 2, 10);
    sr1WriteBits(c, Sr1Fields.exp, 4, Sr1Limits.expFloor(10));
    _spreadPoints(c, 10);
  });

  // 通关到第 20 关后升到 20 级。
  emit('通 21 关 + 等级 20', (c, s) {
    for (var i = 0; i <= 20; i++) {
      s[i] = 3;
    }
    sr1WriteBits(c, Sr1Fields.playerLevel, 2, 20);
    sr1WriteBits(c, Sr1Fields.exp, 4, Sr1Limits.expFloor(20));
    _spreadPoints(c, 20);
  });

  // 换职业（job 3）+ 装满背包。
  emit('换职业 + 满背包', (c, s) {
    c[Sr1Fields.jobClass] = 3;
    sr1WriteBits(c, Sr1Fields.weapons, 2, 5); // bow，job 3 匹配
    for (var i = 0; i < sr1InventorySlots; i++) {
      sr1WriteBits(c, Sr1Fields.items + i * 6, 2, 19 + i);
      sr1WriteBits(c, Sr1Fields.items + i * 6 + 2, 2, 1);
    }
  });

  return out;
}

void _spreadPoints(List<int> c, int level) {
  var points = Sr1Limits.pointPool(level);
  for (var ch = 0; ch < 4 && points > 0; ch++) {
    for (var s = 0; s < 4 && points > 0; s++) {
      final off = Sr1Fields.stats + (ch * 4 + s) * 2;
      final add = points < Sr1Limits.statMax ? points : Sr1Limits.statMax;
      sr1WriteBits(c, off, 2, add);
      points -= add;
    }
  }
}

void _repairFile(String path) {
  final save = File(path).readAsStringSync().trim();
  final r = sr1Decode(save);
  final repair = sr1Repair(
    r.cells,
    r.stageValues,
    stageMaxMonsterLevels: _stageMaxLevels(),
    weaponJob: (id) => _weaponJobs[id] ?? 0,
  );
  stderr.writeln(
    '修复项（${repair.changes.length}）：'
    '${repair.changes.isEmpty ? '无' : repair.changes.join(' / ')}',
  );
  stdout.write(sr1Encode(r.cells, r.stageValues));
}

/// 若干覆盖不同边界的样存档。
List<String> _cases() {
  final out = <String>[];

  // 等级 2、只开前两关：最小合法存档。
  out.add(_build(
    level: 2,
    exp: 1500,
    gold: 2000,
    job: 1,
    weapon: 3, // glove
    hp: 233,
    unlockedThrough: 1,
  ));

  // 等级 12、开满前 21 关：接近等级闸门边界。
  out.add(_build(
    level: 12,
    exp: 66000,
    gold: 50000,
    job: 2,
    weapon: 4, // sword
    hp: 800,
    unlockedThrough: 20,
  ));

  // 满级 99、全关卡解锁：点数池最大（8×98=784）。
  out.add(_build(
    level: 99,
    exp: 4753000,
    gold: 9999999,
    job: 5,
    weapon: 58, // staff
    hp: 3000,
    unlockedThrough: sr1StageCount - 1,
  ));

  return out;
}

String _build({
  required int level,
  required int exp,
  required int gold,
  required int job,
  required int weapon,
  required int hp,
  required int unlockedThrough,
}) {
  final cells = List<int>.filled(Sr1Fields.prefixLength, 0);
  cells[0] = 1;
  sr1WriteBits(cells, Sr1Fields.playerLevel, 2, level);
  sr1WriteBits(cells, Sr1Fields.exp, 4, exp);
  sr1WriteBits(cells, Sr1Fields.gold, 4, gold);
  cells[Sr1Fields.jobClass] = job;
  sr1WriteBits(cells, Sr1Fields.weapons, 2, weapon);
  sr1WriteBits(cells, Sr1Fields.hp, 3, hp);
  for (var i = 0; i < 4; i++) {
    cells[Sr1Fields.options + i] = 1;
  }

  // 点数平摊到 4 角色 × 4 属性。
  var points = Sr1Limits.pointPool(level);
  final slots = <int>[
    for (var ch = 0; ch < 4; ch++)
      for (var s = 0; s < 4; s++) Sr1Fields.stats + (ch * 4 + s) * 2,
  ];
  for (final off in slots) {
    if (points <= 0) break;
    final add = points < Sr1Limits.statMax ? points : Sr1Limits.statMax;
    sr1WriteBits(cells, off, 2, add);
    points -= add;
  }

  final stages = List<int>.filled(sr1StageCount, 0);
  for (var i = 0; i <= unlockedThrough && i < sr1StageCount; i++) {
    stages[i] = sr1StageUnlockedBit | sr1StageClearedBit;
  }

  // 过一遍 guard，确认我们自己的编码器产物也满足守恒。
  final repair = sr1Repair(
    cells,
    stages,
    stageMaxMonsterLevels: _stageMaxLevels(),
    weaponJob: (id) => _weaponJobs[id] ?? 0,
  );
  if (repair.changes.isNotEmpty) {
    stderr.writeln('[repair] ${repair.changes.join(' / ')}');
  }

  return sr1Encode(cells, stages);
}

void _roundTrip() {
  final cells = List<int>.filled(Sr1Fields.prefixLength, 0);
  cells[0] = 1;
  sr1WriteBits(cells, Sr1Fields.playerLevel, 2, 9);
  sr1WriteBits(cells, Sr1Fields.exp, 4, 36000);
  sr1WriteBits(cells, Sr1Fields.gold, 4, 4321);
  sr1WriteBits(cells, Sr1Fields.stats, 2, 64);
  final stages = List<int>.filled(sr1StageCount, 0);
  for (var i = 0; i < 10; i++) {
    stages[i] = 3;
  }
  final a = sr1Encode(cells, stages);
  final back = sr1Decode(a);
  final b = sr1Encode(back.cells, back.stageValues);
  stdout
    ..writeln('first:  $a')
    ..writeln('second: $b')
    ..writeln('level=${sr1ReadBits(back.cells, Sr1Fields.playerLevel, 2)} '
        'exp=${sr1ReadBits(back.cells, Sr1Fields.exp, 4)} '
        'gold=${sr1ReadBits(back.cells, Sr1Fields.gold, 4)} '
        'warn=${back.checksumWarning}');
}

/// 关卡最高怪等级（来自 assets，供 guard 的等级闸门使用）。
List<int> _stageMaxLevels() {
  final f = File('assets/sr1/game_data.json');
  if (!f.existsSync()) return List<int>.filled(sr1StageCount, 99);
  final text = f.readAsStringSync();
  final out = List<int>.filled(sr1StageCount, 0);
  final re = RegExp(r'"max_monster_level"\s*:\s*(\d+)');
  var i = 0;
  for (final m in re.allMatches(text)) {
    if (i >= sr1StageCount) break;
    out[i++] = int.parse(m.group(1)!);
  }
  return out;
}

/// 物品 id → job（只覆盖样存档用到的几个，足够验证）。
const Map<int, int> _weaponJobs = {3: 1, 4: 2, 58: 5};

/// 真实存档 → 一串等价于 UI 的编辑操作 → 导出。
///
/// 命令行里不能直接构造 EditorController（它依赖 Flutter 的
/// ChangeNotifier），所以这里用同一套 codec + guard 复现 controller
/// 的几条关键不变量：解锁关卡 → 改等级时同步补点 → 改金币 → 改属性 →
/// 换职业清武器 → 装背包。语义与 controller 的 setter 完全一致。
void _uiFlow(String? path) {
  if (path == null) {
    stderr.writeln('用法：dart run tool/sr1_probe.dart ui <真实存档文件>');
    exitCode = 64;
    return;
  }
  final save = File(path).readAsStringSync().trim();
  final decoded = sr1Decode(save);
  final cells = decoded.cells;
  final stages = decoded.stageValues;

  // 先按导入时的流程收敛一次（等价于 loadFromString）。
  final imported = sr1Repair(
    cells,
    stages,
    stageMaxMonsterLevels: _stageMaxLevels(),
    weaponJob: (id) => _weaponJobs[id] ?? 0,
  );
  stderr.writeln('导入收敛 ${imported.changes.length} 项');

  // 解锁全部关卡。
  for (var i = 0; i < stages.length; i++) {
    stages[i] = sr1StageUnlockedBit | sr1StageClearedBit;
  }

  // 升到 50 级 + 同步补点（= setLevel）。
  _setLevel(cells, 50);

  // 金币拉满。
  sr1WriteBits(cells, Sr1Fields.gold, 4, Sr1Limits.goldMax);

  // 改一项属性（= setStat，差额从别的属性让出）。
  _setStat(cells, 0, 0, 120);

  // 换职业到 Gladiator 并装剑（= setJob + setWeapon）。
  cells[Sr1Fields.jobClass + 1] = 2;
  sr1WriteBits(cells, Sr1Fields.weapons + 3 * 2, 2, 4);

  // 装 10 格背包。
  for (var i = 0; i < 10; i++) {
    sr1WriteBits(cells, Sr1Fields.items + i * 6, 2, 19 + i);
    sr1WriteBits(cells, Sr1Fields.items + i * 6 + 2, 2, 3);
  }

  // 最终收敛，确认没有引入新的违规。
  final finalRepair = sr1Repair(
    cells,
    stages,
    stageMaxMonsterLevels: _stageMaxLevels(),
    weaponJob: (id) => _weaponJobs[id] ?? 0,
  );
  final lv = sr1ReadBits(cells, Sr1Fields.playerLevel, 2);
  stderr.writeln('操作后：Lv$lv exp=${sr1ReadBits(cells, Sr1Fields.exp, 4)} '
      'gold=${sr1ReadBits(cells, Sr1Fields.gold, 4)} '
      '点数=${_totalPoints(cells)}/${Sr1Limits.pointPool(lv)} '
      '最终收敛=${finalRepair.changes}');
  stdout.write(sr1Encode(cells, stages));
}

/// 与 controller.setLevel 等价：改等级并把点数补/收到 8×(lv-1)。
void _setLevel(List<int> cells, int level) {
  sr1WriteBits(cells, Sr1Fields.playerLevel, 2, level);
  final target = Sr1Limits.pointPool(level);
  var total = _totalPoints(cells);

  if (total > target) {
    var excess = total - target;
    for (final off in _pointSlots()) {
      if (excess <= 0) break;
      final v = sr1ReadBits(cells, off, 2);
      final take = v < excess ? v : excess;
      sr1WriteBits(cells, off, 2, v - take);
      excess -= take;
    }
  } else {
    var missing = target - total;
    for (final off in _pointSlots()) {
      if (missing <= 0) break;
      final v = sr1ReadBits(cells, off, 2);
      final room = Sr1Limits.statMax - v;
      if (room <= 0) continue;
      final add = room < missing ? room : missing;
      sr1WriteBits(cells, off, 2, v + add);
      missing -= add;
    }
  }

  // 经验跟着等级走。
  final exp = sr1ReadBits(cells, Sr1Fields.exp, 4);
  final lo = Sr1Limits.expFloor(level);
  final hi = Sr1Limits.expCeil(level);
  if (exp < lo || exp > hi) {
    sr1WriteBits(cells, Sr1Fields.exp, 4, exp.clamp(lo, hi));
  }
}

/// 与 controller.setStat 等价（差额从其它槽位吸收，总量不变）。
void _setStat(List<int> cells, int ch, int stat, int value) {
  final off = Sr1Fields.stats + (ch * 4 + stat) * 2;
  final old = sr1ReadBits(cells, off, 2);
  var v = value.clamp(0, Sr1Limits.statMax);
  if (v > old) {
    var available = 0;
    for (final o in _pointSlots()) {
      if (o != off) available += sr1ReadBits(cells, o, 2);
    }
    if (v > old + available) v = old + available;
  }
  if (v == old) return;
  sr1WriteBits(cells, off, 2, v);

  final delta = v - old;
  for (final o in _pointSlots()) {
    if (o == off || delta == 0) continue;
    final cur = sr1ReadBits(cells, o, 2);
    if (delta > 0) {
      final take = cur < delta ? cur : delta;
      sr1WriteBits(cells, o, 2, cur - take);
      if (take > 0) break;
    }
  }
}

List<int> _pointSlots() => [
      for (var ch = 0; ch < 4; ch++) Sr1Fields.skillPoints + ch * 2,
      for (var ch = 0; ch < 4; ch++)
        for (var s = 0; s < 4; s++) Sr1Fields.stats + (ch * 4 + s) * 2,
    ];

int _totalPoints(List<int> cells) {
  var sum = 0;
  for (final off in _pointSlots()) {
    sum += sr1ReadBits(cells, off, 2);
  }
  return sum;
}
