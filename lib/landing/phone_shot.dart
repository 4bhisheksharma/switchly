import 'package:flutter/widgets.dart';

import '../core/ui/stamp_colors.dart';

/// A screenshot of the app in a plain phone body. The files are in `web/shots/`, not in the
/// pubspec, so they never end up in the Android app.
class PhoneShot extends StatelessWidget {
  const PhoneShot({super.key, required this.shot, required this.label, required this.width});

  final String shot;

  /// What the screen shows, for screen readers.
  final String label;
  final double width;

  static ImageProvider image(String shot) => NetworkImage('shots/$shot.webp');

  static const double _aspect = 1080 / 2410;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    final bezel = width * 0.028;
    final radius = width * 0.12;
    return Container(
      width: width,
      padding: EdgeInsets.all(bezel),
      decoration: BoxDecoration(
        color: c.soot,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: c.keyEdge, width: 1),
        boxShadow: const [
          BoxShadow(color: Color(0x3316191D), offset: Offset(0, 14), blurRadius: 28),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - bezel),
        child: AspectRatio(
          aspectRatio: _aspect,
          child: ColoredBox(
            color: c.field,
            child: Image(
              image: image(shot),
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
              semanticLabel: label,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
