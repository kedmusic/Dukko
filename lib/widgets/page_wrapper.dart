import 'package:material_ui/material_ui.dart';

/// A shared page wrapper that wraps screen content in a [SafeArea]
/// to ensure bottom system navigation bar (gesture or 3-button navigation)
/// never hides or overlaps screen content.
class PageWrapper extends StatelessWidget {
  const PageWrapper({
    super.key,
    required this.child,
    this.padding,
    this.includeSafeArea = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool includeSafeArea;

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    if (includeSafeArea) {
      content = SafeArea(
        top: false, // Top inset is handled by Scaffold / AppBar
        bottom: true,
        left: true,
        right: true,
        child: content,
      );
    }
    return content;
  }
}
