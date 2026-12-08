import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sr2editor/app/app_shell.dart';
import 'package:sr2editor/games/sr1/models/game_data.dart';
import 'package:sr2editor/games/sr1/state/editor_controller.dart';
import 'package:sr2editor/games/sr2/services/data_repository.dart';
import 'package:sr2editor/games/sr2/state/editor_controller.dart';
import 'package:sr2editor/shared/theme/app_theme.dart';

/// 支持的代际。两代的编解码、字段布局与校验规则完全不同，
/// 共用一套 Controller 只会互相拖累，所以按代拆分。
enum GameChoice {
  sr2('二代', 'STICK RANGER 2'),
  sr1('一代', 'STICK RANGER');

  const GameChoice(this.label, this.fullName);
  final String label;
  final String fullName;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final repo = DataRepository(prefs);
  final catalog = await repo.load();
  final sr1Catalog = await loadSr1CatalogFromAssets();
  final settings = SettingsController(prefs)..load();
  runApp(
    SR2EditorApp(
      controller: EditorController(catalog: catalog),
      sr1Controller: Sr1EditorController(catalog: sr1Catalog),
      settings: settings,
      repository: repo,
    ),
  );
}

/// 全局依赖容器。
///
/// 两代的 EditorController 各持一份，且各有独立的导航索引 ——
/// 这是「数据相互隔离」的落点：切到一代再切回来，二代的页面位置与
/// 已载入存档都原样保留，反之同理。
class AppDeps extends InheritedWidget {
  AppDeps({
    super.key,
    required this.controller,
    required this.sr1Controller,
    required this.settings,
    required this.repository,
    required super.child,
  })  : navIndex = ValueNotifier(0),
        sr1NavIndex = ValueNotifier(0),
        gameChoice = ValueNotifier(GameChoice.sr2);

  /// 二代编辑器状态。
  final EditorController controller;

  /// 一代编辑器状态。
  final Sr1EditorController sr1Controller;

  final SettingsController settings;
  final DataRepository repository;

  /// 二代当前导航页索引。
  final ValueNotifier<int> navIndex;

  /// 一代当前导航页索引。
  final ValueNotifier<int> sr1NavIndex;

  /// 当前选中的代际。
  final ValueNotifier<GameChoice> gameChoice;

  static AppDeps of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppDeps>()!;

  @override
  bool updateShouldNotify(AppDeps oldWidget) => false;
}

/// 订阅二代编辑器状态（InheritedNotifier）。
class EditorScope extends InheritedNotifier<EditorController> {
  const EditorScope({
    super.key,
    required EditorController controller,
    required super.child,
  }) : super(notifier: controller);

  static EditorController watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EditorScope>()!.notifier!;

  /// 只读取不订阅。
  static EditorController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<EditorScope>()!.notifier!;
}

/// 订阅一代编辑器状态。
class Sr1Scope extends InheritedNotifier<Sr1EditorController> {
  const Sr1Scope({
    super.key,
    required Sr1EditorController controller,
    required super.child,
  }) : super(notifier: controller);

  static Sr1EditorController watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Sr1Scope>()!.notifier!;

  /// 只读取不订阅。
  static Sr1EditorController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<Sr1Scope>()!.notifier!;
}

class SR2EditorApp extends StatelessWidget {
  const SR2EditorApp({
    super.key,
    required this.controller,
    required this.sr1Controller,
    required this.settings,
    required this.repository,
  });

  final EditorController controller;
  final Sr1EditorController sr1Controller;
  final SettingsController settings;
  final DataRepository repository;

  @override
  Widget build(BuildContext context) {
    return AppDeps(
      controller: controller,
      sr1Controller: sr1Controller,
      settings: settings,
      repository: repository,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          title: 'STICK RANGER 编辑器',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 140),
          home: const AppShell(),
        ),
      ),
    );
  }
}
