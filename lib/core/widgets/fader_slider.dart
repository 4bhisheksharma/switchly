// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../sound/sfx.dart';

/// A [Slider], drawn as a fader by the theme, that clicks as it passes its notches, rising in
/// pitch towards the top, like the faders on QR Stamp.
class FaderSlider extends StatefulWidget {
  const FaderSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
  });

  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final ValueChanged<double>? onChanged;

  @override
  State<FaderSlider> createState() => _FaderSliderState();
}

class _FaderSliderState extends State<FaderSlider> {
  final _clicker = NotchClicker();

  @override
  Widget build(BuildContext context) {
    final onChanged = widget.onChanged;
    final span = widget.max - widget.min;
    return Slider(
      value: widget.value,
      min: widget.min,
      max: widget.max,
      divisions: widget.divisions,
      label: widget.label,
      onChanged: onChanged == null
          ? null
          : (value) {
              if (span > 0) _clicker.moveTo((value - widget.min) / span);
              onChanged(value);
            },
    );
  }
}
