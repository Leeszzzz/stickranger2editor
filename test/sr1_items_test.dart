import 'package:flutter_test/flutter_test.dart';
import 'package:sr2editor/games/sr1/models/game_data.dart';
import 'package:sr2editor/games/sr1/ui/widgets/item_icon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Sr1Catalog catalog;
  setUpAll(() async {
    catalog = await loadSr1CatalogFromAssets();
  });

  group('物品分类', () {
    test('武器按 job 归类，且 job 与职业一致', () {
      // glove(job1) / sword(job2) / bow(job3) / magic(job4) / staff(job5)
      for (final (id, job) in [(3, 1), (4, 2), (5, 3), (6, 4), (58, 5)]) {
        expect(catalog.isWeapon(id), isTrue, reason: '物品 $id 应为武器');
        expect(catalog.weaponJob(id), job);
        expect(catalog.categoryLabel(id), '武器');
      }
    });

    test('道具按 kind 落到官方八类', () {
      // kind 6/7/8 = 石头 / 水晶 / 宝石
      expect(catalog.categoryLabel(19), '石头');   // White Stone
      expect(catalog.categoryLabel(24), '水晶');   // Red Crystal
      expect(catalog.categoryLabel(31), '宝石');   // Ruby
      // kind 9 / 46.. = 卡片，10 = 牌子
      expect(catalog.categoryLabel(29), '卡片');   // Vampire's Card
      expect(catalog.categoryLabel(49), '牌子');   // Iron Medal
      // kind 39 = 符文，40 = 魂，63 = 皇冠
      expect(catalog.categoryLabel(243), '符文');  // Ice Charm
      expect(catalog.categoryLabel(279), '魂');    // Fire Spirit (grade 2)
      expect(catalog.categoryLabel(557), '皇冠');  // Imperial Crown
    });

    test('武器按职业细分子类型', () {
      expect(catalog.weaponSubtype(3), '拳套');  // glove
      expect(catalog.weaponSubtype(4), '剑');    // sword
      expect(catalog.weaponSubtype(5), '弓');    // bow
      expect(catalog.weaponSubtype(6), '法术');  // magic
      expect(catalog.weaponSubtype(58), '法杖'); // staff
      expect(catalog.weaponSubtype(76), '枪械'); // gun
      expect(catalog.weaponSubtype(188), '鞭');  // whip
      expect(catalog.weaponSubtype(289), '环');  // ring
      // 非武器没有子类型
      expect(catalog.weaponSubtype(19), '');
    });

    test('类别覆盖全部物品且八大类都有内容', () {
      var total = 0;
      for (final cat in Sr1Catalog.categories) {
        total += catalog.itemsInCategory(cat).length;
      }
      // 每个可持有物品都应落进某个类别（特效定义除外）。
      final pickable = catalog.items.values.where((e) => catalog.isPickable(e.id)).length;
      expect(total, pickable);

      // 官方八类必须都非空。
      for (final cat in ['武器', '石头', '水晶', '宝石', '卡片', '牌子', '符文', '魂', '皇冠']) {
        expect(
          catalog.itemsInCategory(cat),
          isNotEmpty,
          reason: '类别「$cat」不应为空',
        );
      }
      // 「其他」应为空 —— 说明 kind 全被八大类覆盖。
      expect(catalog.itemsInCategory('其他'), isEmpty);
    });

    test('武器五大伤害属性都能筛到', () {
      for (var t = 0; t < sr1DamageTypeLabels.length; t++) {
        final ids = catalog.searchItems(category: '武器', damageType: t);
        expect(ids, isNotEmpty, reason: '属性 ${sr1DamageTypeLabels[t]} 应有武器');
        for (final id in ids) {
          expect(catalog.damageTypeOf(id), t);
        }
      }
    });

    test('按职业筛选只返回该职业武器', () {
      for (var job = 1; job <= 8; job++) {
        final ids = catalog.searchItems(job: job);
        expect(ids, isNotEmpty, reason: '职业 $job 应有武器');
        for (final id in ids) {
          expect(catalog.weaponJob(id), job);
        }
      }
    });

    test('关键字搜索大小写不敏感', () {
      final lower = catalog.searchItems(keyword: 'glove');
      final upper = catalog.searchItems(keyword: 'GLOVE');
      expect(lower, isNotEmpty);
      expect(upper, lower);
    });

    test('组合筛选（类别 + 职业 + 属性）结果自洽', () {
      final ids = catalog.searchItems(
        category: '武器',
        job: 1,
        damageType: 1, // fire
      );
      expect(ids, isNotEmpty);
      for (final id in ids) {
        expect(catalog.categoryLabel(id), '武器');
        expect(catalog.weaponJob(id), 1);
        expect(catalog.damageTypeOf(id), 1);
      }
      // 拳击手的火系武器应包含 fire glove。
      expect(ids.contains(15), isTrue);
    });

    test('特效定义不算道具', () {
      // id 278 是 Fire Spirit 的火云特效参数（kind/job/price 全 0）。
      expect(catalog.isPickable(278), isFalse);
      expect(catalog.isPickable(562), isFalse); // Anger Crown 特效
      expect(catalog.isPickable(277), isTrue);  // 真正的 Fire Spirit Lv1
      // 选择器里不应出现重复名字的特效条目。
      final ids = catalog.searchItems();
      expect(ids.contains(278), isFalse);
      expect(ids.contains(277), isTrue);
    });

    test('非武器没有伤害属性', () {
      expect(catalog.damageTypeOf(19), -1); // White Stone
      expect(catalog.damageTypeLabel(19), '');
    });
  });

  group('物品图标', () {
    test('图块索引（kind）都在精灵图范围内', () {
      // 游戏用 t[i][4]（kind）作为图块索引，不是 t[i][3]（icon）。
      for (final item in catalog.items.values) {
        expect(
          sr1HasIcon(item.kind),
          isTrue,
          reason: '${item.name} 的 kind=${item.kind} 越界',
        );
      }
      // kind 覆盖到 63，正好是这张 64 格精灵图的最后一格。
      expect(catalog.items.values.map((e) => e.kind).reduce((a, b) => a > b ? a : b), 63);
    });

    test('资产路径按三位补零', () {
      expect(sr1IconAssetPath(3), 'assets/sr1/icons/icon_003.png');
      expect(sr1IconAssetPath(19), 'assets/sr1/icons/icon_019.png');
      // 越界索引被钳到合法范围，不会拼出不存在的路径。
      expect(sr1IconAssetPath(999), 'assets/sr1/icons/icon_063.png');
      expect(sr1IconAssetPath(-5), 'assets/sr1/icons/icon_000.png');
    });

    test('精灵图覆盖全部 kind', () {
      final used = catalog.items.values.map((e) => e.kind).toSet();
      expect(used.every(sr1HasIcon), isTrue);
      expect(used.length, greaterThan(30));
    });
  });
}
