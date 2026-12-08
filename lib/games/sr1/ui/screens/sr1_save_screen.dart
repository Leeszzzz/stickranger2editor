/// 一代「导入/导出」页。
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sr2editor/games/sr1/state/editor_controller.dart';
import 'package:sr2editor/games/sr1/ui/widgets/save_actions.dart';
import 'package:sr2editor/main.dart';
import 'package:sr2editor/shared/theme/pixel_theme.dart';
import 'package:sr2editor/shared/ui/common.dart';
import 'package:sr2editor/shared/ui/pixel_icons.dart';
import 'package:sr2editor/shared/ui/pixel_kit.dart';

class Sr1SaveScreen extends StatefulWidget {
  const Sr1SaveScreen({super.key});

  @override
  State<Sr1SaveScreen> createState() => _Sr1SaveScreenState();
}

class _Sr1SaveScreenState extends State<Sr1SaveScreen> {
  final _input = TextEditingController();
  final _output = TextEditingController();
  String? _error;
  bool _exported = false;

  @override
  void dispose() {
    _input.dispose();
    _output.dispose();
    super.dispose();
  }

  void _decode(Sr1EditorController controller) {
    final err = controller.loadFromString(_input.text);
    setState(() {
      _error = err;
      _exported = false;
      _output.clear();
    });
    if (err == null && mounted) {
      final n = controller.repairLog.length;
      showAppSnackBar(
        context,
        n == 0 ? '解析成功，可以开始编辑了' : '解析成功，已自动收敛 $n 处越界字段',
      );
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      if (mounted) showAppSnackBar(context, '剪贴板为空', error: true);
      return;
    }
    setState(() => _input.text = text);
  }

  Future<void> _export(Sr1EditorController controller) async {
    final s = await sr1ExportWithDialog(context);
    if (s == null) return;
    setState(() {
      _output.text = s;
      _exported = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Sr1Scope.watch(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: PixelLayout.contentMax),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 24, 40),
          children: [
            const WikiPageHeader(
              title: '导入/导出',
              breadcrumb: ['SR EDITOR', '导入/导出'],
              icon: PixelIcons.save,
            ),
            _StatusStrip(controller: controller, onUnload: _unload),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 880;
                final left = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ImportPanel(
                      input: _input,
                      error: _error,
                      onClearError: () => setState(() => _error = null),
                      onPaste: _paste,
                      onDecode: () => _decode(controller),
                    ),
                    const SizedBox(height: 16),
                    _ExportPanel(
                      controller: controller,
                      output: _output,
                      exported: _exported,
                      onExport: () => _export(controller),
                    ),
                  ],
                );
                final right = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ArchiveInfobox(controller: controller),
                    const SizedBox(height: 16),
                    const _GuidePanel(),
                  ],
                );
                if (!wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [left, const SizedBox(height: 16), right],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: left),
                    const SizedBox(width: 16),
                    SizedBox(width: 300, child: right),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _unload() {
    AppDeps.of(context).sr1Controller.unload();
    setState(() {
      _output.clear();
      _exported = false;
      _error = null;
    });
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({required this.controller, required this.onUnload});

  final Sr1EditorController controller;
  final VoidCallback onUnload;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final loaded = controller.hasSave;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: loaded ? p.panel : p.paperAlt,
        border: Border.all(color: p.border, width: PixelSize.border),
      ),
      child: Row(
        children: [
          PixelGlyph(
            loaded ? PixelIcons.check : PixelIcons.warning,
            size: 16,
            color: loaded ? p.success : p.accentDeep,
            accent: loaded ? p.success : p.accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              loaded
                  ? '存档已载入 · 可以前往总览 / 队伍 / 背包 / 关卡编辑'
                  : '尚未载入存档 · 在下方粘贴游戏 EXPORT 得到的字符串',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: loaded ? p.ink : p.inkSoft,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (loaded)
            PixelButton(
              label: '卸载',
              icon: PixelIcons.close,
              size: PixelButtonSize.small,
              tone: PixelButtonTone.ghost,
              onPressed: onUnload,
            ),
        ],
      ),
    );
  }
}

class _ImportPanel extends StatelessWidget {
  const _ImportPanel({
    required this.input,
    required this.error,
    required this.onClearError,
    required this.onPaste,
    required this.onDecode,
  });

