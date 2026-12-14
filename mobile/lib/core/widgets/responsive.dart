import 'package:material_ui/material_ui.dart';

/// Layout breakpoints used across the app.
///
/// Phones stay single-column; anything wider than [medium] (small tablets and
/// desktop windows) gets multi-column content, and [wide] turns on the side
/// navigation rail. This keeps the phone design intact while letting Windows
/// laptops use the extra space.
class AppBreakpoints {
  const AppBreakpoints._();

  static const double medium = 700;
  static const double wide = 1000;
}

/// Centres page content and caps its width on desktop/laptop windows.
///
/// Wrap a screen's `Scaffold.body` (or a sliver scroll view) with this so text
/// lines, cards and forms do not stretch edge-to-edge on a 1920px monitor.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.child,
    this.maxWidth = 1240,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double maxWidth;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final bounded = width > maxWidth;
        return Align(
          alignment: alignment,
          child: SizedBox(
            width: bounded ? maxWidth : width,
            height: constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : null,
            child: child,
          ),
        );
      },
    );
  }
}

/// Responsive horizontal padding for custom scroll views/sections.
double appGutter(double width) {
  if (width >= 1440) return 48;
  if (width >= AppBreakpoints.wide) return 36;
  if (width >= AppBreakpoints.medium) return 28;
  return 20;
}

/// Column count helper for custom grids.
int adaptiveColumns(double width, {double minItemWidth = 300, int max = 3}) {
  if (width < AppBreakpoints.medium) return 1;
  return ((width - appGutter(width) * 2) / minItemWidth).floor().clamp(1, max);
}
