/// 一代游戏数据的纯 Dart 核心（不依赖 Flutter，可供命令行工具复用）。
///
/// 数据来自 `ranger.js` 的 `t[]`（物品表）、`ne[]`/`Ie[]`/`D[]`（关卡与怪物），
/// 以及 `Bc[]`（职业名）、`Cc[]`（等级 S 段位）。
/// 一代已停更，所以**没有联网更新**，只在 assets 里内置一份。
library;

import 'dart:convert';


/// 物品属性（`t[id]` 的常用字段）。
class Sr1ItemStats {
  const Sr1ItemStats({
    required this.id,
    this.name = '',
    this.grade = 0,
    this.price = 0,
    this.icon = 0,
    this.kind = 0,
    this.job = 0,
    this.type = 0,
    this.color = 0,
    this.atMin = 0,
    this.atMax = 0,
    this.agiMin = 0,
    this.agiMax = 0,
    this.range = 0,
    this.dmgType = 0,
    this.mp = 0,
    this.skillAtMin = 0,
    this.skillAtMax = 0,
    this.fxText1 = '',
    this.fxText2 = '',
  });

  factory Sr1ItemStats.fromJson(int id, Map<String, dynamic> j) => Sr1ItemStats(
        id: id,
        name: (j['name'] ?? '').toString(),
        grade: _i(j['grade']),
        price: _i(j['price']),
        icon: _i(j['icon']),
        kind: _i(j['kind']),
        job: _i(j['job']),
        type: _i(j['type']),
        color: _i(j['color']),
        atMin: _i(j['at_min']),
        atMax: _i(j['at_max']),
        agiMin: _i(j['agi_min']),
        agiMax: _i(j['agi_max']),
        range: _i(j['range']),
        dmgType: _i(j['dmg_type']),
        mp: _i(j['mp']),
        skillAtMin: _i(j['skill_at_min']),
        skillAtMax: _i(j['skill_at_max']),
        fxText1: (j['fx_text1'] ?? '').toString(),
        fxText2: (j['fx_text2'] ?? '').toString(),
      );

  final int id;
  final String name;
  final int grade;
  final int price;
  final int icon;
  final int kind;
  final int job;
  final int type;
  final int color;
  final int atMin;
  final int atMax;
  final int agiMin;
  final int agiMax;
  final int range;
  final int dmgType;
  final int mp;
  final int skillAtMin;
  final int skillAtMax;

  /// 效果描述（石头 / 水晶 / 宝石 / 卡片等）。游戏把它存在 `t[i][10..11]`，
  /// 是这些道具唯一的属性说明来源。
  final String fxText1;
  final String fxText2;

  /// 效果说明单行文本；没有则为空。
  String get effectLabel {
    final a = fxText1.trim();
    final b = fxText2.trim();
    if (a.isEmpty && b.isEmpty) return '';
    if (b.isEmpty) return a;
    if (a.isEmpty) return b;
    return '$a $b';
  }

  static int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
}

/// 关卡（`ne[i]` + `Ie[i]` + 该关怪物最高等级）。
class Sr1StageDef {
  const Sr1StageDef({
    required this.id,
    required this.name,
    required this.area,
    required this.maxMonsterLevel,
  });

  final int id;
  final String name;
  final int area;

  /// 该关出现的最高怪物等级，用于推算可允许的角色等级上限。
  final int maxMonsterLevel;
}

/// 职业（`Bc[]`）。
class Sr1JobDef {
  const Sr1JobDef(this.id, this.name);
  final int id;
  final String name;
}

/// 伤害类型（`md()` / UI 里 `physical fire ice thunder poison freeze`）。
const List<String> sr1DamageTypes = [
  'physical',
  'fire',
  'ice',
  'thunder',
  'poison',
  'freeze',
];

const List<String> sr1DamageTypeLabels = [
  '物理',
  '火',
  '冰',
  '雷',
  '毒',
  '冰结',
];

class Sr1Catalog {
  Sr1Catalog({
    required Map<int, Sr1ItemStats> items,
    required List<Sr1StageDef> stages,
    required List<Sr1JobDef> jobs,
    required List<String> rankNames,
  })  : _items = items,
        _stages = stages,
        _jobs = jobs,
        _rankNames = rankNames;

