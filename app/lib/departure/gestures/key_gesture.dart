import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../shared/materials.dart';
import '../../shared/theme.dart';

class KeyGesture extends StatefulWidget {
  const KeyGesture({super.key, required this.done, required this.onDone});

  final bool done;
  final VoidCallback onDone;

  @override
  State<KeyGesture> createState() => _KeyGestureState();
}

class _KeyGestureState extends State<KeyGesture>
    with SingleTickerProviderStateMixin {
  late final _turn = AnimationController.unbounded(
    vsync: this,
    value: widget.done ? 1 : 0,
  );
  double _grip = 0;
  bool _locked = false;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(KeyGesture old) {
    super.didUpdateWidget(old);
    if (old.done != widget.done) {
      _locked = widget.done;
      springTo(_turn, widget.done ? 1 : 0, still: _still);
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  double _angle(Offset point) =>
      (point - _lockCenter(context.size ?? Size.zero)).direction;

  void _turnKey(DragUpdateDetails details) {
    if (_locked) return;
    final angle = _angle(details.localPosition);
    final delta = (angle - _grip + math.pi) % (2 * math.pi) - math.pi;
    _grip = angle;
    final next = (_turn.value + delta / math.pi).clamp(-.05, 1.0);
    if (_turn.value < .5 && next >= .5) HapticFeedback.selectionClick();
    _turn.value = next;
    if (next < .9) return;
    _locked = true;
    HapticFeedback.heavyImpact();
    springTo(_turn, 1, still: _still);
    widget.onDone();
  }

  void _release() {
    if (!_locked) springTo(_turn, 0, still: _still);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    dragStartBehavior: DragStartBehavior.down,
    onPanStart: (details) {
      _turn.stop();
      _grip = _angle(details.localPosition);
    },
    onPanUpdate: _turnKey,
    onPanEnd: (_) => _release(),
    onPanCancel: _release,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _DoorPainter(Palette.of(context))),
        ),
        CustomPaint(painter: _LockPainter(_turn, Palette.of(context))),
      ],
    ),
  );
}

Rect _doorRect(Size size) =>
    Rect.fromLTWH(-24, 8, size.width * .84 + 24, size.height + 40);

Offset _lockCenter(Size size) =>
    Offset(_doorRect(size).right - 104, size.height * .5);

const _gap = 14.0;

class _DoorPainter extends CustomPainter {
  const _DoorPainter(this.palette);

  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final door = _doorRect(size);
    final frame = Rect.fromLTRB(
      door.right + _gap,
      -10,
      size.width + 20,
      size.height + 40,
    );
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(
        Rect.fromLTRB(door.right - 6, 0, frame.left + 6, size.height),
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(palette.sun, palette.shadow, .5)!,
              Color.lerp(palette.sun, const Color(0xFFFFFFFF), .35)!,
              Color.lerp(palette.sun, palette.shadow, .35)!,
            ],
          ).createShader(Rect.fromLTRB(door.right, 0, frame.left, 1)),
      );
    paintBeam(canvas, frame, palette, seed: 11, lift: 0);
    paintBeam(canvas, door, palette, seed: 4, radius: 2, lift: 4);
    for (final (top, bottom) in [(.08, .42), (.58, .98)]) {
      final panel = Rect.fromLTRB(
        18,
        size.height * top,
        door.right - 178,
        size.height * bottom,
      );
      if (panel.width < 40) continue;
      final shape = RRect.fromRectAndRadius(panel, const Radius.circular(3));
      paintWood(canvas, shape, palette, seed: 6, upright: true);
      canvas.drawRRect(
        shape,
        Paint()..color = palette.shadow.withValues(alpha: .14),
      );
      bevel(canvas, shape, width: 5, sunken: true, strength: .4);
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.sun.withValues(alpha: palette.sunStrength * .45),
            palette.sun.withValues(alpha: 0),
            palette.shadow.withValues(alpha: .25),
          ],
          stops: const [0, .45, 1],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_DoorPainter old) => old.palette != palette;
}

class _LockPainter extends CustomPainter {
  _LockPainter(this.turn, this.palette) : super(repaint: turn);

  final Animation<double> turn;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final door = _doorRect(size);
    final center = _lockCenter(size);
    final locked = Curves.easeInOut.transform(
      ((turn.value - .45) / .5).clamp(0.0, 1.0),
    );
    final bolt = Rect.fromLTWH(
      door.right - 30 + 34 * locked,
      center.dy - 13,
      30,
      26,
    );
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(door.right, 0, size.width, size.height));
    castShadow(canvas, Path()..addRect(bolt), 3, palette);
    canvas.drawRect(bolt, brassPaint(bolt));
    bevel(canvas, RRect.fromRectAndRadius(bolt, const Radius.circular(1)));
    canvas.restore();

    final plate = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 112, height: 222),
      const Radius.circular(20),
    );
    castShadow(canvas, Path()..addRRect(plate), 7, palette);
    canvas.drawRRect(plate, brassPaint(plate.outerRect));
    bevel(canvas, plate, width: 2);
    bevel(canvas, plate.deflate(8), width: 1.2, sunken: true, strength: .5);
    paintScrew(canvas, center - const Offset(0, 92), 7, .5);
    paintScrew(canvas, center + const Offset(0, 92), 7, 1.9);

    final rim = Rect.fromCircle(center: center, radius: 38);
    canvas
      ..drawCircle(
        center,
        41,
        Paint()..color = const Color(0xFF5A3A12).withValues(alpha: .55),
      )
      ..drawCircle(center, 38, brassPaint(rim))
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(turn.value * math.pi)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 11, height: 56),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFF2C1B08),
      );
    final bow = Path.combine(
      PathOperation.difference,
      Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: const Offset(0, 14),
              width: 46,
              height: 124,
            ),
            const Radius.circular(23),
          ),
        ),
      Path()..addOval(
        Rect.fromCenter(center: const Offset(0, 54), width: 20, height: 20),
      ),
    );
    castShadow(canvas, bow, 12, palette);
    final box = bow.getBounds();
    canvas
      ..drawPath(
        bow.shift(const Offset(4, 3)),
        Paint()..color = const Color(0xFF7A4F16),
      )
      ..drawPath(bow, brassPaint(box))
      ..drawPath(
        bow,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xB3FFF3CC),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: const Offset(0, 4), width: 26, height: 56),
          const Radius.circular(13),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x809A6A22),
      )
      ..restore();

    final hole = center + Offset(0, 54).rotated(turn.value * math.pi);
    _paintTag(canvas, hole);
  }

  void _paintTag(Canvas canvas, Offset hole) {
    final sway = math.sin(turn.value * math.pi) * -.28;
    canvas
      ..save()
      ..translate(hole.dx, hole.dy)
      ..rotate(sway);
    final ring = Rect.fromCircle(center: const Offset(0, 15), radius: 17);
    canvas.drawOval(
      ring,
      brassPaint(ring)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4,
    );
    final tag = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-15, 34, 30, 50),
      const Radius.circular(6),
    );
    castShadow(canvas, Path()..addRRect(tag), 6, palette);
    canvas.drawRRect(tag, Paint()..color = palette.enamel);
    bevel(canvas, tag, strength: .5);
    canvas
      ..drawCircle(
        const Offset(0, 40),
        3,
        Paint()..color = palette.enamelDeep,
      )
      ..save()
      ..translate(-9, 50)
      ..scale(.18)
      ..drawPath(catBody(), Paint()..color = const Color(0xFFFFFFFF))
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_LockPainter old) => old.palette != palette;
}

extension on Offset {
  Offset rotated(double angle) => Offset.fromDirection(direction + angle, distance);
}
