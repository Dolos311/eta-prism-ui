import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';
import '../bridge/eta_bridge.dart';
import '../widgets/prism_glass_banner.dart';
import '../widgets/prism_spring_press.dart';
import 'glass_workshop_page.dart';

/// Clean, non-glass Surface settings page matching Prism UI conventions:
/// exposes all 3 LiquidGlassMode levels (关闭 / 标准玻璃 / 增强透镜),
/// bubble glass toggle, zoom-from-card Workshop entry, and native Eta routes.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.bridge});
  final EtaBridge bridge;

  static const List<Color> _seeds = [
    Color(0xFF007AFF),
    Color(0xFFFF3B30),
    Color(0xFFFF9500),
    Color(0xFF34C759),
    Color(0xFFAF52DE),
    Color(0xFF00C7BE),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return PrismScaffold(
      appBar: const AppBar(title: Text('外观与系统设置')),
      body: PrismListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const SectionHeader(
            title: Text('液态玻璃与动效'),
            caption: Text('三档折射强度可调，仅对气泡、悬浮栏、横幅与按压高光生效'),
          ),
          const SizedBox(height: 8),
          SegmentedControl<LiquidGlassMode>(
            value: bridge.glassMode,
            onChanged: (mode) {
              bridge.setGlassMode(mode);
              final label = switch (mode) {
                LiquidGlassMode.none => '关闭',
                LiquidGlassMode.standard => '标准玻璃',
                LiquidGlassMode.ultra => '增强透镜',
              };
              PrismGlassBanner.show(context, title: '液态玻璃：$label');
            },
            segments: const [
              SegmentedControlSegment(
                value: LiquidGlassMode.none,
                label: Text('关闭'),
              ),
              SegmentedControlSegment(
                value: LiquidGlassMode.standard,
                label: Text('标准玻璃'),
              ),
              SegmentedControlSegment(
                value: LiquidGlassMode.ultra,
                label: Text('增强透镜'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListGroup(
            children: [
              ListRow(
                title: const Text('对话气泡液态玻璃'),
                subtitle: const Text('为聊天消息气泡启用折射与高光边框'),
                trailing: Switch(
                  value: bridge.glassBubbles,
                  onChanged: (v) {
                    bridge.setGlassBubbles(v);
                    PrismGlassBanner.show(
                      context,
                      title: v ? '已开启气泡液态玻璃' : '已关闭气泡液态玻璃',
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OpenContainer(
            transition: OpenContainerTransition.zoom,
            openBuilder: (_) => GlassWorkshopPage(bridge: bridge),
            closedBuilder: (_, open) => PrismSpringPress(
              pressedScale: 0.96,
              borderRadius: BorderRadius.circular(18),
              onTap: open,
              child: Surface(
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Glyphs.sparkles, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kairo 液态玻璃与物理动效工坊',
                                style: context.textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              '点击从卡片缩放展开，测试横幅气泡与弹簧回弹',
                              style: context.textTheme.bodySmall.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Glyphs.chevronForward),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: Text('主题与壁纸')),
          const SizedBox(height: 8),
          SegmentedControl<Brightness>(
            value: bridge.brightness,
            onChanged: bridge.setBrightness,
            segments: const [
              SegmentedControlSegment(
                  value: Brightness.light, label: Text('浅色')),
              SegmentedControlSegment(
                  value: Brightness.dark, label: Text('深色')),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedControl<ColorStyle>(
            value: bridge.colorStyle,
            onChanged: bridge.setColorStyle,
            segments: const [
              SegmentedControlSegment(
                  value: ColorStyle.vivid, label: Text('Vivid')),
              SegmentedControlSegment(
                  value: ColorStyle.tinted, label: Text('Tinted')),
              SegmentedControlSegment(
                  value: ColorStyle.soft, label: Text('Soft')),
              SegmentedControlSegment(
                  value: ColorStyle.monochrome, label: Text('Mono')),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _seeds
                .map(
                  (c) => PrismSpringPress(
                    pressedScale: 1.14,
                    borderRadius: BorderRadius.circular(17),
                    onTap: () => bridge.setSeedColor(c),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: bridge.seedColor == c
                            ? Border.all(
                                color: const Color(0xFFFFFFFF), width: 2.5)
                            : null,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          ListGroup(
            children: [
              ListRow(
                title: const Text('选择自定义聊天壁纸'),
                trailing: const Icon(Glyphs.chevronForward),
                onTap: () => bridge.invokeAction('pickWallpaper'),
              ),
              ListRow(
                title: const Text('壁纸模糊度'),
                trailing: SizedBox(
                  width: 140,
                  child: Slider(
                    value: bridge.wallpaperBlur / 24.0,
                    onChanged: (v) => bridge.setWallpaperBlur(v * 24.0),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeader(
            title: Text('Eta 原生功能入口'),
            caption: Text('直接调用原有 Kotlin 底层与原生工具页'),
          ),
          const SizedBox(height: 8),
          ListGroup(
            children: [
              ListRow(
                title: const Text('模型与提供商配置'),
                trailing: const Icon(Glyphs.chevronForward),
                onTap: () =>
                    bridge.invokeAction('openNativeRoute', {'route': 'providers'}),
              ),
              ListRow(
                title: const Text('权限健康与无障碍'),
                trailing: const Icon(Glyphs.chevronForward),
                onTap: () => bridge
                    .invokeAction('openNativeRoute', {'route': 'permissions'}),
              ),
              ListRow(
                title: const Text('PTY 终端与 Linux 环境'),
                trailing: const Icon(Glyphs.chevronForward),
                onTap: () => bridge.invokeAction('openNativeTerminal'),
              ),
              ListRow(
                title: const Text('内置浏览器'),
                trailing: const Icon(Glyphs.chevronForward),
                onTap: () => bridge.invokeAction('openNativeBrowser'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
