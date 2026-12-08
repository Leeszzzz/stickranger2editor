import 'package:flutter_test/flutter_test.dart';
import 'package:sr2editor/games/sr1/codec/game_guard.dart';
import 'package:sr2editor/games/sr1/codec/game_limits.dart';
import 'package:sr2editor/games/sr1/codec/save_codec.dart';
import 'package:sr2editor/games/sr1/models/game_data.dart';
import 'package:sr2editor/games/sr1/state/editor_controller.dart';

/// 构造一份合法存档的 cells + stages。
({List<int> cells, List<int> stages}) _build({
  int level = 5,
  int exp = 12000,
  int gold = 3000,
  int job = 1,
  int weapon = 3,
  int unlockedThrough = 5,
}) {
  final cells = List<int>.filled(Sr1Fields.prefixLength, 0);
  cells[0] = 1;
  sr1WriteBits(cells, Sr1Fields.playerLevel, 2, level);
  sr1WriteBits(cells, Sr1Fields.exp, 4, exp);
  sr1WriteBits(cells, Sr1Fields.gold, 4, gold);
  cells[Sr1Fields.jobClass] = job;
  sr1WriteBits(cells, Sr1Fields.weapons, 2, weapon);
  sr1WriteBits(cells, Sr1Fields.hp, 3, 300);

  // 点数铺满到 8×(level-1)。
  var points = Sr1Limits.pointPool(level);
  for (var ch = 0; ch < 4 && points > 0; ch++) {
    for (var s = 0; s < 4 && points > 0; s++) {
      final off = Sr1Fields.stats + (ch * 4 + s) * 2;
      final add = points < Sr1Limits.statMax ? points : Sr1Limits.statMax;
      sr1WriteBits(cells, off, 2, add);
      points -= add;
    }
  }

  final stages = List<int>.filled(sr1StageCount, 0);
  for (var i = 0; i <= unlockedThrough; i++) {
    stages[i] = sr1StageUnlockedBit | sr1StageClearedBit;
  }
  return (cells: cells, stages: stages);
}

int _points(List<int> cells) {
  var sum = 0;
  for (var ch = 0; ch < 4; ch++) {
    sum += sr1ReadBits(cells, Sr1Fields.skillPoints + ch * 2, 2);
    for (var s = 0; s < 4; s++) {
      sum += sr1ReadBits(cells, Sr1Fields.stats + (ch * 4 + s) * 2, 2);
    }
  }
  return sum;
}

