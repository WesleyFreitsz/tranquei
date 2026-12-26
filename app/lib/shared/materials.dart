import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart';

const _brassLight = Color(0xFFFFF0BF);
const _brass = Color(0xFFE0B157);
const _brassDark = Color(0xFF8A5A19);

const keySpring = SpringDescription(mass: 1, stiffness: 240, damping: 19);

Paint brassPaint(Rect rect) => Paint()
  ..shader = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      _brassLight,
      _brass,
      Color(0xFFB27F2B),
      Color(0xFFF1CE80),
      _brassDark,
    ],
    stops: [0, .28, .56, .78, 1],
  ).createShader(rect);

void castShadow(Canvas canvas, Path path, double height, Palette palette) =>
    canvas.drawPath(
      path.shift(Offset(height * .55, height)),
      Paint()
        ..color = palette.shadow.withValues(alpha: .42)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, height * .7),
    );

void bevel(
  Canvas canvas,
  RRect shape, {
  double width = 1.5,
  double strength = .6,
  bool sunken = false,
}) {
  final lit = const Color(
    0xFFFFFFFF,
  ).withValues(alpha: sunken ? strength * .35 : strength);
  final dark = const Color(0xFF000000).withValues(alpha: strength * .7);
  canvas.drawRRect(
    shape.deflate(width / 2),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: sunken
            ? [dark, const Color(0x00000000), lit]
            : [lit, const Color(0x00FFFFFF), dark],
      ).createShader(shape.outerRect),
  );
}

void paintWood(
  Canvas canvas,
  RRect shape,
  Palette palette, {
  int seed = 1,
  bool upright = false,
}) {
  final rect = shape.outerRect;
  final random = math.Random(seed);
  canvas
    ..save()
    ..clipRRect(shape)
    ..drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.woodLight, palette.wood, palette.woodDark],
          stops: const [0, .55, 1],
        ).createShader(rect),
    )
    ..translate(upright ? rect.right : rect.left, rect.top);
  if (upright) canvas.rotate(math.pi / 2);
  final length = upright ? rect.height : rect.width;
  final breadth = upright ? rect.width : rect.height;
  for (var y = 0.0; y < breadth; y += 1.5 + random.nextDouble() * 5) {
    final sway = random.nextDouble() * 10 - 5;
    final tone = random.nextDouble() < .6
        ? palette.woodDark
        : palette.woodLight;
    canvas.drawPath(
      Path()
        ..moveTo(-4, y)
        ..cubicTo(
          length * .3,
          y + sway,
          length * .65,
          y - sway,
          length + 4,
          y + sway * .4,
        ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .5 + random.nextDouble() * 1.6
        ..color = tone.withValues(alpha: .1 + random.nextDouble() * .25),
    );
  }
  canvas.restore();
}

void paintBeam(
  Canvas canvas,
  Rect rect,
  Palette palette, {
  int seed = 1,
  double radius = 3,
  double lift = 6,
}) {
  final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
  if (lift > 0) castShadow(canvas, Path()..addRRect(shape), lift, palette);
  paintWood(
    canvas,
    shape,
    palette,
    seed: seed,
    upright: rect.height > rect.width,
  );
  bevel(canvas, shape, strength: .35);
}

void paintScrew(Canvas canvas, Offset center, double radius, double angle) {
  final rect = Rect.fromCircle(center: center, radius: radius);
  canvas
    ..drawCircle(
      center + Offset(radius * .2, radius * .35),
      radius,
      Paint()..color = const Color(0x55000000),
    )
    ..drawCircle(center, radius, brassPaint(rect))
    ..drawLine(
      center + Offset.fromDirection(angle, radius * .7),
      center - Offset.fromDirection(angle, radius * .7),
      Paint()
        ..color = _brassDark
        ..strokeWidth = radius * .3,
    );
}

