import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import '../bridge/eta_bridge.dart';
import '../widgets/eta_widgets.dart';
import '../widgets/prism_glass_banner.dart';
import '../widgets/prism_spring_press.dart';

/// Interactive Liquid Glass & Spring Physics Workshop page,
/// opened via [OpenContainer] zoom-from-card transition.
class GlassWorkshopPage extends StatefulWidget {
  const GlassWorkshopPage({super.key, required this.bridge});
  final EtaBridge bridge;

  @override
  State<GlassWorkshopPage> createState() => _GlassWorkshopPageState();
}

class _GlassWorkshopPageState extends State<GlassWorkshopPage> {
  bool _demoSwitch = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return EtaScaffold(
      showBack: true,
      title: const Text('Kairo 液态玻璃工坊'),
      body: PageList(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          GlassCard(
            radius: 24,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '实时折射与高光预览',
                    style: AppTextStyle.headline.of(context, emphasized: true),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '当前档位：${widget.bridge.glassMode.label} · 风格：${widget.bridge.colorStyle.name}',
                    style: AppTextStyle.footnote.of(context).copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 14),
                  SegmentedControl<EtaGlassMode>(
                    value: widget.bridge.glassMode,
                    onChanged: (mode) {
                      widget.bridge.setGlassMode(mode);
                      PrismGlassBanner.show(
                        context,
                        title: '已切换为 ${mode.label}',
                        subtitle: '实时作用于气泡、悬浮输入栏与横幅提示',
                      );
                    },
                    segments: const [
                      (EtaGlassMode.none, '关闭'),
                      (EtaGlassMode.standard, '标准玻璃'),
                      (EtaGlassMode.ultra, '增强透镜'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Section(
            title: '弹簧按压与横幅气泡演示',
            caption: '长按体验 SpringSimulation 物理回弹与高光边框',
          ),
          const SizedBox(height: 8),
          PrismSpringPress(
            pressedScale: 0.94,
            borderRadius: BorderRadius.circular(22),
            onTap: () => PrismGlassBanner.show(
              context,
              title: '液态玻璃横幅提示',
              subtitle: '上滑或轻点即可收起 · Prism UI 气泡样式',
            ),
            onLongPress: () => PrismGlassBanner.show(
              context,
              title: '已触发物理弹簧长按手势',
              subtitle: 'SpringSimulation(stiffness: 480, damping: 22)',
            ),
            child: GlassCard(
              radius: 22,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    GlyphIcon(EtaGlyphs.sparkles, color: colors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '轻点弹出玻璃横幅 / 长按回弹',
                            style: AppTextStyle.headline
                                .of(context, emphasized: true),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '按压时触发物理缩放曲线与边缘高光',
                            style: AppTextStyle.footnote.of(context).copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _demoSwitch,
                      onChanged: (v) => setState(() => _demoSwitch = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          GroupCard(
            children: [
              ListRow(
                title: const Text('对话气泡液态玻璃'),
                subtitle: const Text('开启后用户与助手气泡均启用实时折射'),
                trailing: Switch(
                  value: widget.bridge.glassBubbles,
                  onChanged: (v) {
                    widget.bridge.setGlassBubbles(v);
                    PrismGlassBanner.show(
                      context,
                      title: v ? '已开启气泡液态玻璃' : '已切换为轻量气泡',
                    );
                  },
                ),
              ),
              TapRow(
                title: const Text('当前模型'),
                subtitle: Text(widget.bridge.currentModelName),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                onTap: () => widget.bridge.invokeAction('openModelPicker'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