int _weaponJob(int id) => switch (id) {
      3 => 1, // glove
      4 => 2, // sword
      5 => 3, // bow
      58 => 5, // staff
      _ => 0,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// 用真实 assets 数据构造 catalog：武器的 job 与关卡等级都来自游戏本身，
  /// 用空 catalog 会让「职业校验」「等级闸门」这类断言失去意义。
  late Sr1Catalog catalog;
  setUpAll(() async {
    catalog = await loadSr1CatalogFromAssets();
    expect(catalog.items, isNotEmpty, reason: 'assets/sr1 数据未打包进 test');
    expect(catalog.stages, isNotEmpty);
  });

  group('存档编解码', () {
    test('编码再解码，字段完全一致', () {
      final src = _build();
      final save = sr1Encode(src.cells, src.stages);
      expect(save.length, greaterThan(100));
      expect(save[0], '1');

      final back = sr1Decode(save);
      expect(back.checksumWarning, isNull, reason: '自己编的存档校验必须自洽');
      expect(sr1ReadBits(back.cells, Sr1Fields.playerLevel, 2), 5);
      expect(sr1ReadBits(back.cells, Sr1Fields.exp, 4), 12000);
      expect(sr1ReadBits(back.cells, Sr1Fields.gold, 4), 3000);
      expect(back.cells[Sr1Fields.jobClass], 1);
      // 关卡段往返一致。
      expect(back.stageValues, src.stages);
    });

    test('两个校验和都会随内容变化', () {
      final a = _build(gold: 3000);
      final b = _build(gold: 3001);
      final saveA = sr1Encode(a.cells, a.stages);
      final saveB = sr1Encode(b.cells, b.stages);
      expect(saveA, isNot(saveB));
      // 尾部三位（数据校验）必须不同。
      expect(
        saveA.substring(saveA.length - 3),
        isNot(saveB.substring(saveB.length - 3)),
      );
    });

    test('篡改字符会被尾部校验发现', () {
      final src = _build();
      final save = sr1Encode(src.cells, src.stages);
      final mid = save.length ~/ 2;
      final ch = save[mid] == 'A' ? 'B' : 'A';
      final bad = save.replaceRange(mid, mid + 1, ch);
      final r = sr1Decode(bad);
      expect(r.checksumWarning, isNotNull);
    });

    test('非法字符与错版本被拒绝', () {
      expect(() => sr1Decode(''), throwsFormatException);
      expect(() => sr1Decode('@@@'), throwsFormatException);
      // 首字符非 1 表示版本不支持。
      final src = _build();
      final save = sr1Encode(src.cells, src.stages);
      final wrongVersion = '0${save.substring(1)}';
      expect(() => sr1Decode(wrongVersion), throwsFormatException);
    });

    test('长串连续关卡被 RLE 压缩且能还原', () {
      final src = _build(unlockedThrough: sr1StageCount - 1);
      final save = sr1Encode(src.cells, src.stages);
      // 90 关全部相同，压缩后应该显著短于逐关存一份。
      expect(save.length, lessThan(300));
      final back = sr1Decode(save);
      expect(back.stageValues.every((v) => v == 3), isTrue);
    });
  });

  group('游戏上限', () {
    test('经验区间按等级递推', () {
      expect(Sr1Limits.expFloor(1), 0);
      expect(Sr1Limits.expFloor(2), 1000);
      expect(Sr1Limits.expFloor(7), 21000);
      expect(Sr1Limits.expCeil(7), 28000);
      // 97→98 之后收敛到固定下限，上界放开。
      expect(Sr1Limits.expFloor(98), 4753000);
      expect(Sr1Limits.expCeil(98), Sr1Limits.expMax);
      expect(Sr1Limits.expCeil(99), Sr1Limits.expMax);
    });

    test('点数池 = 8 × (等级−1)', () {
      expect(Sr1Limits.pointPool(1), 0);
      expect(Sr1Limits.pointPool(2), 8);
      expect(Sr1Limits.pointPool(99), 784);
    });

    test('单项上限 196，4 项合计 784 正好放满 99 级', () {
      expect(Sr1Limits.statMax * 4, 784);
      expect(Sr1Limits.singleCharacterPointMax, 784);
    });
  });

  group('收敛器 guard', () {
    test('点数不守恒会被补齐', () {
      final src = _build(level: 10);
      // 人为清掉一半加点。
      sr1WriteBits(src.cells, Sr1Fields.stats, 2, 0);
      expect(_points(src.cells), isNot(Sr1Limits.pointPool(10)));

      final r = sr1Repair(
        src.cells,
        src.stages,
        stageMaxMonsterLevels: List<int>.filled(sr1StageCount, 99),
        weaponJob: _weaponJob,
      );
      expect(r.changes, isNotEmpty);
      expect(_points(src.cells), Sr1Limits.pointPool(10));
    });

    test('等级超过闸门会被压回', () {
      final src = _build(level: 60);
      // 只解锁前两关（最高怪 Lv5）→ 上限 17。
      final stages = List<int>.filled(sr1StageCount, 0);
      stages[0] = 3;
      stages[1] = 3;

      final r = sr1Repair(
        src.cells,
        stages,
        stageMaxMonsterLevels: [
          for (var i = 0; i < sr1StageCount; i++) (i <= 1 ? 5 : 0),
        ],
        weaponJob: _weaponJob,
      );
      final lv = sr1ReadBits(src.cells, Sr1Fields.playerLevel, 2);
      expect(lv, 5 + Sr1Limits.levelGateBonus);
      expect(r.changes.any((c) => c.contains('等级')), isTrue);
      // 降级后点数必须跟着收敛到新等级的池子。
      expect(_points(src.cells), Sr1Limits.pointPool(lv));
    });

    test('经验越界会被钳到等级对应区间', () {
      final src = _build(level: 7, exp: 9999999);
      sr1Repair(
        src.cells,
        src.stages,
        stageMaxMonsterLevels: List<int>.filled(sr1StageCount, 99),
        weaponJob: _weaponJob,
      );
      final exp = sr1ReadBits(src.cells, Sr1Fields.exp, 4);
      expect(exp, Sr1Limits.expCeil(7));
    });

    test('职业不匹配的武器会被清空', () {
      final src = _build(job: 1, weapon: 4); // 战士剑给拳击手
      final r = sr1Repair(
        src.cells,
        src.stages,
        stageMaxMonsterLevels: List<int>.filled(sr1StageCount, 99),
        weaponJob: _weaponJob,
      );
      expect(sr1ReadBits(src.cells, Sr1Fields.weapons, 2), 0);
      expect(r.changes.any((c) => c.contains('不符')), isTrue);
    });

    test('合法存档不产生任何修改', () {
      final src = _build(level: 5, exp: 12000, job: 1, weapon: 3);
      final r = sr1Repair(
        src.cells,
        src.stages,
        stageMaxMonsterLevels: List<int>.filled(sr1StageCount, 99),
        weaponJob: _weaponJob,
      );
      expect(r.changes, isEmpty);
    });
  });

  group('EditorController 不破坏守恒', () {
    Sr1EditorController make() {
      final c = Sr1EditorController(catalog: catalog);
      final src = _build(level: 5, exp: 12000, gold: 3000);
      final err = c.loadFromString(sr1Encode(src.cells, src.stages));
      expect(err, isNull);
      return c;
    }

    test('改等级会自动补齐加点', () {
      final c = make();
      expect(c.actualPoints, Sr1Limits.pointPool(5));
      c.setLevel(20);
      expect(c.level, 20);
      expect(c.actualPoints, Sr1Limits.pointPool(20));
      expect(c.pointsBalanced, isTrue);
    });

    test('降等级会自动回收加点', () {
      final c = make();
      c.unlockAllStages();
      c.setLevel(99);
      expect(c.actualPoints, Sr1Limits.pointPool(99));
      c.setLevel(10);
      expect(c.actualPoints, Sr1Limits.pointPool(10));
      expect(c.pointsBalanced, isTrue);
    });

    test('改单属性会从别的属性里借/还', () {
      final c = make();
      final before = c.actualPoints;
      // 等级 5 总共只有 32 点，先验证请求被「可让出总量」限制住。
      c.setStat(0, 0, 100);
      expect(c.actualPoints, before, reason: '改单项不能改变总和');
      // 全部 32 点都能集中到 VIT 上（其它项清零）。
      expect(c.character(0).vit, before);

      // 再把一个点让回给 STR，总和仍不变。
      c.setStat(0, 1, 5);
      expect(c.actualPoints, before);
      expect(c.character(0).str, 5);
      expect(c.character(0).vit, before - 5);
    });

    test('单项加点不会超过可让出的总量', () {
      final c = make();
      expect(c.actualPoints, 32); // 等级 5
      c.setStat(0, 0, 196); // 请求 196，但只能拿到全部 32
      expect(c.character(0).vit, 32);
      expect(c.actualPoints, 32);
      // 把 1 点让给 STR 后再请求 VIT 拉满：VIT 会把那 1 点借回来（总量 32）。
      c.setStat(0, 1, 1);
      expect(c.character(0).str, 1);
      expect(c.character(0).vit, 31);
      c.setStat(0, 0, 196);
      expect(c.character(0).vit, 32);
      expect(c.character(0).str, 0);
      expect(c.actualPoints, 32);
    });

    test('技能点也计入守恒账本', () {
      final c = make();
      final before = c.actualPoints;
      c.setSkillPoint(0, 20);
      expect(c.actualPoints, before);
      expect(c.character(0).skillPoints, 20);
      // 技能点同样不能凭空超出总池。
      c.setSkillPoint(0, 196);
      expect(c.actualPoints, before);
      expect(c.character(0).skillPoints, before);
    });

    test('改经验被钳在等级区间内', () {
      final c = make();
      c.setExp(99999999);
      expect(c.exp, Sr1Limits.expCeil(c.level));
      c.setExp(-5);
      expect(c.exp, Sr1Limits.expFloor(c.level));
    });

    test('改金币被钳在上限内', () {
      final c = make();
      c.setGold(99999999);
      expect(c.gold, Sr1Limits.goldMax);
      c.setGold(-1);
      expect(c.gold, 0);
    });

    test('职业不符的武器写入被拒绝', () {
      final c = make();
      // 载入时武器是 glove（job1），角色职业是 1。
      c.setWeapon(0, 0, 4); // sword(job2) 应被拒
      expect(c.character(0).weaponAt(0), 0);
      c.setWeapon(0, 0, 3); // glove 允许
      expect(c.character(0).weaponAt(0), 3);
    });

    test('换职业会清掉不匹配的武器', () {
      final c = make();
      // 载入时是 glove（job 1）。
      expect(c.character(0).weaponAt(0), 3);
      c.setJob(0, 2); // 换成 Gladiator
      expect(c.character(0).job, 2);
      expect(c.character(0).weaponAt(0), 0, reason: 'glove 对 Gladiator 非法');
    });

    test('解锁全关卡后可以升到 99 级', () {
      final c = make();
      expect(c.levelCap, lessThan(Sr1Limits.levelMax),
          reason: '初始只开前几关时应有闸门');
      c.unlockAllStages();
      expect(c.clearedStageCount, sr1StageCount);
      expect(c.levelCap, Sr1Limits.levelMax);
      c.setLevel(99);
      expect(c.level, 99);
      expect(c.pointsBalanced, isTrue);
    });

    test('导出再导入后仍然守恒', () {
      final c = make();
      c.unlockAllStages(); // 42 级需要足够进度才不会被闸门压回
      c.setLevel(42);
      c.setGold(123456);
      final save = c.encode()!;

      final c2 = Sr1EditorController(catalog: Sr1Catalog.empty());
      expect(c2.loadFromString(save), isNull);
      expect(c2.level, 42);
      expect(c2.gold, 123456);
      expect(c2.pointsBalanced, isTrue);
      expect(c2.repairLog, isEmpty);
    });

    test('pointsDelta 能反映失衡', () {
      final c = make();
      expect(c.pointsDelta, 0);
      // 直接用底层写入制造失衡，验证审计能发现。
      final raw = c.rawCellsForTest;
      sr1WriteBits(raw, Sr1Fields.stats, 2, 0);
      expect(c.actualPoints, lessThan(c.expectedPoints));
      expect(c.pointsDelta, lessThan(0));
    });

    test('卸载后状态清空', () {
      final c = make();
      expect(c.hasSave, isTrue);
      c.unload();
      expect(c.hasSave, isFalse);
      expect(c.repairLog, isEmpty);
    });
  });
}
