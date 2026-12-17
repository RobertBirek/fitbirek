import 'package:flutter/widgets.dart';

/// The outer Scaffold resizes its body and removes the consumed inset.
/// Pass visibility only, so nested scaffolds don't resize a second time.
class KeyboardVisibility extends InheritedWidget {
  const KeyboardVisibility({
    super.key,
    required this.visible,
    required super.child,
  });

  final bool visible;

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<KeyboardVisibility>()
          ?.visible ??
      MediaQuery.viewInsetsOf(context).bottom > 0;

  @override
  bool updateShouldNotify(KeyboardVisibility oldWidget) =>
      visible != oldWidget.visible;
}