  final Map<int, Sr1ItemStats> _items;
  final List<Sr1StageDef> _stages;
  final List<Sr1JobDef> _jobs;
  final List<String> _rankNames;

  Map<int, Sr1ItemStats> get items => _items;
  List<Sr1StageDef> get stages => _stages;
  List<Sr1JobDef> get jobs => _jobs;
  List<String> get rankNames => _rankNames;

  int get itemCount => _items.length;
  int get stageCount => _stages.length;

  Sr1ItemStats? item(int id) => _items[id];

  String itemName(int id) {
    if (id == 0) return 'NONE';
    final s = _items[id];
    if (s != null && s.name.isNotEmpty) return s.name;
    return 'ID$id';
  }

  Sr1StageDef? stage(int id) =>
      id >= 0 && id < _stages.length ? _stages[id] : null;

  String stageName(int id) => stage(id)?.name ?? 'Stage $id';

  /// 该关最高怪物等级（用于等级闸门）。
  int stageMaxMonsterLevel(int id) => stage(id)?.maxMonsterLevel ?? 0;

  String jobName(int id) =>
      id >= 0 && id < _jobs.length ? _jobs[id].name : 'Job $id';

  String rankName(int id) =>
      id >= 0 && id < _rankNames.length ? _rankNames[id] : '$id';

  /// 物品是否可作为可持有道具（能写进背包 / 装备槽）。
  ///
  /// 游戏 `t[]` 里混有一批**特效定义**：`kind=0`、`job=0`、`price=0`，
  /// 名字与某个魂/皇冠相同（如 id 278 是 Fire Spirit 的火云伤害参数）。
  /// 它们不是道具，不应出现在选择器里。
  bool isPickable(int id) {
    final s = _items[id];
    if (s == null || id == 0) return false;
    if (s.kind == 0 && s.job == 0 && s.price == 0) return false;
    return true;
  }

  /// 物品是否为可用武器：`job` 在 1..8 之间。
  bool isWeapon(int id) {
    final s = _items[id];
    return s != null && s.job >= 1 && s.job <= 8;
  }

  /// 武器所属职业 id；非武器返回 0。
  int weaponJob(int id) {
    final s = _items[id];
    if (s == null || s.job < 1 || s.job > 8) return 0;
    return s.job;
  }

  /// 物品大类。按游戏 `t[i][4]`（kind）区段划分，与官方道具分类一致：
  /// 石头 / 水晶 / 宝石 / 卡片 / 牌子 / 符文 / 魂 / 皇冠，其余为武器与消耗品。
  String categoryLabel(int id) {
    if (id == 0) return '空';
    final s = _items[id];
    if (s == null) return '未知';
    return _category(s);
  }

  /// 可筛选的大类（按展示顺序）。
  static const List<String> categories = _categoryOrder;

  /// 该类别下的全部物品 id。
  List<int> itemsInCategory(String category) => [
        for (final e in _items.values)
          if (isPickable(e.id) && _category(e) == category) e.id,
      ]..sort();

  /// 武器子类型（按职业）：拳套 / 剑 / 弓 / 法术 / 法杖 / 枪 / 鞭 / 环。
  /// 非武器返回空串。
  String weaponSubtype(int id) {
    final s = _items[id];
    if (s == null || s.job < 1 || s.job > 8) return '';
    return _weaponSubtypes[s.job - 1];
  }

  /// 职业 id(1..8) → 武器形态名。
  String weaponSubtypeOfJob(int jobId) =>
      jobId >= 1 && jobId <= 8 ? _weaponSubtypes[jobId - 1] : '';

  static const List<String> _weaponSubtypes = [
    '拳套',
    '剑',
    '弓',
    '法术',
    '法杖',
    '枪械',
    '鞭',
    '环',
  ];

  /// 武器伤害属性 id（`t[i][34]`）；非武器返回 -1。
  int damageTypeOf(int id) {
    final s = _items[id];
    if (s == null || !isWeapon(id)) return -1;
    return s.dmgType >= 0 && s.dmgType < sr1DamageTypes.length
        ? s.dmgType
        : 0;
  }

  /// 武器伤害属性中文名；非武器返回空串。
  String damageTypeLabel(int id) {
    final t = damageTypeOf(id);
    return t < 0 ? '' : sr1DamageTypeLabels[t];
  }

