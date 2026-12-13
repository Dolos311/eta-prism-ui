import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Physical spring press wrapper using [SpringSimulation] for tactile bounce
/// and an animated specular highlight sheen on press / long-press.
class PrismSpringPress extends StatefulWidget {
  const PrismSpringPress({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.95,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.showSpecular = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final BorderRadius borderRadius;
  final bool showSpecular;

  @override
  State<PrismSpringPress> createState() => _PrismSpringPressState();
}

class _PrismSpringPressState extends State<PrismSpringPress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isPressed = false;

  static const SpringDescription _spring = SpringDescription(
    mass: 1.0,
    stiffness: 480.0,
    damping: 22.0,
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    final simulation = SpringSimulation(
      _spring,
      _controller.value,
      target,
      0.0,
    );
    _controller.animateWith(simulation);
  }

  void _handlePressStart() {
    if (!_isPressed) {
      setState(() => _isPressed = true);
    }
    _animateTo(widget.pressedScale);
  }

  void _handlePressEnd() {
    if (_isPressed) {
      setState(() => _isPressed = false);
    }
    _animateTo(1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _handlePressStart(),
      onTapUp: (_) {
        _handlePressEnd();
        widget.onTap?.call();
      },
      onTapCancel: _handlePressEnd,
      onLongPressStart: widget.onLongPress != null ? (_) => _handlePressStart() : null,
      onLongPressEnd: widget.onLongPress != null
          ? (_) {
              _handlePressEnd();
              widget.onLongPress?.call();
            }
          : null,
      onLongPressCancel: _handlePressEnd,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _controller.value.clamp(0.85, 1.18),
            child: child,
          );
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            widget.child,
            if (widget.showSpecular)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _isPressed ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 140),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: widget.borderRadius,
                        border: Border.all(
                          color: colors.onSurface.withValues(alpha: 0.24),
                          width: 1.0,
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0x38FFFFFF),
                            colors.primary.withValues(alpha: 0.08),
                            const Color(0x00FFFFFF),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
