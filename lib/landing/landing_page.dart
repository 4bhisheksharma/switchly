// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../core/app/theme.dart';
import '../core/config/app_config.dart';
import '../core/ui/app_motion.dart';
import '../core/ui/entrance.dart';
import '../core/ui/pressable.dart';
import '../core/ui/stamp_colors.dart';
import '../core/widgets/push_key.dart';
import '../core/widgets/rocker_switch.dart';
import '../core/widgets/select_chip.dart';
import '../core/widgets/status_pill.dart';
import '../core/widgets/tile_icon.dart';
import 'landing_content.dart';
import 'open_url.dart';
import 'phone_shot.dart';

/// Wide enough for two columns.
const double _wide = 880;
const double _maxWidth = 1080;

class LandingPage extends StatelessWidget {
  const LandingPage({super.key, required this.isLight, required this.onLightChanged});

  final bool isLight;
  final ValueChanged<bool> onLightChanged;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= _wide;
                  final gap = SizedBox(height: wide ? 112 : 72);
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(isLight: isLight, onLightChanged: onLightChanged),
                        SizedBox(height: wide ? 48 : 28),
                        _Hero(wide: wide),
                        gap,
                        _Tools(wide: wide),
                        gap,
                        const _Tiles(),
                        gap,
                        _ClosedTesting(wide: wide),
                        const SizedBox(height: 56),
                        const _Footer(),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

TextStyle _title(BuildContext context, double size) => TextStyle(
  fontFamily: AppFonts.sign,
  fontSize: size,
  height: 1.12,
  color: StampColors.of(context).ink,
);

/// Larger than in the app, for reading at a desk.
TextStyle _body(BuildContext context, {double size = 15}) => TextStyle(
  fontFamily: AppFonts.body,
  fontSize: size,
  height: 1.55,
  color: StampColors.of(context).muted,
);

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.size = 28, this.level = 2});

  final String text;
  final double size;
  final int level;

  @override
  Widget build(BuildContext context) => Semantics(
    headingLevel: level,
    child: Text(text, style: _title(context, size)),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.isLight, required this.onLightChanged});

  final bool isLight;
  final ValueChanged<bool> onLightChanged;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    return SizedBox(
      height: 72,
      child: Row(
        children: [
          Image.asset('assets/logo/logo_mark.png', height: 28, color: c.ink, excludeFromSemantics: true),
          const SizedBox(width: 11),
          Expanded(
            child: Text('Switchly', maxLines: 1, style: _title(context, 21)),
          ),
          ExcludeSemantics(
            child: Icon(
              isLight ? Symbols.light_mode_rounded : Symbols.dark_mode_rounded,
              size: 20,
              color: c.muted,
            ),
          ),
          Rocker(value: isLight, onChanged: onLightChanged, label: 'Light theme'),
        ],
      ),
    );
  }
}

class _ApplyKey extends StatelessWidget {
  const _ApplyKey();

  @override
  Widget build(BuildContext context) => PushKey(
    primary: true,
    height: 52,
    radius: 9,
    onPressed: () => openUrl(AppConfig.closedTestingUrl),
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 22),
      child: Text('Apply to join', style: TextStyle(fontSize: 15)),
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StatusPill('Now in closed testing', highlighted: true),
        const SizedBox(height: 20),
        _Heading('Every switch your phone forgot.', size: wide ? 50 : 34, level: 1),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Text(
            'Switchly adds ${allTiles.length} tiles to Android Quick Settings: your payment QR, '
            'the data left in your pack, the Nepali date and more. Swipe down, tap, done.',
            style: _body(context, size: wide ? 16 : 15),
          ),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final key in [
              const _ApplyKey(),
              PushKey(
                height: 52,
                radius: 9,
                onPressed: () => openUrl(AppConfig.githubRepoUrl),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 22),
                  child: Text('View source', style: TextStyle(fontSize: 15)),
                ),
              ),
            ])
              // A key fills the room it gets, which is right on a phone but not at a desk.
              wide ? IntrinsicWidth(child: key) : key,
          ],
        ),
        const SizedBox(height: 20),
        Text('Open source, for Android 10 and newer.', style: _body(context, size: 13)),
      ],
    );
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [words, const SizedBox(height: 48), const Center(child: _HeroPhones(width: 178))],
      );
    }
    return Row(
      children: [
        Expanded(child: words),
        const SizedBox(width: 48),
        const _HeroPhones(width: 238),
      ],
    );
  }
}

/// The app, with the Quick Settings it fills in front of it.
class _HeroPhones extends StatelessWidget {
  const _HeroPhones({required this.width});

  /// Of one phone.
  final double width;

