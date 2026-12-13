import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:prism_ui/prism_ui.dart';

import 'bridge/eta_bridge.dart';
import 'l10n.dart';
import 'pages/chat_home_page.dart';
import 'widgets/wallpaper_layer.dart';

void main() {
  runApp(const EtaPrismApp());
}

class EtaPrismApp extends StatefulWidget {
  const EtaPrismApp({super.key});

  @override
  State<EtaPrismApp> createState() => _EtaPrismAppState();
}

class _EtaPrismAppState extends State<EtaPrismApp> {
  final EtaBridge _bridge = EtaBridge();

  @override
  void initState() {
    super.initState();
    _bridge.startListening();
  }

  @override
  void dispose() {
    _bridge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _bridge,
      builder: (context, _) {
        final colorScheme = ColorScheme.fromSeed(
          seedColor: _bridge.seedColor,
          brightness: _bridge.brightness,
          style: _bridge.colorStyle,
        );

        return PrismApp(
          title: 'Eta',
          theme: ThemeData(
            colorScheme: colorScheme,
            scaffoldBackgroundColor: const Color(0x00000000),
          ),
          liquidGlass: _bridge.glassMode.quality,
          localizationsDelegates: const [
            EtaUiLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          builder: (context, child) {
            final size = MediaQuery.sizeOf(context);
            return ViewScope(
              size: size,
              isMobile: size.width < 600,
              child: WallpaperLayer(
                bridge: _bridge,
                child: child!,
              ),
            );
          },
          home: ChatHomePage(bridge: _bridge),
        );
      },
    );
  }
}
