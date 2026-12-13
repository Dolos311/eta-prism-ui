package io.github.mangi.eta.ui.flutter

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.compose.runtime.snapshotFlow
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.github.mangi.eta.data.model.ChatBackgroundType
import io.github.mangi.eta.data.model.ReasoningEffort
import io.github.mangi.eta.data.repository.AppearanceSettingsRepository
import io.github.mangi.eta.ui.MainActivity
import io.github.mangi.eta.ui.app.AgentAppViewModel
import io.github.mangi.eta.ui.components.chat.shell.ChatBackgroundStorage
import io.github.mangi.eta.ui.model.AgentChatUiState
import io.github.mangi.eta.ui.model.AgentMessageUi
import io.github.mangi.eta.ui.model.AgentModelPickerUiState
import io.github.mangi.eta.ui.model.ConversationPaneUiState
import io.github.mangi.eta.ui.model.RunTraceMessageUi
import io.github.mangi.eta.ui.model.SuggestionChipsMessageUi
import io.github.mangi.eta.ui.model.SystemNoticeMessageUi
import io.github.mangi.eta.ui.model.ThinkingMessageUi
import io.github.mangi.eta.ui.model.ToolActivityMessageUi
import io.github.mangi.eta.ui.model.ToolActivityStatusUi
import io.github.mangi.eta.ui.model.ToolSummaryMessageUi
import io.github.mangi.eta.ui.model.UserMessageUi
import io.github.mangi.eta.ui.screens.browser.AgentBrowserActivity
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject

/**
 * Bridges Eta's Kotlin [AgentAppState] & [AgentAppViewModel] to the Flutter Prism UI
 * without altering any runtime, database, QuickJS, or LSPosed hook logic.
 */