void paintLamp(
  Canvas canvas,
  Offset center,
  Palette palette, {
  required bool lit,
}) {
  if (lit) {
    canvas.drawCircle(
      center,
      8,
      Paint()
        ..color = palette.sun.withValues(alpha: .75)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }
  canvas
    ..drawCircle(
      center,
      4.5,
      Paint()..color = lit ? const Color(0xFFE08600) : const Color(0x00000000),
    )
    ..drawCircle(
      center,
      4.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = lit ? const Color(0xFFFFE2A0) : palette.inkSoft,
    );
}

Path keyPath(Rect box) {
  Offset at(double x, double y) =>
      Offset(box.left + box.width * x, box.top + box.height * y);
  final unit = box.width;
  Path circle(double x, double y, double radius) =>
      Path()..addOval(Rect.fromCircle(center: at(x, y), radius: unit * radius));
  Path bar(
    double left,
    double top,
    double right,
    double bottom,
    double round,
  ) => Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromPoints(at(left, top), at(right, bottom)),
        Radius.circular(unit * round),
      ),
    );
  final solid = [
    circle(.27, .19, .26),
    circle(.73, .19, .26),
    circle(.5, .12, .26),
    circle(.5, .25, .24),
    bar(.33, .36, .67, .41, .06),
    bar(.41, .33, .59, 1, .08),
    bar(.5, .74, .9, .81, .03),
    bar(.5, .86, .8, .94, .03),
  ].reduce((a, b) => Path.combine(PathOperation.union, a, b));
  return Path.combine(PathOperation.difference, solid, circle(.5, .13, .13));
}

void paintKey(Canvas canvas, Rect box, Palette palette, {double lift = 7}) {
  final path = keyPath(box);
  castShadow(canvas, path, lift, palette);
  canvas
    ..drawPath(
      path.shift(Offset(box.width * .03, box.width * .05)),
      Paint()..color = _brassDark,
    )
    ..drawPath(path, brassPaint(box))
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _brassLight.withValues(alpha: .7),
    )
    ..drawLine(
      Offset(box.left + box.width * .47, box.top + box.height * .44),
      Offset(box.left + box.width * .47, box.top + box.height * .94),
      Paint()
        ..strokeWidth = box.width * .035
        ..color = _brassDark.withValues(alpha: .55),
    );
}

void paintWindowLight(
  Canvas canvas,
  Rect patch,
  Palette palette, {
  double strength = 1,
  bool cat = false,
}) {
  final light = palette.sun.withValues(alpha: palette.sunStrength * strength);
  final glow = Paint()
    ..color = light
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
  final gap = patch.width * .05;
  final paneWidth = (patch.width - gap) / 2;
  final paneHeight = (patch.height - gap) / 2;
  canvas
    ..save()
    ..translate(patch.left, patch.top)
    ..transform(Matrix4.skewY(.22).storage)
    ..saveLayer(null, Paint())
    ..drawRect(
      (Offset.zero & patch.size).inflate(patch.width * .12),
      Paint()
        ..color = light.withValues(alpha: light.a * .35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, patch.width * .12),
    );
  for (final x in [0.0, paneWidth + gap]) {
    for (final y in [0.0, paneHeight + gap]) {
      canvas.drawRect(Rect.fromLTWH(x, y, paneWidth, paneHeight), glow);
    }
  }
  if (cat) {
    final height = patch.height * .62;
    canvas.translate(patch.width * .46, patch.height - height);
    canvas.scale(height / 120);
    final shadow = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = const Color(0xD9000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6);
    canvas
      ..drawPath(catBody(), shadow)
      ..drawPath(
        catTail(),
        shadow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );
  }
  canvas
    ..restore()
    ..restore();
}

Path catBody() => Path()
  ..moveTo(28, 118)
  ..cubicTo(14, 100, 20, 72, 35, 58)
  ..cubicTo(24, 52, 20, 42, 22, 31)
  ..quadraticBezierTo(19, 18, 21, 7)
  ..quadraticBezierTo(31, 11, 38, 19)
  ..quadraticBezierTo(50, 15, 62, 19)
  ..quadraticBezierTo(69, 11, 79, 7)
  ..quadraticBezierTo(81, 18, 78, 31)
  ..cubicTo(80, 42, 76, 52, 65, 58)
  ..cubicTo(80, 72, 86, 100, 72, 118)
  ..close();

Path catTail() => Path()
  ..moveTo(70, 113)
  ..cubicTo(94, 118, 106, 98, 94, 84);

void paintLabel(
  Canvas canvas,
  String text,
  Offset center,
  double maxWidth,
  TextStyle style,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    maxLines: 2,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  painter
    ..paint(canvas, center - Offset(painter.width / 2, painter.height / 2))
    ..dispose();
}

void springTo(
  AnimationController controller,
  double target, {
  required bool still,
  double velocity = 0,
  SpringDescription spring = keySpring,
}) {
  if (still) {
    controller.value = target;
    return;
  }
  controller.animateWith(
    SpringSimulation(spring, controller.value, target, velocity),
  );
}
