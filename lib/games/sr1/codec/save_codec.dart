/// Stick Ranger（一代）存档编解码。
///
/// 移植自 `ranger.js` 的 `Tc()`（编码）与 `Sc()`（解码）：
/// - 自定义 64 字符字母表 `0123456789…xyz.*`
/// - 前缀混淆：`g[i] = (g[i] - e) & 63`，`e += g[i] + i + g[1]`
/// - 头部校验：`Σ g[i] * (⌊i/7⌋+1)` 存到第 1、2 位
/// - 尾部校验：`Σ g[i] * ((i&15)+1)` 取 3 个 nibble（6/6/4 位）
///
/// 与二代不同，一代没有 RLE 压缩主体，但**关卡段**是行程编码：
/// 值 <16 为字面量，≥16 表示「重复前一个值 n−16 次」。
/// 为避免「多个关卡共用一个单元格」导致改一个动一片，解码时就把关卡段
/// 拆成独立的 90 项列表，编码时再重新压缩。
library;

/// 游戏自定义字母表（ranger.js 的 `Yc`）。
const String sr1Alphabet =
    '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz.*';

final Map<String, int> _charToVal = {
  for (var i = 0; i < sr1Alphabet.length; i++) sr1Alphabet[i]: i,
};

/// 队伍人数（一代固定 4 人；存档里另有 4 个未使用槽位）。
const int sr1PartySize = 4;

/// 每角色武器槽数（主武器 + 两个副武器 / 饰品）。
const int sr1WeaponSlots = 3;

/// 背包格数（`r[16..40]`）。
const int sr1InventorySlots = 25;
const int sr1InventoryFirst = 16;
const int sr1InventoryLast = 40;

/// 关卡总数（`Zc`）。
const int sr1StageCount = 90;

/// 关卡值位含义（`Sc()` 末尾）：bit0 = 已解锁，bit1 = 已通关。
const int sr1StageUnlockedBit = 1;
const int sr1StageClearedBit = 2;

/// 解码后位域数组的常量偏移（由原版 `Sc()` 逐段实测）。
///
/// 注意：一代的「存档槽 0」没有 `Fb[1]`（第二个队伍等级）字段，
/// 那个字段只在槽 1（`a==1`）的存档里出现，所以这里不定义它。
/// `cells` 只包含关卡段之前的固定前缀，长度 267。
abstract final class Sr1Fields {
  /// 0..4 头部：版本 1、头部校验两位、两个混淆盐。
  static const userKey = 5; // 8
  static const currentStage = 13; // 2（k，当前所在关卡）
  static const playerLevel = 15; // 2
  static const skillPoints = 17; // 4 × 2
  static const exp = 25; // 4
  static const gold = 29; // 4
  static const jobClass = 33; // 4 × 1
  static const hp = 37; // 4 × 3
  static const stats = 49; // 4 × (VIT/STR/DEX/MAG) × 2
  static const weapons = 81; // 4 × 3 × 2
  static const items = 105; // 25 × 3 × 2
  static const options = 255; // 4 × 1（AutoMove）
  static const misc = 259; // rc sc tc uc vc
  static const reserved = 264; // 3 个保留 0
  static const stageRle = 267; // 关卡段起点

  /// `cells` 的固定前缀长度（不含关卡段）。
  static const prefixLength = stageRle;
}

/// 属性索引（`Sr1Fields.stats` 内每角色 4 项）。
abstract final class Sr1Stat {
  static const vit = 0;
  static const str = 1;
  static const dex = 2;
  static const mag = 3;
}

/// 6-bit 位域读写。
int sr1ReadBits(List<int> cells, int off, int units) {
  var v = 0;
  for (var k = 0; k < units; k++) {
    v = (v << 6) | (cells[off + k] & 63);
  }
  return v;
}

void sr1WriteBits(List<int> cells, int off, int units, int value) {
  for (var k = units - 1; k >= 0; k--) {
    cells[off + k] = (value >> (6 * (units - 1 - k))) & 63;
  }
}

class Sr1DecodeResult {
  Sr1DecodeResult({
    required this.cells,
    required this.stageValues,
    this.checksumWarning,
  });

  /// 解混淆后的位域数组，只含关卡段之前的固定前缀（长度 267）。
  final List<int> cells;

  /// 90 个关卡的原始值（bit0 解锁 / bit1 通关）。
  final List<int> stageValues;

  /// 尾部校验对不上时的提示；数据仍然可用，导出时会重算。
  final String? checksumWarning;
}

