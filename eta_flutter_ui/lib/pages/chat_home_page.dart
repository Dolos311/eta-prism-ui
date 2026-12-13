import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';
import '../bridge/eta_bridge.dart';
import '../widgets/prism_chat_bubble.dart';
import '../widgets/prism_glass_banner.dart';
import '../widgets/prism_input_dock.dart';
import '../widgets/prism_spring_press.dart';
import 'glass_workshop_page.dart';
import 'settings_page.dart';

class ChatHomePage extends StatelessWidget {
  const ChatHomePage({super.key, required this.bridge});
  final EtaBridge bridge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return PrismScaffold(
      backgroundColor: const Color(0x00000000),
      appBar: AppBar(
        leading: PrismSpringPress(
          pressedScale: 0.90,
          borderRadius: BorderRadius.circular(18),
          child: TonalButton(
            onPressed: () => _openSidebar(context),
            child: const Icon(Glyphs.menu),
          ),
        ),
        title: OpenContainer(
          transition: OpenContainerTransition.zoom,
          openBuilder: (_) => GlassWorkshopPage(bridge: bridge),
          closedBuilder: (_, open) => GestureDetector(
            onTap: open,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    bridge.currentModelName,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Glyphs.sparkles, size: 15, color: colors.primary),
              ],
            ),
          ),
        ),
        actions: [
          PrismSpringPress(
            pressedScale: 0.90,
            borderRadius: BorderRadius.circular(18),
            child: TonalButton(
              onPressed: () {
                bridge.invokeAction('createConversation');
                PrismGlassBanner.show(context, title: '已新建对话');
              },
              child: const Icon(Glyphs.add),
            ),
          ),
          const SizedBox(width: 8),
          OpenContainer(
            transition: OpenContainerTransition.push,
            openBuilder: (_) => SettingsPage(bridge: bridge),
            closedBuilder: (_, open) => PrismSpringPress(
              pressedScale: 0.90,
              borderRadius: BorderRadius.circular(18),
              child: TonalButton(
                onPressed: open,
                child: const Icon(Glyphs.settings),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: bridge.messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: OpenContainer(
                        transition: OpenContainerTransition.zoom,
                        openBuilder: (_) => GlassWorkshopPage(bridge: bridge),
                        closedBuilder: (_, open) => PrismSpringPress(
                          pressedScale: 0.96,
                          borderRadius: BorderRadius.circular(24),
                          onTap: open,
                          child: LiquidGlass(
                            borderRadius: BorderRadius.circular(24),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Kairo Eta × Prism UI',
                                    style: context.textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '轻点此卡片可缩放展开「液态玻璃工坊」，调试关闭 / 标准 / 增强透镜与弹簧物理动效。',
                                    style: context.textTheme.bodyMedium,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : PrismListView(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 130),
                    children: [
                      for (int i = 0; i < bridge.messages.length; i++) ...[
                        PrismChatBubble(
                          message: bridge.messages[i],
                          bridge: bridge,
                          isLastStreaming: i == bridge.messages.length - 1 &&
                              bridge.messages[i].isStreaming,
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
          ),
          PositionedDirectional(
            start: 12,
            end: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: PrismInputDock(bridge: bridge),
            ),
          ),
        ],
      ),
    );
  }

  void _openSidebar(BuildContext context) {
    showPrismSheet(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('会话列表', style: context.textTheme.titleMedium),
                FilledButton(
                  onPressed: () {
                    bridge.invokeAction('createConversation');
                    Navigator.of(sheetCtx).pop();
                    PrismGlassBanner.show(context, title: '已新建对话');
                  },
                  child: const Text('新对话'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (bridge.conversations.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('暂无历史会话'),
              )
            else
              ListGroup(
                children: [
                  for (final conv in bridge.conversations.take(20))
                    ListRow(
                      title: Text(conv.title),
                      subtitle: conv.isRunning ? const Text('运行中…') : null,
                      trailing: conv.id == bridge.currentConversationId
                          ? const Icon(Glyphs.check)
                          : null,
                      onTap: () {
                        bridge.invokeAction(
                            'selectConversation', {'id': conv.id});
                        Navigator.of(sheetCtx).pop();
                        PrismGlassBanner.show(
                          context,
                          title: '已切换会话',
                          subtitle: conv.title,
                        );
                      },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
