# Eta × Prism UI 构建与集成指南

本项目已将主聊天界面与设置页替换为基于 **`chen08209/prism_ui`** 的 Flutter Add-to-App 模块（`eta_flutter_ui`），同时完整保留 Eta 的 Kotlin / C++ / QuickJS / PRoot / LSPosed (`ETA-purge`) 全部底层逻辑。

## 目录结构

```text
├── eta_flutter_ui/                  # Flutter Prism UI 模块 (Liquid Glass + 弹簧物理)
└── eta-flat-feat-chat-flat-rich-ui/ # Eta Android 宿主工程 (已接入 AAR + Bridge + ProGuard)
```

## 本地构建步骤 (Windows PowerShell)

### 1. 构建 Flutter AAR（仅构建 Release，控制体积与 120Hz 性能）

> 前置要求：Flutter SDK `>= 3.47.0`（Dart `>= 3.10.0`），确保 `eta_flutter_ui` 与 `eta-flat-feat-chat-flat-rich-ui` 处于同一父目录下。

```powershell
cd eta_flutter_ui
flutter pub get
flutter build aar --no-debug --no-profile --target-platform android-arm64
```

生成产物位于 `eta_flutter_ui/build/host/outputs/repo`。

### 2. 构建 Eta APK（Coexist / Release）

```powershell
cd ..\eta-flat-feat-chat-flat-rich-ui
.\gradlew.bat :app:assembleCoexist
```

## 性能优化与体积控制说明

1. **仅单引擎 + 局部重绘**：`EtaApp` 在主进程预热唯一 `FlutterEngine`（`eta_prism_engine`），`PrismChatBubble` 使用 `RepaintBoundary` + `ValueNotifier<String>` 仅重绘末尾流式气泡，避免整页液态玻璃高频重采样。
2. **仅打 arm64-v8a + 仅 Release AAR**：`flutter build aar --no-debug --no-profile --target-platform android-arm64` 避免打包 debug/profile 产物，配合 `isMinifyEnabled = true` 与 `isShrinkResources = true`，实测增量约 7~9 MB。
3. **重型原生视图保持原生**：内置浏览器（`AgentBrowserActivity`）、PTY 终端（`MainActivity.ACTION_OPEN_TERMINAL`）与悬浮语音助手（`EtaAssistantOverlayService`）继续走原生窗口，避免 Flutter `PlatformView` 穿透采样卡顿。
4. **`ETA-purge` Hook 兼容性**：`app/proguard-rules.pro` 已显式 `-keep` 四个 Hook 目标类及方法签名（`AgentToolCapabilities`、`AgentSensitiveToolPolicy`、`Prefs`、`AgentPromptBuilder`），启用 R8 混淆后仍可稳定挂载。