/// 解码存档字符串。校验失败会抛 [FormatException]。
Sr1DecodeResult sr1Decode(String saveStr) {
  final s = saveStr.trim();
  final n = s.length;
  if (n < 24) throw const FormatException('存档字符串太短，不像一代存档');

  final g = List<int>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    final v = _charToVal[s[i]];
    if (v == null) {
      throw FormatException('第 $i 位出现非法字符 "${s[i]}"');
    }
    g[i] = v;
  }

  // g[0] 是存档版本，一代固定为 1。
  if (g[0] <= 0) {
    throw const FormatException('存档版本不支持（首字符应为 1）');
  }

  // 前缀混淆还原。
  final cells = List<int>.of(g);
  var e = cells[2];
  for (var d = 3; d < n; d++) {
    cells[d] = (cells[d] - e) & 63;
    e += cells[d] + d + cells[1];
  }

  // 尾部校验：最后 3 个字符是 Σ cells[i]*((i&15)+1) 的 6/6/4 位。
  final body = n - 3;
  var sum = 0;
  for (var d = 0; d < body; d++) {
    sum += cells[d] * ((d & 15) + 1);
  }
  String? warning;
  final ok = cells[body] == ((sum >> 8) & 47) &&
      cells[body + 1] == ((sum >> 4) & 31) &&
      cells[body + 2] == (sum & 15);
  if (!ok) {
    warning = '尾部校验不匹配（存档可能被手动改过，导出时会重算）';
  }

  if (body < Sr1Fields.prefixLength) {
    throw FormatException('存档长度异常（仅 $body 位，至少需要 ${Sr1Fields.prefixLength}）');
  }

  final stages = _decodeStages(cells, Sr1Fields.stageRle, body);

  return Sr1DecodeResult(
    cells: cells.sublist(0, Sr1Fields.prefixLength),
    stageValues: stages,
    checksumWarning: warning,
  );
}

/// 关卡段行程编码解压成 90 项。
List<int> _decodeStages(List<int> cells, int start, int end) {
  final out = <int>[];
  var i = start;
  while (i < end && out.length < sr1StageCount) {
    final v = cells[i];
    if (v < 16) {
      out.add(v);
      i++;
    } else {
      final repeat = v - 16;
      final last = out.isEmpty ? 0 : out.last;
      for (var k = 0; k < repeat && out.length < sr1StageCount; k++) {
        out.add(last);
      }
      i++;
    }
  }
  while (out.length < sr1StageCount) {
    out.add(0);
  }
  return out;
}

/// 把固定前缀 + 关卡值编码回存档字符串。
String sr1Encode(List<int> cells, List<int> stageValues) {
  assert(cells.length >= Sr1Fields.prefixLength);

  final body = <int>[...cells.sublist(0, Sr1Fields.prefixLength)];

  // 头部校验：第 1、2 位清零后按 ⌊i/7⌋+1 加权。
  body[1] = 0;
  body[2] = 0;
  var headerSum = 0;
  for (var i = 0; i < body.length; i++) {
    headerSum += body[i] * ((i ~/ 7) + 1);
  }
  body[1] = (headerSum >> 6) & 63;
  body[2] = headerSum & 63;

  body.addAll(_encodeStages(stageValues));

  // 尾部校验。
  var sum = 0;
  for (var i = 0; i < body.length; i++) {
    sum += body[i] * ((i & 15) + 1);
  }
  final raw = <int>[
    ...body,
    (sum >> 8) & 47,
    (sum >> 4) & 31,
    sum & 15,
  ];

  // 混淆：写出的字符值 = (raw[i] + e) & 63。
  final buf = StringBuffer();
  buf
    ..write(sr1Alphabet[raw[0] & 63])
    ..write(sr1Alphabet[raw[1] & 63])
    ..write(sr1Alphabet[raw[2] & 63]);
  var seed = raw[2];
  for (var i = 3; i < raw.length; i++) {
    buf.write(sr1Alphabet[(raw[i] + seed) & 63]);
    seed += raw[i] + i + raw[1];
  }
  return buf.toString();
}

/// 90 项关卡值压缩成游戏的行程编码（连续相同值最多合并 31 次）。
List<int> _encodeStages(List<int> stageValues) {
  final out = <int>[];
  var idx = 0;
  while (idx < sr1StageCount) {
    final v = (idx < stageValues.length ? stageValues[idx] : 0) & 63;
    var run = 0;
    while (idx + 1 + run < sr1StageCount &&
        ((idx + 1 + run < stageValues.length
                ? stageValues[idx + 1 + run]
                : 0) &
            63) ==
            v &&
        run < 31) {
      run++;
    }
    out.add(v);
    if (run > 0) out.add(16 + run);
    idx += 1 + run;
  }
  return out;
}