  /// 物品效果说明（石头 / 水晶 / 宝石 / 卡片等）。
  String effectLabel(int id) => _items[id]?.effectLabel ?? '';

  /// 该职业可装备的武器 id 列表。
  List<int> weaponsForJob(int jobId) => [
        for (final e in _items.values)
          if (e.job == jobId) e.id,
      ]..sort();

  /// 综合筛选：类别 + 职业 + 伤害属性 + 关键字。
  ///
  /// [job] 为 0 表示不限职业；[damageType] 为 -1 表示不限属性。
  List<int> searchItems({
    String? category,
    int job = 0,
    int damageType = -1,
    String keyword = '',
  }) {
    final kw = keyword.trim().toLowerCase();
    final out = <int>[];
    for (final e in _items.values) {
      if (!isPickable(e.id)) continue;
      if (category != null &&
          category.isNotEmpty &&
          _category(e) != category) {
        continue;
      }
      if (job != 0 && e.job != job) continue;
      if (damageType >= 0 && damageTypeOf(e.id) != damageType) continue;
      if (kw.isNotEmpty && !e.name.toLowerCase().contains(kw)) continue;
      out.add(e.id);
    }
    out.sort();
    return out;
  }

  /// `kind` → 大类的映射（依据 ranger.js 的 `t[i][4]` 与官方道具分类）。
  static String _category(Sr1ItemStats s) {
    final k = s.kind;
    if (k == 6) return '石头';
    if (k == 7) return '水晶';
    if (k == 8) return '宝石';
    if (k == 10) return '牌子';
    if (k == 39) return '符文';
    if (k == 40) return '魂';
    if (k == 63) return '皇冠';
    // 卡片：自身卡片（9）与各类效果卡（46..59、62）
    if (k == 9 || (k >= 46 && k <= 59) || k == 62) return '卡片';
    if (s.job >= 1 && s.job <= 8) return '武器';
    if (k == 0 || k == 12) return '消耗品';
    return '其他';
  }

  static const List<String> _categoryOrder = [
    '武器',
    '石头',
    '水晶',
    '宝石',
    '卡片',
    '牌子',
    '符文',
    '魂',
    '皇冠',
    '消耗品',
    '其他',
  ];

  static Sr1Catalog empty() => Sr1Catalog(
        items: const {},
        stages: const [],
        jobs: const [],
        rankNames: const [],
      );

  /// 供命令行工具使用：直接从 JSON 字符串构建，不经过 rootBundle。
  static Sr1Catalog fromJsonForTool(String itemsJson, String dataJson) =>
      _build(
        jsonDecode(itemsJson) as Map<String, dynamic>,
        jsonDecode(dataJson) as Map<String, dynamic>,
      );

  static Sr1Catalog _build(
    Map<String, dynamic> itemsRaw,
    Map<String, dynamic> dataRaw,
  ) {
    final items = <int, Sr1ItemStats>{
      for (final e in itemsRaw.entries)
        if (int.tryParse(e.key) case final id?)
          if (e.value is Map<String, dynamic>)
            id: Sr1ItemStats.fromJson(id, e.value as Map<String, dynamic>),
    };

    final stages = <Sr1StageDef>[
      for (final s in (dataRaw['stages'] as List<dynamic>? ?? []))
        if (s is Map)
          Sr1StageDef(
            id: (s['id'] as num?)?.toInt() ?? 0,
            name: (s['name'] ?? '').toString(),
            area: (s['area'] as num?)?.toInt() ?? 0,
            maxMonsterLevel: (s['max_monster_level'] as num?)?.toInt() ?? 0,
          ),
    ];

    final jobs = <Sr1JobDef>[
      for (final j in (dataRaw['jobs'] as List<dynamic>? ?? []))
        if (j is Map)
          Sr1JobDef(
            (j['id'] as num?)?.toInt() ?? 0,
            (j['name'] ?? '').toString(),
          ),
    ];

    final ranks = [
      for (final r in (dataRaw['rank_names'] as List<dynamic>? ?? []))
        r.toString(),
    ];

    return Sr1Catalog(
      items: items,
      stages: stages,
      jobs: jobs,
      rankNames: ranks,
    );
  }
}
