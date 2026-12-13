import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

/// Custom glyphs drawn on prism_ui's glyph engine (the package only ships
/// the glyphs its own components draw: chevrons, check, copy, ...).
abstract final class EtaGlyphs {
  static const menu = Glyph([
    GlyphPolyline([GlyphVertex(4, 7), GlyphVertex(20, 7)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(4, 12), GlyphVertex(20, 12)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(4, 17), GlyphVertex(20, 17)],
        role: GlyphRole.line),
  ]);

  static const add = Glyph([
    GlyphPolyline([GlyphVertex(12, 5), GlyphVertex(12, 19)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(5, 12), GlyphVertex(19, 12)],
        role: GlyphRole.line),
  ]);

  static const settings = Glyph([
    GlyphCircle(12, 12, 3.2),
    GlyphPolyline([GlyphVertex(12, 3), GlyphVertex(12, 6)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(12, 18), GlyphVertex(12, 21)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(3, 12), GlyphVertex(6, 12)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(18, 12), GlyphVertex(21, 12)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(5.6, 5.6), GlyphVertex(7.8, 7.8)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(16.2, 16.2), GlyphVertex(18.4, 18.4)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(18.4, 5.6), GlyphVertex(16.2, 7.8)],
        role: GlyphRole.line),
    GlyphPolyline([GlyphVertex(7.8, 16.2), GlyphVertex(5.6, 18.4)],
        role: GlyphRole.line),
  ]);

  static const sparkles = Glyph([
    GlyphPolyline([
      GlyphVertex(12, 3),
      GlyphVertex(14.2, 9.8),
      GlyphVertex(21, 12),
      GlyphVertex(14.2, 14.2),
      GlyphVertex(12, 21),
      GlyphVertex(9.8, 14.2),
      GlyphVertex(3, 12),
      GlyphVertex(9.8, 9.8),
    ], closed: true),
  ]);
}

/// A page scaffold: [PrismScaffold] requires a [ScaffoldBar] (there is no
/// appBar slot), which in turn needs a loading listenable.
class EtaScaffold extends StatefulWidget {
  const EtaScaffold({
    super.key,
    required this.title,
    required this.body,
    this.leading,
    this.actions = const [],
    this.showBack = false,
    this.backgroundColor = const Color(0x00000000),
  });

  final Widget title;
  final Widget body;
  final Widget? leading;
  final List<Widget> actions;
  final bool showBack;
  final Color backgroundColor;

  @override
  State<EtaScaffold> createState() => _EtaScaffoldState();
}

class _EtaScaffoldState extends State<EtaScaffold> {
  final ValueNotifier<bool> _loading = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _loading.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PrismScaffold(
      backgroundColor: widget.backgroundColor,
      bar: ScaffoldBar(
        isCompact: false,
        listenable: _loading,
        loading: _loading,
        backgroundColor: const Color(0x00000000),
        builder: (barContext) => AppBar(
          leading: widget.leading ??
              (widget.showBack
                  ? AppBarActionButton(
                      data: IconButtonData(
                        glyph: Glyphs.chevronBack,
                        onPressed: () => Navigator.of(barContext).pop(),
                      ),
                    )
                  : null),
          title: widget.title,
          actions: widget.actions,
        ),
      ),
      body: widget.body,
    );
  }
}

/// A scrolling page built on [PrismListView] from a plain child list.
class PageList extends StatelessWidget {
  const PageList({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 36),
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return PrismListView(
      padding: padding,
      itemCount: children.length,
      itemBuilder: (context, index) => children[index],
    );
  }
}

/// A section title with an optional caption, via [ListHeader].
class Section extends StatelessWidget {
  const Section({super.key, required this.title, this.caption});

  final String title;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return ListHeader(title: title, caption: caption, padding: EdgeInsets.zero);
  }
}

/// Rows grouped on one card surface with hairline separators.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.only(left: 16),
                child: Divider(height: 1),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A tappable [ListRow] (ListRow itself has no tap handler).
class TapRow extends StatelessWidget {
  const TapRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PressRegion(
      onTap: onTap,
      child: ListRow(title: title, subtitle: subtitle, trailing: trailing),
    );
  }
}

/// A liquid-glass pane with the regular glass style.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, this.radius = 28, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      style: LiquidGlassStyle.regular(context.colorScheme),
      borderRadius: BorderRadius.circular(radius),
      child: child,
    );
  }
}
