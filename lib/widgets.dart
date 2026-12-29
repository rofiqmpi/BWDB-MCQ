import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The seven rainbow colours used on every screen.
const List<Color> rainbow = <Color>[
  Color(0xFFFF3B30),
  Color(0xFFFF9500),
  Color(0xFFFFCC00),
  Color(0xFF34C759),
  Color(0xFF00C7BE),
  Color(0xFF007AFF),
  Color(0xFFAF52DE),
];

const Color ink = Color(0xFF1E1B4B);

/// One gradient style per screen: home diagonal and result wave keep the
/// full rainbow; each subject gets its own rainbow-family subset and
/// direction — Bangla warm circular, English blue horizontal, maths
/// green swirl, general knowledge purple slanted.
enum BgKind { home, bangla, english, maths, general, result }

BgKind bgForSubject(String subject) {
  switch (subject) {
    case 'বাংলা':
      return BgKind.bangla;
    case 'English':
      return BgKind.english;
    case 'গণিত':
      return BgKind.maths;
    default:
      return BgKind.general;
  }
}

/// Identity colour per subject, drawn from the rainbow family so badges,
/// dots and highlights stay recognisable per subject on every screen.
Color subjectColor(String subject) {
  switch (subject) {
    case 'বাংলা':
      return const Color(0xFFFF3B30);
    case 'English':
      return const Color(0xFF007AFF);
    case 'গণিত':
      return const Color(0xFF34C759);
    case 'সাধারণ জ্ঞান':
      return const Color(0xFFAF52DE);
    default:
      return ink;
  }
}

/// Identity glyph per subject, used as the background texture character
/// and anywhere a one-character subject mark is needed.
String subjectGlyph(String subject) {
  switch (subject) {
    case 'বাংলা':
      return 'অ';
    case 'English':
      return 'A';
    case 'গণিত':
      return '∑';
    case 'সাধারণ জ্ঞান':
      return '★';
    default:
      return '?';
  }
}

/// The gradient for each screen kind. Exposed so the lesson screen can put
/// the gradient INSIDE its scrollable content (background scrolls together
/// with the text, per user direction 2026-12-29).
Gradient gradientFor(BgKind kind) {
  switch (kind) {
    case BgKind.home:
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: rainbow,
      );
    case BgKind.bangla:
      // Warm subset of the rainbow: red, orange, yellow, pink, purple.
      return const RadialGradient(
        center: Alignment(-0.4, -0.5),
        radius: 1.4,
        colors: <Color>[
          Color(0xFFFF3B30),
          Color(0xFFFF9500),
          Color(0xFFFFCC00),
          Color(0xFFFF2D55),
          Color(0xFFAF52DE),
        ],
      );
    case BgKind.english:
      // Cool subset: blue, teal, purple, left to right.
      return const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          Color(0xFF007AFF),
          Color(0xFF00C7BE),
          Color(0xFFAF52DE),
        ],
      );
    case BgKind.maths:
      // Green, teal and yellow swirl (first colour repeated to close it).
      return const SweepGradient(
        center: Alignment(0.2, -0.2),
        colors: <Color>[
          Color(0xFF34C759),
          Color(0xFF00C7BE),
          Color(0xFFFFCC00),
          Color(0xFF34C759),
        ],
      );
    case BgKind.general:
      // Purple, blue and orange, slanted bottom-left to top-right.
      return const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: <Color>[
          Color(0xFFAF52DE),
          Color(0xFF007AFF),
          Color(0xFFFF9500),
        ],
      );
    case BgKind.result:
      return const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: rainbow,
      );
  }
}

/// Full-screen rainbow background with the medium-light white veil (~30%),
/// a big translucent texture character, and no card boxes anywhere —
/// content floats directly on the gradient.
class RainbowBackground extends StatelessWidget {
  const RainbowBackground({
    super.key,
    required this.kind,
    required this.child,
    this.texture = '?',
    this.textureAlignment = Alignment.topRight,
  });

  final BgKind kind;
  final Widget child;
  final String texture;
  final Alignment textureAlignment;

