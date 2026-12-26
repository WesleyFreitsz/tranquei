import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'materials.dart';
import 'theme.dart';

class Wall extends StatelessWidget {
  const Wall({
    super.key,
    required this.child,
    this.light = const Rect.fromLTWH(.3, .42, .62, .34),
    this.strength = 1,
    this.cat = false,
    this.fullBleed = false,
  });

  final Widget child;
  final bool fullBleed;
  final Rect light;
  final double strength;
  final bool cat;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          ),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: _WallPainter(
                  Palette.of(context),
                  light,
                  strength,
                  cat,
                ),
              ),
            ),
            SafeArea(
              top: !fullBleed,
              bottom: !fullBleed,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WallPainter extends CustomPainter {
  const _WallPainter(this.palette, this.light, this.strength, this.cat);

  final Palette palette;
  final Rect light;
  final double strength;
  final bool cat;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.wallTop, palette.wallBottom],
        ).createShader(rect),
    );
    final random = math.Random(7);
    final fleck = Paint();
    for (var i = 0; i < size.width * size.height / 900; i++) {
      fleck.color = (random.nextBool() ? Colors.white : palette.shadow)
          .withValues(alpha: .02 + random.nextDouble() * .05);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            random.nextDouble() * size.width,
            random.nextDouble() * size.height,
          ),
          width: 2 + random.nextDouble() * 16,
          height: 1 + random.nextDouble() * 3,
        ),
        fleck,
      );
    }
    if (strength == 0) return;
    paintWindowLight(
      canvas,
      Rect.fromLTWH(
        light.left * size.width,
        light.top * size.height,
        light.width * size.width,
        light.height * size.height,
      ),
      palette,
      strength: strength,
      cat: cat,
    );
  }

  @override
  bool shouldRepaint(_WallPainter old) =>
      old.palette != palette ||
      old.light != light ||
      old.strength != strength ||
      old.cat != cat;
}

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        ?trailing,
      ],
    ),
  );
}

Route<T> pageRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 320),
  reverseTransitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (context, animation, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final eased = CurvedAnimation(parent: animation, curve: settle);
    return FadeTransition(
      opacity: eased,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .04),
          end: Offset.zero,
        ).animate(eased),
        child: child,
      ),
    );
  },
);