  final TextEditingController input;
  final String? error;
  final VoidCallback onClearError;
  final VoidCallback onPaste;
  final VoidCallback onDecode;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return PixelPanel(
      title: '① 导入存档',
      icon: PixelIcons.download,
      accent: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelTextField(
            controller: input,
            hint: '粘贴一代存档字符串…',
            maxLines: 6,
            mono: true,
            onChanged: (_) => onClearError(),
          ),
          if (error != null) ...[
            const SizedBox(height: 10),
            PixelCallout(
              message: error!,
              icon: PixelIcons.warning,
              tone: PixelBadgeTone.danger,
              title: '解析失败',
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PixelButton(
                label: '粘贴剪贴板',
                icon: PixelIcons.copy,
                onPressed: onPaste,
              ),
              PixelButton(
                label: '解析存档',
                icon: PixelIcons.unlock,
                tone: PixelButtonTone.primary,
                onPressed: onDecode,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExportPanel extends StatelessWidget {
  const _ExportPanel({
    required this.controller,
    required this.output,
    required this.exported,
    required this.onExport,
  });

  final Sr1EditorController controller;
  final TextEditingController output;
  final bool exported;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    return PixelPanel(
      title: '② 导出存档',
      icon: PixelIcons.upload,
      accent: p.accent,
      trailing: PixelButton(
        label: '生成新存档',
        icon: PixelIcons.spark,
        tone: PixelButtonTone.primary,
        size: PixelButtonSize.small,
        onPressed: controller.hasSave ? onExport : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelTextField(
            controller: output,
            hint: '生成的新存档字符串将显示在这里…',
            maxLines: 6,
            readOnly: true,
            mono: true,
          ),
          if (exported) ...[
            const SizedBox(height: 10),
            PixelCallout(
              message: '修改存档前请务必备份原始字符串，编辑风险自负。',
              icon: PixelIcons.warning,
              tone: PixelBadgeTone.accent,
            ),
          ],
        ],
      ),
    );
  }
}

class _ArchiveInfobox extends StatelessWidget {
  const _ArchiveInfobox({required this.controller});

  final Sr1EditorController controller;

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    final loaded = controller.hasSave;
    return PixelPanel(
      title: '存档档案',
      icon: PixelIcons.book,
      accent: p.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelInfoTable(
            rows: [
              PixelInfoRow(
                '状态',
                loaded ? '已载入' : '未载入',
                valueColor: loaded ? p.success : p.inkFaint,
              ),
              PixelInfoRow(
                '密文长度',
                loaded ? '${controller.sourceString?.length ?? 0} 字符' : '—',
                mono: true,
              ),
              PixelInfoRow(
                '等级',
                loaded ? '${controller.level}' : '—',
                mono: true,
              ),
              PixelInfoRow(
                '经验',
                loaded ? formatInt(controller.exp) : '—',
                mono: true,
              ),
              PixelInfoRow(
                '金币',
                loaded ? formatInt(controller.gold) : '—',
                mono: true,
                valueColor: p.accentDeep,
              ),
              PixelInfoRow(
                '点数',
                loaded
                    ? '${controller.actualPoints}/${controller.expectedPoints}'
                    : '—',
                mono: true,
                valueColor: !loaded
                    ? null
                    : (controller.pointsBalanced ? p.success : p.danger),
              ),
              PixelInfoRow(
                '已通关',
                loaded ? '${controller.clearedStageCount} 关' : '—',
                mono: true,
              ),
            ],
          ),
          if (controller.decodeWarning != null) ...[
            const SizedBox(height: 10),
            PixelCallout(
              message: controller.decodeWarning!,
              icon: PixelIcons.info,
              tone: PixelBadgeTone.link,
            ),
          ],
          if (controller.repairLog.isNotEmpty) ...[
            const SizedBox(height: 10),
            PixelCallout(
              title: '已按游戏上限收敛',
              message: '以下字段超出游戏可接受范围，已自动修正'
                  '（否则进游戏会卡死）：\n${controller.repairLog.join('\n')}',
              icon: PixelIcons.warning,
              tone: PixelBadgeTone.danger,
            ),
          ],
        ],
      ),
    );
  }
}

class _GuidePanel extends StatelessWidget {
  const _GuidePanel();

  @override
  Widget build(BuildContext context) {
    final p = PixelPalette.of(context);
    const steps = [
      ('01', '导出', '在游戏中打开 IMPORT / EXPORT，复制存档字符串。'),
      ('02', '导入', '粘贴到「导入存档」并解析，随后编辑各页面。'),
      ('03', '回写', '生成新存档并复制，回到游戏 IMPORT。'),
    ];
    return PixelPanel(
      title: '使用说明',
      icon: PixelIcons.info,
      dense: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (no, title, body) in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.ink,
                      border: Border.all(color: p.border, width: 2),
                    ),
                    child: Text(
                      no,
                      style: TextStyle(
                        fontFamily: PixelFont.mono,
                        fontFamilyFallback: PixelFont.fallback,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.panel,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          body,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: p.inkSoft, height: 1.55),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          PixelDivider(color: p.border.withValues(alpha: 0.35)),
          const SizedBox(height: 8),
          Text(
            '一代的等级与加点强绑定：每级固定 8 点，'
            '改等级时必须同时调整加点，否则游戏会卡死。'
            '本工具会自动维持这个等式。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: p.inkSoft,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
