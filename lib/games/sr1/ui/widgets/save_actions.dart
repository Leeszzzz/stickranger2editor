/// 一代的全局导入 / 导出快捷操作。
///
/// 与二代保持一致的交互：页眉右侧「导入存档」+「导出存档」，
/// 导出成功后弹出可复制的字符串与关键字段摘要。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/common.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';

/// 弹出粘贴框导入一代存档；成功返回 true。
Future<bool> sr1ImportWithDialog(BuildContext context) async {
  final controller = Sr1Scope.read(context);
  final textCtrl = TextEditingController();

  final ok = await showPixelDialog<bool>(
    context: context,
    title: '导入一代存档',
    icon: PixelIcons.download,
    maxWidth: 620,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        PixelTextField(
          controller: textCtrl,
          hint: '粘贴 Stick Ranger 存档字符串…',
          maxLines: 6,
          mono: true,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PixelButton(
              label: '粘贴剪贴板',
              icon: PixelIcons.copy,
              size: PixelButtonSize.small,
              onPressed: () async {
                final data = await Clipboard.getData('text/plain');
                final t = data?.text?.trim();
                if (t != null && t.isNotEmpty) textCtrl.text = t;
              },
            ),
          ],
        ),
      ],
    ),
    actions: [
      PixelButton(
        label: '取消',
        tone: PixelButtonTone.ghost,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      PixelButton(
        label: '解析存档',
        icon: PixelIcons.check,
        tone: PixelButtonTone.primary,
        onPressed: () {
          final err = controller.loadFromString(textCtrl.text);
          if (err != null) {
            if (context.mounted) showAppSnackBar(context, err, error: true);
            return;
          }
          if (context.mounted) Navigator.of(context).pop(true);
        },
      ),
    ],
  );

  textCtrl.dispose();
  if (ok == true && context.mounted) {
    final n = controller.repairLog.length;
    showAppSnackBar(
      context,
      n == 0 ? '解析成功，可以开始编辑了' : '解析成功，已自动收敛 $n 处越界字段',
    );
    return true;
  }
  return false;
}

/// 生成存档并弹出结果对话框。未载入时返回 null。
Future<String?> sr1ExportWithDialog(BuildContext context) async {
  final controller = Sr1Scope.read(context);
  final save = controller.encode();
  if (save == null) {
    showAppSnackBar(context, '尚未导入存档', error: true);
    return null;
  }
  if (!context.mounted) return save;

  final p = PixelPalette.of(context);
  await showPixelDialog<void>(
    context: context,
    title: '导出成功',
    icon: PixelIcons.upload,
    maxWidth: 680,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        PixelInfoTable(
          rows: [
            PixelInfoRow('密文长度', '${save.length}', mono: true),
            PixelInfoRow('等级', '${controller.level}', mono: true),
            PixelInfoRow('经验', formatInt(controller.exp), mono: true),
            PixelInfoRow('金币', formatInt(controller.gold), mono: true),
            PixelInfoRow('已通关', '${controller.clearedStageCount} 关', mono: true),
            PixelInfoRow(
              '点数',
              '${controller.actualPoints} / ${controller.expectedPoints}',
              mono: true,
              valueColor: controller.pointsBalanced ? p.success : p.danger,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 120,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: p.paperAlt,
            border: Border.all(color: p.border, width: PixelSize.border),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              save,
              style: const TextStyle(
                fontFamily: PixelFont.mono,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ),
        ),
      ],
    ),
    actions: [
      PixelButton(
        label: '复制到剪贴板',
        icon: PixelIcons.copy,
        tone: PixelButtonTone.primary,
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: save));
          if (context.mounted) {
            Navigator.of(context).pop();
            showAppSnackBar(context, '已复制，回到游戏点击 IMPORT 粘贴');
          }
        },
      ),
    ],
  );
  return save;
}

/// 页眉右侧的快捷按钮组。
class Sr1SaveQuickActions extends StatelessWidget {
  const Sr1SaveQuickActions({super.key, this.showExport = true});

  final bool showExport;

  @override
  Widget build(BuildContext context) {
    final controller = Sr1Scope.watch(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        PixelButton(
          label: '导入存档',
          icon: PixelIcons.download,
          size: PixelButtonSize.small,
          onPressed: () => sr1ImportWithDialog(context),
        ),
        if (showExport)
          PixelButton(
            label: '导出存档',
            icon: PixelIcons.upload,
            size: PixelButtonSize.small,
            tone: PixelButtonTone.accent,
            onPressed: controller.hasSave
                ? () => sr1ExportWithDialog(context)
                : null,
          ),
      ],
    );
  }
}