  @override
  Widget build(BuildContext context) {
    final drop = width * 0.22;
    return Entrance(
      duration: const Duration(milliseconds: 520),
      from: const Offset(0, 28),
      curve: Curves.easeOutCubic,
      child: SizedBox(
        width: width * 1.62,
        child: Stack(
          children: [
            PhoneShot(shot: 'home', label: "Switchly's home screen", width: width),
            Padding(
              padding: EdgeInsets.only(left: width * 0.62, top: drop),
              child: PhoneShot(
                shot: 'quick_settings',
                label: 'Android Quick Settings filled with Switchly tiles',
                width: width,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tool at a time, with its real screen beside it.
class _Tools extends StatefulWidget {
  const _Tools({required this.wide});

  final bool wide;

  @override
  State<_Tools> createState() => _ToolsState();
}

class _ToolsState extends State<_Tools> {
  var _index = 0;
  var _hasPreloaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasPreloaded) return;
    _hasPreloaded = true;
    // So that choosing a tool never shows an empty screen first.
    for (final tool in highlights) {
      precacheImage(PhoneShot.image(tool.shot), context, onError: (_, _) {});
    }
  }

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final tool = highlights[_index];
    final phone = AnimatedSwitcher(
      duration: AppMotion.duration(context, const Duration(milliseconds: 220)),
      child: PhoneShot(
        key: ValueKey(tool.shot),
        shot: tool.shot,
        label: '${tool.name} screen in Switchly',
        width: widget.wide ? 270 : 232,
      ),
    );
    const heading = _Heading('Small jobs, one tap away.');

    if (widget.wide) {
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                const SizedBox(height: 24),
                Card(
                  child: Column(
                    children: [
                      for (final (i, tool) in highlights.indexed) ...[
                        if (i > 0) const Divider(),
                        _ToolRow(tool: tool, selected: i == _index, onTap: () => _select(i)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 400, child: Center(child: phone)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading,
        const SizedBox(height: 20),
        Wrap(
          spacing: 6,
          runSpacing: 8,
          children: [
            for (final (i, tool) in highlights.indexed)
              SelectChip(label: tool.name, selected: i == _index, onTap: () => _select(i)),
          ],
        ),
        const SizedBox(height: 18),
        // Every text is laid out, so the phone below stays put whichever one is showing.
        Stack(
          children: [
            for (final (i, tool) in highlights.indexed)
              Visibility(
                visible: i == _index,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Text(tool.text, style: _body(context)),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Center(child: phone),
      ],
    );
  }
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({required this.tool, required this.selected, required this.onTap});

  final Highlight tool;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    return Pressable(
      onPressed: onTap,
      builder: (context, state) => Semantics(
        button: true,
        selected: selected,
        child: ColoredBox(
          color: state.isFocused || state.isHeld ? c.field : c.surface,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            child: Row(
              children: [
                TileIcon(tool.icon, active: selected, size: 44),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tool.name,
                        style: _body(context).copyWith(color: c.ink, fontWeight: FontWeight.w700),
                      ),
                      Text(tool.text, style: _body(context, size: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles();

  static const double _minWidth = 158;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading('All ${allTiles.length} tiles.'),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Text(
            'Add the ones you want and leave the rest. Switchly asks for a permission only when a '
            'tool needs it.',
            style: _body(context),
          ),
        ),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = (constraints.maxWidth / _minWidth).floor().clamp(1, 5);
            final width = (constraints.maxWidth / columns).floorToDouble();
            return Wrap(
              runSpacing: 18,
              children: [
                for (final tile in allTiles)
                  SizedBox(
                    width: width,
                    child: Row(
                      children: [
                        ExcludeSemantics(child: TileIcon(tile.icon, size: 40)),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Text(
                              tile.name,
                              style: _body(context, size: 13).copyWith(color: c.ink, height: 1.3),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ClosedTesting extends StatelessWidget {
  const _ClosedTesting({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StatusPill('Closed testing', highlighted: true),
        const SizedBox(height: 16),
        const _Heading('Want to try it early?'),
        const SizedBox(height: 10),
        Text(
          'Switchly is not public on Google Play yet. Apply to become a tester and you can install '
          'it from Play before everyone else.',
          style: _body(context),
        ),
      ],
    );
    return Container(
      padding: EdgeInsets.all(wide ? 40 : 24),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.tomato.withValues(alpha: 0.55), width: 1.2),
      ),
      child: wide
          ? Row(children: [Expanded(child: words), const SizedBox(width: 48), const _ApplyKey()])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [words, const SizedBox(height: 24), const _ApplyKey()],
            ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final c = StampColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 24,
        runSpacing: 8,
        children: [
          Text('© 2026 Abhishek Sharma', style: _body(context, size: 13)),
          Wrap(
            children: [
              for (final (label, url) in const [
                ('GitHub', AppConfig.githubRepoUrl),
                ('Privacy', AppConfig.privacyPolicyUrl),
                ('GPL-3.0 licence', AppConfig.licenseUrl),
                ('Part of Use This Web', AppConfig.useThisWebUrl),
              ])
                TextButton(
                  onPressed: () => openUrl(url),
                  style: TextButton.styleFrom(foregroundColor: c.muted),
                  child: Text(label, style: const TextStyle(fontSize: 13)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
