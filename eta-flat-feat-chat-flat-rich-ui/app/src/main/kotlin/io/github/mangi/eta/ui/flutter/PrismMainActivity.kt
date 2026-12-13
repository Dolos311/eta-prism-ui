package io.github.mangi.eta.ui.flutter

import android.content.Context
import android.os.Bundle
import android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.view.WindowCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.github.mangi.eta.EtaApp
import io.github.mangi.eta.agent.runtime.AgentRuntimeService
import io.github.mangi.eta.ui.app.AgentAppViewModel
import kotlinx.coroutines.launch

/**
 * 主聊天入口 Activity：承载预热的 Flutter `eta_prism_engine`（prism_ui 液态玻璃界面），
 * 并通过 [EtaFlutterBridge] 复用原生的 [AgentAppViewModel] 与全部 Kotlin/C++/Xposed 后端。
 */
class PrismMainActivity : FlutterFragmentActivity() {

    private lateinit var viewModel: AgentAppViewModel
    private lateinit var bridge: EtaFlutterBridge

    private val pickImageLauncher = registerForActivityResult(
        ActivityResultContracts.GetContent(),
    ) { uri -> bridge.handlePickedImage(uri) }

    private val pickFilesLauncher = registerForActivityResult(
        ActivityResultContracts.OpenMultipleDocuments(),
    ) { uris -> bridge.handlePickedFiles(uris) }

    private val pickWallpaperLauncher = registerForActivityResult(
        ActivityResultContracts.GetContent(),
    ) { uri -> bridge.handlePickedWallpaper(uri) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)

        viewModel = ViewModelProvider(
            this,
            ViewModelProvider.AndroidViewModelFactory.getInstance(application),
        )[AgentAppViewModel::class.java]

        bridge = EtaFlutterBridge(
            context = this,
            viewModel = viewModel,
            scope = lifecycleScope,
            onPickImage = { pickImageLauncher.launch("image/*") },
            onPickFile = { pickFilesLauncher.launch(arrayOf("*/*")) },
            onPickWallpaper = { pickWallpaperLauncher.launch("image/*") },
        )

        flutterEngine?.dartExecutor?.binaryMessenger?.let(bridge::attach)

        lifecycleScope.launch {
            repeatOnLifecycle(Lifecycle.State.STARTED) {
                AgentRuntimeService.keepScreenOn.collect { enabled ->
                    if (enabled) {
                        window.addFlags(FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(FLAG_KEEP_SCREEN_ON)
                    }
                }
            }
        }
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine? {
        return FlutterEngineCache.getInstance().get(EtaApp.PRISM_ENGINE_ID)
            ?: FlutterEngine(context.applicationContext).also { engine ->
                engine.dartExecutor.executeDartEntrypoint(
                    DartExecutor.DartEntrypoint.createDefault(),
                )
                FlutterEngineCache.getInstance().put(EtaApp.PRISM_ENGINE_ID, engine)
            }
    }

    override fun shouldDestroyEngineWithHost(): Boolean = false
}