internal class EtaFlutterBridge(
    private val context: Context,
    private val viewModel: AgentAppViewModel,
    private val scope: CoroutineScope,
    private val onPickImage: () -> Unit,
    private val onPickFile: () -> Unit,
    private val onPickWallpaper: () -> Unit,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private var observationJob: Job? = null
    private var appearanceJob: Job? = null

    @Volatile
    private var cachedWallpaperPath: String? = null

    private var lastStreamingMessageId: String? = null
    private var lastMessageCount: Int = -1
    private var lastConversationId: String? = null
    private var lastIsStreaming: Boolean = false

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL_ACTIONS).setMethodCallHandler(this)
        EventChannel(messenger, CHANNEL_STATE).setStreamHandler(this)
        startObservingAppearance()
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        startObservingState()
        pushFullSnapshot()
    }

    override fun onCancel(arguments: Any?) {
        observationJob?.cancel()
        observationJob = null
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val state = viewModel.state
        when (call.method) {
            "requestInitialSync" -> {
                pushFullSnapshot()
                result.success(null)
            }
            "submitMessage" -> {
                val text = call.argument<String>("text")?.trim().orEmpty()
                if (text.isNotEmpty()) {
                    state.sendCurrentMessage(text)
                }
                result.success(null)
            }
            "stopRun" -> {
                state.stopCurrentRun()
                result.success(null)
            }
            "createConversation" -> {
                state.createConversation()
                result.success(null)
            }
            "selectConversation" -> {
                val id = call.argument<String>("id").orEmpty()
                if (id.isNotBlank()) {
                    state.selectConversation(id)
                }
                result.success(null)
            }
            "quoteMessage" -> {
                val id = call.argument<String>("id").orEmpty()
                val role = call.argument<String>("role") ?: "assistant"
                val content = call.argument<String>("content").orEmpty()
                if (id.isNotBlank()) {
                    state.quoteMessage(id, role, content)
                }
                result.success(null)
            }
            "regenerateMessage" -> {
                val id = call.argument<String>("id").orEmpty()
                if (id.isNotBlank()) {
                    state.regenerateMessage(id)
                }
                result.success(null)
            }
            "branchConversation" -> {
                val id = call.argument<String>("id").orEmpty()
                val convId = state.conversationPaneState.selectedConversationId.orEmpty()
                if (id.isNotBlank() && convId.isNotBlank()) {
                    state.branchConversation(convId, id)
                }
                result.success(null)
            }
            "deleteMessageTurn" -> {
                val id = call.argument<String>("id").orEmpty()
                if (id.isNotBlank()) {
                    state.deleteMessageTurn(id)
                }
                result.success(null)
            }
            "setReasoningEffort" -> {
                val effortWire = call.argument<String>("effort") ?: "medium"
                val effort = ReasoningEffort.entries.firstOrNull {
                    it.wireValue.equals(effortWire, ignoreCase = true)
                } ?: ReasoningEffort.MEDIUM
                state.updateReasoningEffort(effort)
                result.success(null)
            }
            "pickImage" -> {
                onPickImage()
                result.success(null)
            }
            "pickFile" -> {
                onPickFile()
                result.success(null)
            }
            "pickWallpaper" -> {
                onPickWallpaper()
                result.success(null)
            }
            "openNativeTerminal" -> {
                val intent = Intent(context, MainActivity::class.java).apply {
                    action = MainActivity.ACTION_OPEN_TERMINAL
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                result.success(null)
            }
            "openNativeBrowser" -> {
                val sessionKey = state.conversationPaneState.selectedConversationId
                    ?.takeIf { it.isNotBlank() } ?: "default"
                context.startActivity(
                    AgentBrowserActivity.createIntent(context, sessionKey)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
                result.success(null)
            }
            "openModelPicker", "openNativeRoute" -> {
                val intent = Intent(context, MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun handlePickedImage(uri: Uri?) {
        uri ?: return
        viewModel.state.attachImage(uri.toString())
    }

    fun handlePickedFiles(uris: List<Uri>) {
        if (uris.isEmpty()) return
        viewModel.state.attachFiles(uris.map { it.toString() })
    }

    fun handlePickedWallpaper(uri: Uri?) {
        uri ?: return
        scope.launch(Dispatchers.IO) {
            val savedPath = ChatBackgroundStorage.importWallpaper(context, uri) ?: return@launch
            AppearanceSettingsRepository.update { current ->
                current.copy(
                    chatBackground = current.chatBackground.copy(
                        type = ChatBackgroundType.CUSTOM_IMAGE,
                        customImagePath = savedPath,
                    ),
                )
            }
            cachedWallpaperPath = savedPath
            mainHandler.post { pushFullSnapshot() }
        }
    }

    private fun startObservingAppearance() {
        if (appearanceJob != null) return
        appearanceJob = scope.launch {
            AppearanceSettingsRepository.settingsFlow().collectLatest { appearance ->
                val nextPath = if (appearance.chatBackground.type == ChatBackgroundType.CUSTOM_IMAGE) {
                    appearance.chatBackground.customImagePath
                } else {
                    null
                }
                if (nextPath != cachedWallpaperPath) {
                    cachedWallpaperPath = nextPath
                    pushFullSnapshot()
                }
            }
        }
    }

    private fun startObservingState() {
        observationJob?.cancel()
        observationJob = scope.launch {
            snapshotFlow {
                Triple(
                    viewModel.state.homeState,
                    viewModel.state.conversationPaneState,
                    viewModel.state.modelPickerState,
                )
            }.collectLatest { (home, pane, picker) ->
                val messages = home.messages
                val lastMsg = messages.lastOrNull() as? AgentMessageUi
                val currentConvId = pane.selectedConversationId.orEmpty()

                val isFastDelta = home.isStreaming &&
                    lastIsStreaming &&
                    currentConvId == lastConversationId &&
                    messages.size == lastMessageCount &&
                    lastMsg != null &&
                    lastMsg.id == lastStreamingMessageId &&
                    lastMsg.isStreaming

                if (isFastDelta) {
                    emitJson(
                        JSONObject().apply {
                            put("type", "stream_delta")
                            put("content", lastMsg!!.content)
                        },
                    )
                } else {
                    lastConversationId = currentConvId
                    lastMessageCount = messages.size
                    lastIsStreaming = home.isStreaming
                    lastStreamingMessageId = lastMsg?.id
                    emitSnapshot(home, pane, picker)
                }
            }
        }
    }

    private fun pushFullSnapshot() {
        val state = viewModel.state
        emitSnapshot(state.homeState, state.conversationPaneState, state.modelPickerState)
    }

    private fun emitSnapshot(
        home: AgentChatUiState,
        pane: ConversationPaneUiState,
        picker: AgentModelPickerUiState,
    ) {
        val wallpaperPath = cachedWallpaperPath

        val json = JSONObject().apply {
            put("type", "snapshot")
            put("conversationId", pane.selectedConversationId.orEmpty())
            put("modelName", picker.selectedModel?.displayName ?: "Eta Agent")
            put("reasoningEffort", home.reasoningEffort.wireValue)
            put("isRunning", home.isStreaming)
            if (wallpaperPath != null) {
                put("wallpaperPath", wallpaperPath)
            }
            put("conversations", JSONArray().apply {
                pane.conversations.forEach { conv ->
                    put(JSONObject().apply {
                        put("id", conv.id)
                        put("title", conv.title)
                        put("pinned", conv.isPinned)
                        put("isRunning", conv.isActiveRun)
                    })
                }
            })
            put("messages", JSONArray().apply {
                home.messages.forEach { msg ->
                    put(JSONObject().apply {
                        put("id", msg.id)
                        when (msg) {
                            is UserMessageUi -> {
                                put("role", "user")
                                put("content", msg.content)
                                put("isStreaming", false)
                            }
                            is AgentMessageUi -> {
                                put("role", "assistant")
                                put("content", msg.content)
                                put("isStreaming", msg.isStreaming)
                            }
                            is ThinkingMessageUi -> {
                                put("role", "assistant")
                                put("content", "")
                                put("thinking", msg.content)
                                put("isStreaming", msg.isStreaming)
                            }
                            is ToolActivityMessageUi -> {
                                val statusLabel = when (msg.status) {
                                    ToolActivityStatusUi.Running -> "执行中"
                                    ToolActivityStatusUi.Success -> "已完成"
                                    ToolActivityStatusUi.Failed -> "失败"
                                    ToolActivityStatusUi.Unknown -> "未知"
                                }
                                val detail = msg.resultSummary?.takeIf { it.isNotBlank() }
                                    ?: msg.argumentsSummary
                                put("role", "system")
                                put("content", "[工具 ${msg.toolName} · $statusLabel] $detail".trim())
                                put("isStreaming", msg.status == ToolActivityStatusUi.Running)
                            }
                            is ToolSummaryMessageUi -> {
                                put("role", "system")
                                put("content", "[工具调用摘要] ${msg.tools.joinToString(", ")}")
                                put("isStreaming", false)
                            }
                            is RunTraceMessageUi -> {
                                val summary = msg.capabilities.joinToString(" · ") { it.title }
                                put("role", "system")
                                put("content", if (summary.isBlank()) "[可用能力]" else "[可用能力] $summary")
                                put("isStreaming", false)
                            }
                            is SuggestionChipsMessageUi -> {
                                put("role", "system")
                                put("content", msg.prompts.joinToString(" / "))
                                put("isStreaming", false)
                            }
                            is SystemNoticeMessageUi -> {
                                put("role", "system")
                                put("content", msg.detail ?: msg.code.wireValue)
                                put("isStreaming", msg.running)
                            }
                        }
                    })
                }
            })
        }
        emitJson(json)
    }

    private fun emitJson(payload: JSONObject) {
        val encoded = payload.toString()
        if (Looper.myLooper() == Looper.getMainLooper()) {
            eventSink?.success(encoded)
        } else {
            mainHandler.post { eventSink?.success(encoded) }
        }
    }

    companion object {
        private const val CHANNEL_ACTIONS = "io.github.mangi.eta/actions"
        private const val CHANNEL_STATE = "io.github.mangi.eta/state"
    }
}
