/// 一代游戏数据入口。
///
/// 纯数据与解析逻辑放在 [catalog_core.dart]（不依赖 Flutter），
/// 这样 `tool/` 下的命令行脚本可以直接复用它；本文件只补充
/// 依赖 `rootBundle` 的 assets 加载。
library;

import 'package:flutter/services.dart' show rootBundle;
import 'package:sr2editor/games/sr1/models/catalog_core.dart';

export 'package:sr2editor/games/sr1/models/catalog_core.dart';

/// 从内置 assets 构建；缺文件时返回空目录。
Future<Sr1Catalog> loadSr1CatalogFromAssets() async {
  final itemsJson =
      await rootBundle.loadString('assets/sr1/item_stats.json');
  final dataJson = await rootBundle.loadString('assets/sr1/game_data.json');
  return Sr1Catalog.fromJsonForTool(itemsJson, dataJson);
}
