import 'dart:io';
import 'dart:ui';
import 'package:flutter/widgets.dart';
import '../bridge/eta_bridge.dart';

class WallpaperLayer extends StatelessWidget {
  const WallpaperLayer({
    super.key,
    required this.bridge,
    required this.child,
  });

  final EtaBridge bridge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final path = bridge.wallpaperPath;
    final hasFile = path != null && path.isNotEmpty && File(path).existsSync();

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: hasFile
              ? Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                )
              : const CustomPaint(
                  painter: _DefaultPrismMeshPainter(),
                  size: Size.infinite,
                ),
        ),
        if (bridge.wallpaperBlur > 0.1)
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: bridge.wallpaperBlur,
                sigmaY: bridge.wallpaperBlur,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        if (bridge.wallpaperDim > 0)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xFF000000)
                  .withValues(alpha: bridge.wallpaperDim),
            ),
          ),
        child,
      ],
    );
  }
}

class _DefaultPrismMeshPainter extends CustomPainter {
  const _DefaultPrismMeshPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1020), Color(0xFF152238), Color(0xFF0A0A12)],
        ).createShader(rect),
    );
    _blob(canvas, Offset(size.width * 0.18, size.height * 0.2),
        size.width * 0.6, const Color(0xFF00E5FF));
    _blob(canvas, Offset(size.width * 0.85, size.height * 0.48),
        size.width * 0.68, const Color(0xFF8A2BE2));
    _blob(canvas, Offset(size.width * 0.3, size.height * 0.82),
        size.width * 0.62, const Color(0xFFFF2E93));
  }

  void _blob(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.72),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant _DefaultPrismMeshPainter oldDelegate) => false;
}
