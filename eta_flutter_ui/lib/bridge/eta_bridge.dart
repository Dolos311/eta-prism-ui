import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Three glass tiers: prism_ui itself only has [LiquidGlassQuality]
/// (standard/ultra) plus null for no glass, so Eta keeps its own enum.
enum EtaGlassMode {
  none,
  standard,
  ultra;

  LiquidGlassQuality? get quality => switch (this) {
        EtaGlassMode.none => null,
        EtaGlassMode.standard => LiquidGlassQuality.standard,
        EtaGlassMode.ultra => LiquidGlassQuality.ultra,
      };

  String get label => switch (this) {
        EtaGlassMode.none => '关闭',
        EtaGlassMode.standard => '标准玻璃',
        EtaGlassMode.ultra => '增强透镜',
      };
}

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.role,
    required this.content,
    this.thinking = '',
    this.isStreaming = false,
  });

  final String id;
  final String role; // 'user' | 'assistant' | 'system'
  final String content;
  final String thinking;
  final bool isStreaming;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String? ?? '',
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      thinking: json['thinking'] as String? ?? '',
      isStreaming: json['isStreaming'] as bool? ?? false,
    );
  }
}

class ConversationSummaryModel {
  const ConversationSummaryModel({
    required this.id,
    required this.title,
    this.pinned = false,
    this.isRunning = false,
  });

  final String id;
  final String title;
  final bool pinned;
  final bool isRunning;

  factory ConversationSummaryModel.fromJson(Map<String, dynamic> json) {
    return ConversationSummaryModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '新对话',
      pinned: json['pinned'] as bool? ?? false,
      isRunning: json['isRunning'] as bool? ?? false,
    );
  }
}

/// Bridges Eta's Kotlin [AgentAppState] and [AgentAppViewModel] to Flutter
/// without rewriting any runtime, database, or Xposed hook logic.
class EtaBridge extends ChangeNotifier {
  static const MethodChannel _actions =
      MethodChannel('io.github.mangi.eta/actions');
  static const EventChannel _stateStream =
      EventChannel('io.github.mangi.eta/state');

  StreamSubscription<dynamic>? _subscription;

  // Theme & Wallpaper state
  Color seedColor = const Color(0xFF007AFF);
  ColorStyle colorStyle = ColorStyle.vivid;
  Brightness brightness = Brightness.dark;
  EtaGlassMode glassMode = EtaGlassMode.ultra;
  bool glassBubbles = true;
  String? wallpaperPath;
  double wallpaperBlur = 0.0;
  double wallpaperDim = 0.16;

  // Conversation state
  String currentConversationId = '';
  String currentModelName = 'Eta Agent';
  String reasoningEffort = 'medium';
  bool isRunning = false;
  List<ConversationSummaryModel> conversations = const [];
  List<ChatMessageModel> messages = const [];

  /// Dedicated notifier for the active streaming message so token updates
  /// only repaint the last bubble instead of the whole LiquidGlass tree.
  final ValueNotifier<String> streamingTailText = ValueNotifier<String>('');

  void startListening() {
    _subscription ??= _stateStream.receiveBroadcastStream().listen(
      _onNativeEvent,
      onError: (_) {},
    );
    invokeAction('requestInitialSync');
  }

  void _onNativeEvent(dynamic raw) {
    if (raw is! String) return;
    final Map<String, dynamic> data =
        jsonDecode(raw) as Map<String, dynamic>;
    final type = data['type'] as String? ?? 'snapshot';

    if (type == 'stream_delta') {
      streamingTailText.value = data['content'] as String? ?? '';
      return;
    }

    currentConversationId =
        data['conversationId'] as String? ?? currentConversationId;
    currentModelName = data['modelName'] as String? ?? currentModelName;
    reasoningEffort = data['reasoningEffort'] as String? ?? reasoningEffort;
    isRunning = data['isRunning'] as bool? ?? false;

    if (data.containsKey('wallpaperPath')) {
      wallpaperPath = data['wallpaperPath'] as String?;
    }

    final rawConvs = data['conversations'] as List<dynamic>?;
    if (rawConvs != null) {
      conversations = rawConvs
          .map((e) =>
              ConversationSummaryModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    }

    final rawMsgs = data['messages'] as List<dynamic>?;
    if (rawMsgs != null) {
      messages = rawMsgs
          .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
      if (messages.isNotEmpty && messages.last.isStreaming) {
        streamingTailText.value = messages.last.content;
      }
    }

    notifyListeners();
  }

  Future<void> invokeAction(String method, [Map<String, dynamic>? args]) async {
    try {
      await _actions.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // Allows standalone UI preview without Android host attached.
    }
  }

  void setSeedColor(Color c) {
    seedColor = c;
    notifyListeners();
  }

  void setColorStyle(ColorStyle s) {
    colorStyle = s;
    notifyListeners();
  }

  void setBrightness(Brightness b) {
    brightness = b;
    notifyListeners();
  }

  void setGlassMode(EtaGlassMode m) {
    glassMode = m;
    notifyListeners();
  }

  void setGlassBubbles(bool enabled) {
    glassBubbles = enabled;
    notifyListeners();
  }

  void setWallpaperBlur(double v) {
    wallpaperBlur = v;
    notifyListeners();
  }

  void setWallpaperDim(double v) {
    wallpaperDim = v;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    streamingTailText.dispose();
    super.dispose();
  }
}