  Gradient _gradient() => gradientFor(kind);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: _gradient()),
      child: Stack(
        children: <Widget>[
          if (kind == BgKind.result) const _WaveOverlay(),
          // Medium-light veil so the rainbow stays soft, never dark.
          const Positioned.fill(
            child: ColoredBox(color: Color(0x4DFFFFFF)),
          ),
          // Random texture design per screen (user direction
          // 2026-12-29): every screen gets its own arrangement —
          // different glyphs, places, sizes, tilts, 3D-style shadows.
          // Seeded by screen kind + main texture so a screen keeps
          // its own design instead of reshuffling on every rebuild.
          ..._textures(),
          child,
        ],
      ),
    );
  }

  List<Widget> _textures() {
    final math.Random r = math.Random(kind.index * 131 + texture.hashCode);
    // Texture glyphs follow the subject identity; home and result keep
    // the original mixed pool. The first glyph is always `texture`.
    final List<String> pool = switch (kind) {
      BgKind.bangla => const <String>['অ', 'আ', '✓'],
      BgKind.english => const <String>['A', 'a', '✓'],
      BgKind.maths => const <String>['∑', 'π', '÷', '✓'],
      BgKind.general => const <String>['★', '◎', '✓'],
      BgKind.home || BgKind.result =>
        const <String>['?', '✓', '!', '★', '✎', '➜'],
    };
    final List<Widget> out = <Widget>[];
    for (int i = 0; i < 2; i++) {
      final String glyph = i == 0 ? texture : pool[r.nextInt(pool.length)];
      final double size = i == 0 ? 380 + r.nextInt(140).toDouble() : 220 + r.nextInt(160).toDouble();
      // Max two per screen: one toward the top, one toward the
      // bottom, never overlapping in a pile.
      final Alignment align = Alignment(
        r.nextDouble() * 1.6 - 0.8,
        i == 0 ? -0.85 + r.nextDouble() * 0.3 : 0.55 + r.nextDouble() * 0.35,
      );
      final double angle = (r.nextDouble() - 0.5) * 0.9; // tilted
      final double alpha = 0.08 + r.nextDouble() * 0.08;
      out.add(
        Positioned.fill(
          child: Align(
            alignment: align,
            child: IgnorePointer(
              child: Transform.rotate(
                angle: angle,
                child: Text(
                  glyph,
                  style: TextStyle(
                    fontSize: size,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: alpha),
                    shadows: <Shadow>[
                      Shadow(
                        color: Colors.white.withValues(alpha: 0.10),
                        offset: const Offset(7, 7),
                        blurRadius: 2,
                      ),
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        offset: const Offset(-4, -4),
                        blurRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return out;
  }
}

/// Layered translucent arcs that give the result screen its wave feel.
class _WaveOverlay extends StatelessWidget {
  const _WaveOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(painter: _WavePainter()),
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < rainbow.length; i++) {
      final Paint paint = Paint()
        ..color = rainbow[i].withValues(alpha: 0.20)
        ..style = PaintingStyle.fill;
      final double baseY = size.height * (0.35 + i * 0.10);
      final Path path = Path()..moveTo(0, baseY);
      for (double x = 0; x <= size.width; x += 8) {
        final double y =
            baseY + math.sin(x / size.width * math.pi * 2 + i) * 26;
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => false;
}

BoxDecoration _glossyDecoration(double radius, {bool pressed = false}) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[
        Colors.white.withValues(alpha: 0.85),
        Colors.white.withValues(alpha: 0.35),
        Colors.white.withValues(alpha: 0.15),
      ],
      stops: const <double>[0, 0.45, 1],
    ),
    border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
    boxShadow: <BoxShadow>[
      BoxShadow(
        color: ink.withValues(alpha: 0.28),
        offset: Offset(0, pressed ? 1 : 6),
      ),
      BoxShadow(
        color: ink.withValues(alpha: 0.25),
        offset: Offset(0, pressed ? 3 : 14),
        blurRadius: pressed ? 6 : 24,
      ),
    ],
  );
}

/// Slim, fully-round, glossy 3D pill button with one centred line of text.
/// Pressing it sinks it down, like the approved web buttons.
class PillButton extends StatefulWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.fontSize = 20,
    this.verticalPadding = 19,
  });

  final String label;
  final VoidCallback onPressed;
  final double fontSize;
  final double verticalPadding;

  @override
  State<PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<PillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? 6 : 0, 0)
          ..scaleByDouble(_pressed ? 0.97 : 1.0, _pressed ? 0.97 : 1.0, 1, 1),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: 24,
          vertical: widget.verticalPadding,
        ),
        decoration: _glossyDecoration(999, pressed: _pressed),
        child: Text(
          widget.label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
      ),
    );
  }
}

