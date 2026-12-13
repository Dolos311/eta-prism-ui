import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'eta_widgets.dart';
import '../bridge/eta_bridge.dart';
import 'prism_glass_banner.dart';
import 'prism_spring_press.dart';

enum _HomeExpandPanel { none, toolsAndAttach, modelAndStyle }

/// Floating LiquidGlass input dock with the two spring-expanding home panels:
/// 1) Attachments / Native Browser / PTY Terminal quick launcher
/// 2) Model / Reasoning effort / 3-tier EtaGlassMode quick switcher
class PrismInputDock extends StatefulWidget {
  const PrismInputDock({super.key, required this.bridge});
  final EtaBridge bridge;

  @override
  State<PrismInputDock> createState() => _PrismInputDockState();
}

class _PrismInputDockState extends State<PrismInputDock> {
  final TextEditingController _controller = TextEditingController();
  _HomeExpandPanel _activePanel = _HomeExpandPanel.none;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePanel(_HomeExpandPanel target) {
    setState(() {
      _activePanel = _activePanel == target ? _HomeExpandPanel.none : target;
    });
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    widget.bridge.invokeAction('submitMessage', {'text': text});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => SizeTransition(
            sizeFactor: anim,
            axisAlignment: 1.0,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: _activePanel == _HomeExpandPanel.none
              ? const SizedBox.shrink()
              : Padding(
                  key: ValueKey(_activePanel),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LiquidGlass(
                    style: LiquidGlassStyle.regular(colors),
                    borderRadius: BorderRadius.circular(24),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: _activePanel == _HomeExpandPanel.toolsAndAttach
                          ? _buildToolsPanel(context)
                          : _buildModelStylePanel(context),
                    ),
                  ),
                ),
        ),
        LiquidGlass(
          style: LiquidGlassStyle.regular(colors),
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                _SpringIconButton(
                  glyph: EtaGlyphs.add,
                  active: _activePanel == _HomeExpandPanel.toolsAndAttach,
                  onTap: () => _togglePanel(_HomeExpandPanel.toolsAndAttach),
                ),
                const SizedBox(width: 6),
                _SpringIconButton(
                  glyph: EtaGlyphs.sparkles,
                  active: _activePanel == _HomeExpandPanel.modelAndStyle,
                  onTap: () => _togglePanel(_HomeExpandPanel.modelAndStyle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration.collapsed(
                      hintText: '向 Kairo Eta 提问或下达指令…',
                    ),
                    maxLines: 4,
                    minLines: 1,
                    onSubmitted: (_) => _submit(),
                  ),
                ),
                const SizedBox(width: 8),
                PrismSpringPress(
                  pressedScale: 1.08,
                  borderRadius: BorderRadius.circular(20),
                  onLongPress: widget.bridge.isRunning
                      ? () => widget.bridge.invokeAction('stopRun')
                      : _submit,
                  child: FilledButton(
                    onPressed: widget.bridge.isRunning
                        ? () => widget.bridge.invokeAction('stopRun')
                        : _submit,
                    child: Text(
                      widget.bridge.isRunning ? '停止' : '发送',
                      style: TextStyle(color: colors.onPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToolsPanel(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('工具与原生入口', style: AppTextStyle.subheadline.of(context, emphasized: true)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            PrismSpringPress(
              pressedScale: 0.94,
              borderRadius: BorderRadius.circular(14),
              child: TonalButton(
                onPressed: () => widget.bridge.invokeAction('pickImage'),
                label: '图片附件',
                ),
            ),
            PrismSpringPress(
              pressedScale: 0.94,
              borderRadius: BorderRadius.circular(14),
              child: TonalButton(
                onPressed: () => widget.bridge.invokeAction('pickFile'),
                label: '文件附件',
                ),
            ),
            PrismSpringPress(
              pressedScale: 0.94,
              borderRadius: BorderRadius.circular(14),
              child: TonalButton(
                onPressed: () =>
                    widget.bridge.invokeAction('openNativeTerminal'),
                label: 'PTY 终端',
                ),
            ),
            PrismSpringPress(
              pressedScale: 0.94,
              borderRadius: BorderRadius.circular(14),
              child: TonalButton(
                onPressed: () =>
                    widget.bridge.invokeAction('openNativeBrowser'),
                label: '内置浏览器',
                ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildModelStylePanel(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('模型：${widget.bridge.currentModelName}',
                style: AppTextStyle.subheadline.of(context, emphasized: true)),
            TextButton(
              onPressed: () => widget.bridge.invokeAction('openModelPicker'),
              child: const Text('切换模型'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SegmentedControl<String>(
          value: widget.bridge.reasoningEffort,
          onChanged: (effort) {
            widget.bridge.invokeAction('setReasoningEffort', {'effort': effort});
            PrismGlassBanner.show(context, title: '推理强度已切换为 $effort');
          },
          segments: const [
            ('off', '关闭思考'),
            ('low', '轻度'),
            ('medium', '均衡'),
            ('high', '深度'),
          ],
        ),
        const SizedBox(height: 10),
        SegmentedControl<EtaGlassMode>(
          value: widget.bridge.glassMode,
          onChanged: (mode) {
            widget.bridge.setGlassMode(mode);
            PrismGlassBanner.show(context, title: '液态玻璃：${mode.label}');
          },
          segments: const [
            (EtaGlassMode.none, '关闭'),
            (EtaGlassMode.standard, '标准玻璃'),
            (EtaGlassMode.ultra, '增强透镜'),
          ],
        ),
      ],
    );
  }
}

class _SpringIconButton extends StatelessWidget {
  const _SpringIconButton({
    required this.glyph,
    required this.active,
    required this.onTap,
  });

  final Glyph glyph;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return PrismSpringPress(
      pressedScale: 1.15,
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      onLongPress: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active
              ? colors.primary.withValues(alpha: 0.24)
              : colors.surfaceContainer.withValues(alpha: 0.48),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: GlyphIcon(
          glyph,
          size: 18,
          color: active ? colors.primary : colors.onSurface,
        ),
      ),
    );
  }
}
