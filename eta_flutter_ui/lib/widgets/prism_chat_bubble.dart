import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';
import 'eta_widgets.dart';
import '../bridge/eta_bridge.dart';
import 'prism_glass_banner.dart';
import 'prism_spring_press.dart';

/// Chat message bubble styled after FlClash / Prism UI.
/// Uses [LiquidGlass] refraction + specular highlight + [PrismSpringPress]
/// while keeping [RepaintBoundary] and [ValueListenableBuilder] on streaming tails
/// for smooth 120Hz performance.
class PrismChatBubble extends StatelessWidget {
  const PrismChatBubble({
    super.key,
    required this.message,
    required this.bridge,
    required this.isLastStreaming,
  });

  final ChatMessageModel message;
  final EtaBridge bridge;
  final bool isLastStreaming;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final colors = context.colorScheme;
    final useGlass = bridge.glassBubbles && bridge.glassMode != EtaGlassMode.none;

    final Widget textContent = isLastStreaming
        ? ValueListenableBuilder<String>(
            valueListenable: bridge.streamingTailText,
            builder: (context, liveText, _) {
              final display = liveText.isEmpty ? message.content : liveText;
              return Text(
                display,
                style: AppTextStyle.body.of(context).copyWith(
                  color: isUser ? colors.onPrimary : colors.onSurface,
                  height: 1.48,
                ),
              );
            },
          )
        : Text(
            message.content,
            style: AppTextStyle.body.of(context).copyWith(
              color: isUser ? colors.onPrimary : colors.onSurface,
              height: 1.48,
            ),
          );

    final Widget innerContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isUser && message.thinking.isNotEmpty) ...[
            Text(
              '思考过程',
              style: AppTextStyle.caption1.of(context, emphasized: true).copyWith(
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message.thinking,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.footnote.of(context).copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
          ],
          textContent,
        ],
      ),
    );

    final BorderRadius radius = BorderRadius.circular(20);

    final Widget bubbleBody = isUser
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: useGlass ? 0.68 : 0.90),
              borderRadius: radius,
              border: Border.all(
                color: const Color(0x33FFFFFF),
                width: 0.7,
              ),
            ),
            child: innerContent,
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainer.withValues(
                alpha: useGlass ? 0.42 : 0.82,
              ),
              borderRadius: radius,
              border: Border.all(
                color: colors.onSurface.withValues(alpha: 0.12),
                width: 0.7,
              ),
            ),
            child: innerContent,
          );

    final Widget wrappedBubble = useGlass
        ? LiquidGlass(
            style: LiquidGlassStyle.regular(colors),
            borderRadius: radius,
            child: bubbleBody,
          )
        : bubbleBody;

    return RepaintBoundary(
      child: Align(
        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.84,
          ),
          child: PrismSpringPress(
            pressedScale: 0.96,
            borderRadius: radius,
            onLongPress: () => _showBubbleActions(context),
            child: wrappedBubble,
          ),
        ),
      ),
    );
  }

  void _showBubbleActions(BuildContext context) {
    showSheet(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: GroupCard(
          children: [
            TapRow(
              title: const Text('复制内容'),
              trailing: const GlyphIcon(Glyphs.copy),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.content));
                Navigator.of(sheetCtx).pop();
                PrismGlassBanner.show(
                  context,
                  title: '已复制消息内容',
                  icon: Glyphs.copy,
                );
              },
            ),
            TapRow(
              title: const Text('引用回复'),
              onTap: () {
                bridge.invokeAction('quoteMessage', {
                  'id': message.id,
                  'role': message.role,
                  'content': message.content,
                });
                Navigator.of(sheetCtx).pop();
                PrismGlassBanner.show(context, title: '已引用该消息');
              },
            ),
            if (message.role == 'assistant')
              TapRow(
                title: const Text('重新生成'),
                onTap: () {
                  bridge.invokeAction('regenerateMessage', {'id': message.id});
                  Navigator.of(sheetCtx).pop();
                  PrismGlassBanner.show(context, title: '正在重新生成回复…');
                },
              ),
            TapRow(
              title: const Text('从此处创建对话分支'),
              onTap: () {
                bridge.invokeAction('branchConversation', {'id': message.id});
                Navigator.of(sheetCtx).pop();
                PrismGlassBanner.show(context, title: '已从此处创建分支');
              },
            ),
            TapRow(
              title: const Text('删除消息'),
              onTap: () {
                bridge.invokeAction('deleteMessageTurn', {'id': message.id});
                Navigator.of(sheetCtx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
