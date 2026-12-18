// Shared pieces for the showcase screens: drawn artwork (so the examples
// need no image files), a theme, and a few small widgets.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion_kit/motion_kit.dart';

/// A quiet monochrome theme. Pass the app's font family if it has one.
ThemeData showcaseTheme({
  Brightness brightness = Brightness.light,
  String? fontFamily,
}) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Colors.black,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        surface: dark ? const Color(0xFF0B0B0C) : const Color(0xFFF6F5F2),
        onSurface: dark ? const Color(0xFFF4F4F5) : const Color(0xFF111113),
        surfaceContainerHighest: dark
            ? const Color(0xFF1C1C1F)
            : const Color(0xFFE9E7E2),
        onSurfaceVariant: dark
            ? const Color(0xFF9B9BA3)
            : const Color(0xFF6E6E76),
        primary: dark ? const Color(0xFFF4F4F5) : const Color(0xFF111113),
        onPrimary: dark ? const Color(0xFF111113) : Colors.white,
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: fontFamily,
    splashFactory: NoSplash.splashFactory,
  );
}

/// The surface cards sit on: one step lighter than the page.
Color cardColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF161618)
    : Colors.white;

extension ShowcaseText on BuildContext {
  // From the theme, not the nearest DefaultTextStyle: a screen's own build
  // context sits above its Scaffold, where no text style is set yet.
  TextStyle get _base => Theme.of(this).textTheme.bodyMedium!;

  TextStyle get display => _base.copyWith(
    fontSize: 32,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -1,
    color: mc.foreground,
  );
  TextStyle get heading => _base.copyWith(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: mc.foreground,
  );
  TextStyle get body => _base.copyWith(
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: mc.foreground,
  );
  TextStyle get caption => _base.copyWith(
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: mc.mutedForeground,
  );
  TextStyle get figures =>
      _base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

/// A round button for bars and corners.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.label,
    this.size = 42,
    this.filled = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String label;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Pressable(
      scale: 0.88,
      haptic: true,
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? c.primary : cardColor(context),
          border: filled
              ? null
              : Border.all(color: c.foreground.withValues(alpha: 0.06)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: IconTheme(
          data: IconThemeData(
            color: filled ? c.onPrimary : c.foreground,
            size: size * 0.48,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A back button that fits the showcase.
class BackRound extends StatelessWidget {
  const BackRound({super.key});
  @override
  Widget build(BuildContext context) => RoundButton(
    label: 'Back',
    onTap: () => Navigator.maybePop(context),
    child: const Icon(Icons.arrow_back_rounded),
  );
}

/// A white card with a soft shadow.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
  });
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: cardColor(context),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: child,
  );
}

const _palettes = [
  [
    Color(0xFFF2E8D5),
    Color(0xFFE4572E),
    Color(0xFF17307A),
    Color(0xFFF2B33D),
    Color(0xFF1B1B1E),
  ],
  [
    Color(0xFF16233F),
    Color(0xFFF4C95D),
    Color(0xFFE8684A),
    Color(0xFFEDE6D6),
    Color(0xFF6FB6A8),
  ],
  [
    Color(0xFFE9E1F2),
    Color(0xFF5B3FD6),
    Color(0xFFF0759A),
    Color(0xFF1D1736),
    Color(0xFFF7C948),
  ],
  [
    Color(0xFFDDEBE3),
    Color(0xFF1F6F5C),
    Color(0xFFF08A4B),
    Color(0xFF12332B),
    Color(0xFFF6D9A0),
  ],
  [
    Color(0xFFF6DCD3),
    Color(0xFFC8402F),
    Color(0xFF2B2B33),
    Color(0xFFF2A65A),
    Color(0xFF3D6FB0),
  ],
  [
    Color(0xFF101014),
    Color(0xFFEDEDED),
    Color(0xFFFF5A36),
    Color(0xFF7C7C86),
    Color(0xFF3A3A44),
  ],
];

/// A geometric poster drawn from a number: the same number always gives
/// the same picture. Stands in for album covers and prints.
class PosterArt extends StatelessWidget {
  const PosterArt(this.seed, {super.key, this.radius = 0, this.cells = 3});
  final int seed;
  final double radius;
  final int cells;

