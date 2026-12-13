import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import '../bridge/eta_bridge.dart';
import '../widgets/eta_widgets.dart';
import '../widgets/prism_glass_banner.dart';
import '../widgets/prism_spring_press.dart';
import 'glass_workshop_page.dart';

/// Clean, non-glass settings page matching Prism UI conventions:
/// exposes all 3 glass tiers (关闭 / 标准玻璃 / 增强透镜),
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

    return EtaScaffold(
      showBack: true,
      title: const Text('外观与系统设置'),
      body: PageList(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const Section(
            title: '液态玻璃与动效',
            caption: '三档折射强度可调，仅对气泡、悬浮栏、横幅与按压高光生效',
          ),
          const SizedBox(height: 8),
          SegmentedControl<EtaGlassMode>(
            value: bridge.glassMode,
            onChanged: (mode) {
              bridge.setGlassMode(mode);
              PrismGlassBanner.show(context, title: '液态玻璃：${mode.label}');
            },
            segments: const [
              (EtaGlassMode.none, '关闭'),
              (EtaGlassMode.standard, '标准玻璃'),
              (EtaGlassMode.ultra, '增强透镜'),
            ],
          ),
          const SizedBox(height: 12),
          GroupCard(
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
            openBuilder: (_, _) => GlassWorkshopPage(bridge: bridge),
            closedBuilder: (_, open) => PrismSpringPress(
              pressedScale: 0.96,
              borderRadius: BorderRadius.circular(18),
              onTap: open,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      GlyphIcon(EtaGlyphs.sparkles, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kairo 液态玻璃与物理动效工坊',
                              style: AppTextStyle.headline
                                  .of(context, emphasized: true),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '点击从卡片缩放展开，测试横幅气泡与弹簧回弹',
                              style: AppTextStyle.footnote.of(context).copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const GlyphIcon(Glyphs.chevronForward),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Section(title: '主题与壁纸'),
          const SizedBox(height: 8),
          SegmentedControl<Brightness>(
            value: bridge.brightness,
            onChanged: bridge.setBrightness,
            segments: const [
              (Brightness.light, '浅色'),
              (Brightness.dark, '深色'),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedControl<ColorStyle>(
            value: bridge.colorStyle,
            onChanged: bridge.setColorStyle,
            segments: const [
              (ColorStyle.vivid, 'Vivid'),
              (ColorStyle.tinted, 'Tinted'),
              (ColorStyle.soft, 'Soft'),
              (ColorStyle.monochrome, 'Mono'),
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
          GroupCard(
            children: [
              TapRow(
                title: const Text('选择自定义聊天壁纸'),
                trailing: const GlyphIcon(Glyphs.chevronForward),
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
          const Section(
            title: 'Eta 原生功能入口',
            caption: '直接调用原有 Kotlin 底层与原生工具页',
          ),
          const SizedBox(height: 8),
          GroupCard(
            children: [
              TapRow(
                title: const Text('模型与提供商配置'),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                onTap: () =>
                    bridge.invokeAction('openNativeRoute', {'route': 'providers'}),
              ),
              TapRow(
                title: const Text('权限健康与无障碍'),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                onTap: () => bridge
                    .invokeAction('openNativeRoute', {'route': 'permissions'}),
              ),
              TapRow(
                title: const Text('PTY 终端与 Linux 环境'),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                onTap: () => bridge.invokeAction('openNativeTerminal'),
              ),
              TapRow(
                title: const Text('内置浏览器'),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                onTap: () => bridge.invokeAction('openNativeBrowser'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
