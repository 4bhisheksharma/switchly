import 'package:flutter/widgets.dart';

abstract final class AppMotion {
  /// Overshoots a little, like something on a spring.
  static const spring = Cubic(0.3, 1.6, 0.6, 1);

  /// How far a mechanical key takes to travel down or back up.
  static const press = Duration(milliseconds: 70);

  /// Whether the person asked their device for less movement.
  static bool isReduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);

  static Duration duration(BuildContext context, Duration duration) =>
      isReduced(context) ? Duration.zero : duration;
}