/// Round glossy 3D back button with a centred chevron, on every screen
/// that has one.
class RoundBackButton extends StatefulWidget {
  const RoundBackButton({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  State<RoundBackButton> createState() => _RoundBackButtonState();
}

class _RoundBackButtonState extends State<RoundBackButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0)
          ..scaleByDouble(_pressed ? 0.92 : 1, _pressed ? 0.92 : 1, 1, 1),
        transformAlignment: Alignment.center,
        width: 46,
        height: 46,
        decoration: _glossyDecoration(999),
        child: const Icon(Icons.chevron_left, size: 30, color: ink),
      ),
    );
  }
}

/// Soft shadow that makes colourful text float on the gradient.
const List<Shadow> floatShadow = <Shadow>[
  Shadow(color: Color(0x59FFFFFF), offset: Offset(0, 1), blurRadius: 0),
];

/// Scrollable screen shell: background scrolls WITH the content
/// (repeating rainbow, translated by scroll offset), header fixed at
/// top with background = exact top slice, blending invisibly —
/// same pattern as the lesson screen (user direction 2026-12-29).
class ScrollableRainbowShell extends StatefulWidget {
  const ScrollableRainbowShell({
    super.key,
    required this.kind,
    required this.texture,
    required this.title,
    this.subtitle,
    required this.child,
  });

  final BgKind kind;
  final String texture;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  State<ScrollableRainbowShell> createState() =>
      _ScrollableRainbowShellState();
}

class _ScrollableRainbowShellState extends State<ScrollableRainbowShell> {
  double _offset = 0;

  Widget _bgLayer(double height) {
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  for (int i = 0; i < 6; i++) ...rainbow,
                ],
              ),
            ),
          ),
          const ColoredBox(color: Color(0x4DFFFFFF)),
          // Textures repeat along the whole scroll length so no
          // part of a long screen is ever blank.
          for (int i = 0; i < 6; i++)
            Align(
              alignment: Alignment(
                i.isEven ? 0.9 : -0.9,
                -0.92 + i * 0.37,
              ),
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: i.isEven ? -0.28 : 0.24,
                  child: Text(
                    i.isEven ? widget.texture : '✓',
                    style: TextStyle(
                      fontSize: 380,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ),
            ),
          Align(
            alignment: const Alignment(-0.9, 0.55),
            child: IgnorePointer(
              child: Transform.rotate(
                angle: 0.24,
                child: Text(
                  '✓',
                  style: TextStyle(
                    fontSize: 360,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0.9, -0.7),
            child: IgnorePointer(
              child: Transform.rotate(
                angle: -0.28,
                child: Text(
                  widget.texture,
                  style: TextStyle(
                    fontSize: 420,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenH = MediaQuery.sizeOf(context).height;
    final double topPad = MediaQuery.paddingOf(context).top;
    final double headerH = topPad + (widget.subtitle == null ? 76 : 104);
    return Scaffold(
      body: Stack(
        children: <Widget>[
          // Scrolling background.
          Positioned.fill(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: screenH * 3,
                child: Transform.translate(
                  offset: Offset(0, -(_offset % screenH)),
                  child: _bgLayer(screenH * 3),
                ),
              ),
            ),
          ),
          // Content (scrollable child inside).
          NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification n) {
              if (n is ScrollUpdateNotification) {
                setState(() => _offset = n.metrics.pixels);
              }
              return false;
            },
            child: Padding(
              padding: EdgeInsets.fromLTRB(22, headerH + 8, 22, 22),
              child: widget.child,
            ),
          ),
          // Fixed header, exact top slice of background.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: SizedBox(
                height: headerH,
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: screenH,
                  child: _bgLayer(screenH),
                ),
              ),
            ),
          ),
          Positioned(
            top: topPad + 14,
            left: 22,
            right: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    RoundBackButton(
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: ink,
                          shadows: floatShadow,
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.subtitle != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    widget.subtitle!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFFE600),
                      shadows: floatShadow,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