  static Color tone(int seed) => _palettes[seed % _palettes.length][1];

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _PosterPainter(seed, cells),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class _PosterPainter extends CustomPainter {
  _PosterPainter(this.seed, this.cells);
  final int seed, cells;

  @override
  void paint(Canvas canvas, Size size) {
    final p = _palettes[seed % _palettes.length];
    final rnd = math.Random(seed * 7919 + 13);
    canvas.drawRect(Offset.zero & size, Paint()..color = p[0]);
    final cw = size.width / cells;
    final rows = (size.height / cw).ceil();
    final top = (size.height - rows * cw) / 2;
    for (var r = 0; r < rows; r++) {
      for (var col = 0; col < cells; col++) {
        final cell = Rect.fromLTWH(col * cw, top + r * cw, cw, cw);
        final a = Paint()..color = p[1 + rnd.nextInt(4)];
        final b = Paint()..color = p[1 + rnd.nextInt(4)];
        canvas
          ..save()
          ..clipRect(cell);
        switch (rnd.nextInt(7)) {
          case 0: // a full disc
            canvas.drawCircle(cell.center, cw * 0.42, a);
          case 1: // a quarter, from one corner
            final corner = [
              cell.topLeft,
              cell.topRight,
              cell.bottomLeft,
              cell.bottomRight,
            ][rnd.nextInt(4)];
            canvas.drawCircle(corner, cw, a);
          case 2: // two halves facing each other
            canvas.drawCircle(cell.centerLeft, cw / 2, a);
            canvas.drawCircle(cell.centerRight, cw / 2, b);
          case 3: // a block with a hole
            canvas.drawRect(cell, a);
            canvas.drawCircle(cell.center, cw * 0.24, Paint()..color = p[0]);
          case 4: // stripes
            for (var i = 0; i < 4; i++) {
              canvas.drawRect(
                Rect.fromLTWH(
                  cell.left,
                  cell.top + cw * (i * 0.25 + 0.04),
                  cw,
                  cw * 0.12,
                ),
                a,
              );
            }
          case 5: // rings
            canvas.drawCircle(cell.bottomRight, cw, a);
            canvas.drawCircle(
              cell.bottomRight,
              cw * 0.66,
              Paint()..color = p[0],
            );
            canvas.drawCircle(cell.bottomRight, cw * 0.33, b);
          default: // a diagonal half
            canvas.drawPath(
              Path()..addPolygon([
                cell.topLeft,
                cell.topRight,
                cell.bottomLeft,
              ], true),
              a,
            );
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_PosterPainter old) =>
      old.seed != seed || old.cells != cells;
}

const _skies = [
  // sky top, sky bottom, sun, far hill, mid hill, near hill
  [
    Color(0xFF2B1B4E),
    Color(0xFFF28C5B),
    Color(0xFFFFE0A3),
    Color(0xFF7A4B7C),
    Color(0xFF4B2E63),
    Color(0xFF24173B),
  ],
  [
    Color(0xFFBFE3E0),
    Color(0xFFFCE7C8),
    Color(0xFFFFFFFF),
    Color(0xFF8DBFB3),
    Color(0xFF4E9488),
    Color(0xFF1F5C57),
  ],
  [
    Color(0xFFF7C9A3),
    Color(0xFFF6E7C1),
    Color(0xFFE4572E),
    Color(0xFFD9925A),
    Color(0xFFB5603A),
    Color(0xFF6E2F22),
  ],
  [
    Color(0xFF0E1B3D),
    Color(0xFF3B5BA5),
    Color(0xFFF3F1E7),
    Color(0xFF2A4480),
    Color(0xFF1A2D5C),
    Color(0xFF0B1530),
  ],
  [
    Color(0xFFCFE6F5),
    Color(0xFFF4F1E4),
    Color(0xFFF7B84B),
    Color(0xFF9CC29A),
    Color(0xFF5F9C6B),
    Color(0xFF2C5E3F),
  ],
];

/// A small landscape: a sky, a sun and three lines of hills. [sunShift]
/// moves the sun sideways, for a little depth as a card is dragged.
class LandscapeArt extends StatelessWidget {
  const LandscapeArt(
    this.seed, {
    super.key,
    this.radius = 0,
    this.sunShift = 0,
  });
  final int seed;
  final double radius;
  final double sunShift;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: CustomPaint(
      painter: _LandscapePainter(seed, sunShift),
      child: const SizedBox.expand(),
    ),
  );
}

class _LandscapePainter extends CustomPainter {
  _LandscapePainter(this.seed, this.sunShift);
  final int seed;
  final double sunShift;

  @override
  void paint(Canvas canvas, Size size) {
    final p = _skies[seed % _skies.length];
    final rnd = math.Random(seed * 131 + 7);
    final w = size.width, h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p[0], p[1]],
        ).createShader(Offset.zero & size),
    );
    final sun = Offset(w * (0.3 + rnd.nextDouble() * 0.4) + sunShift, h * 0.36);
    canvas.drawCircle(
      sun,
      w * 0.3,
      Paint()..color = p[2].withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      sun,
      w * 0.2,
      Paint()..color = p[2].withValues(alpha: 0.18),
    );
    canvas.drawCircle(sun, w * 0.11, Paint()..color = p[2]);
    for (var layer = 0; layer < 3; layer++) {
      final base = h * (0.52 + layer * 0.13);
      final amp = h * (0.07 - layer * 0.012);
      final f1 = 1.2 + rnd.nextDouble() * 1.4, f2 = 2.6 + rnd.nextDouble() * 2;
      final ph1 = rnd.nextDouble() * 6, ph2 = rnd.nextDouble() * 6;
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += 4) {
        final u = x / w * math.pi * 2;
        path.lineTo(
          x,
          base +
              math.sin(u * f1 + ph1) * amp +
              math.sin(u * f2 + ph2) * amp * 0.4,
        );
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, Paint()..color = p[3 + layer]);
    }
  }

  @override
  bool shouldRepaint(_LandscapePainter old) =>
      old.seed != seed || old.sunShift != sunShift;
}

/// Initials in a circle.
class Avatar extends StatelessWidget {
  const Avatar(this.initials, {super.key, this.size = 44, this.color});
  final String initials;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color ?? context.mc.muted,
    ),
    child: Text(
      initials,
      style: context.body.copyWith(
        fontSize: size * 0.36,
        fontWeight: FontWeight.w700,
        color: color == null ? context.mc.foreground : Colors.white,
      ),
    ),
  );
}

String money(int cents) {
  final neg = cents < 0;
  final v = cents.abs();
  final whole = (v ~/ 100).toString();
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  return '${neg ? '-' : ''}\$$b.${(v % 100).toString().padLeft(2, '0')}';
}
