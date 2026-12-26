import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../shared/materials.dart';
import '../../shared/theme.dart';
import '../departure.dart';

class PocketGesture extends StatefulWidget {
  const PocketGesture({super.key, required this.things, required this.onThing});

  final List<Part> things;
  final ValueChanged<int> onThing;

  @override
  State<PocketGesture> createState() => _PocketGestureState();
}

class _PocketGestureState extends State<PocketGesture>
    with TickerProviderStateMixin {
  late final _travel = [
    for (final thing in widget.things)
      AnimationController.unbounded(
        vsync: this,
        value: thing.confirmedAt == null ? 0 : 1,
      ),
  ];
  late final _from = List.filled(widget.things.length, Offset.zero);
  final _dragged = ValueNotifier<(int, Offset)?>(null);
  int? _landing;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(PocketGesture old) {
    super.didUpdateWidget(old);
    for (final (index, thing) in widget.things.indexed) {
      final kept = thing.confirmedAt != null;
      if ((old.things[index].confirmedAt != null) == kept) continue;
      if (_landing != index) _from[index] = Offset.zero;
      _landing = null;
      springTo(_travel[index], kept ? 1 : 0, still: _still);
    }
  }

  @override
  void dispose() {
    for (final controller in _travel) {
      controller.dispose();
    }
    _dragged.dispose();
    super.dispose();
  }

  void _grab(DragStartDetails details) {
    final tray = _traySpots(context.size ?? Size.zero, widget.things.length);
    final index = tray.indexWhere(
      (spot) => spot.inflate(6).contains(details.localPosition),
    );
    if (index < 0 || widget.things[index].confirmedAt != null) return;
    HapticFeedback.selectionClick();
    _travel[index].stop();
    _dragged.value = (index, Offset.zero);
  }

  void _drag(DragUpdateDetails details) {
    if (_dragged.value case (final index, final offset)) {
      _dragged.value = (index, offset + details.delta);
    }
  }

  void _drop() {
    final held = _dragged.value;
    if (held == null) return;
    final (index, offset) = held;
    final size = context.size ?? Size.zero;
    final spot = _traySpots(size, widget.things.length)[index].shift(offset);
    _from[index] = offset;
    _dragged.value = null;
    _travel[index].value = 0;
    if (spot.bottom > _pocketRect(size).top + 12) {
      HapticFeedback.mediumImpact();
      _landing = index;
      widget.onThing(index);
      return;
    }
    if (_still) {
      _from[index] = Offset.zero;
    } else {
      _travel[index].value = -1;
      springTo(_travel[index], 0, still: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: _grab,
      onPanUpdate: _drag,
      onPanEnd: (_) => _drop(),
      onPanCancel: _drop,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _TrayPainter(palette, widget.things.length),
            ),
          ),
          CustomPaint(
            painter: _ThingsPainter(
              things: widget.things,
              travel: _travel,
              from: _from,
              dragged: _dragged,
              palette: palette,
              text: DefaultTextStyle.of(context).style,
            ),
          ),
        ],
      ),
    );
  }
}

const _perRow = 4;

int _rowsFor(int count) => (count / _perRow).ceil();

Rect _trayRect(Size size, int count) {
  final width = size.width - 24;
  final row = width / math.min(_perRow, count) + 24;
  final height = math.min(_rowsFor(count) * row + 24, size.height * .55);
  return Rect.fromLTWH(12, (size.height * .56 - height) / 2, width, height);
}

Rect _pocketRect(Size size) => Rect.fromLTWH(
  size.width * .16,
  size.height * .62,
  size.width * .68,
  size.height * .38,
);

List<Rect> _traySpots(Size size, int count) {
  final tray = _trayRect(size, count).deflate(12);
  final height = tray.height / _rowsFor(count);
  return [
    for (var index = 0; index < count; index++)
      () {
        final row = index ~/ _perRow;
        final inRow = math.min(_perRow, count - row * _perRow);
        final width = tray.width / inRow;
        return Rect.fromLTWH(
          tray.left + width * (index % _perRow),
          tray.top + row * height,
          width,
          height,
        ).deflate(3);
      }(),
  ];
}

class _TrayPainter extends CustomPainter {
  const _TrayPainter(this.palette, this.count);

  final Palette palette;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final tray = _trayRect(size, count);
    paintBeam(canvas, tray, palette, seed: 51, radius: 14, lift: 9);
    final well = RRect.fromRectAndRadius(
      tray.deflate(11),
      const Radius.circular(8),
    );
    paintWood(canvas, well, palette, seed: 52);
    canvas.drawRRect(
      well,
      Paint()..color = palette.shadow.withValues(alpha: .2),
    );
    bevel(canvas, well, width: 4, sunken: true, strength: .4);
  }

  @override
  bool shouldRepaint(_TrayPainter old) =>
      old.palette != palette || old.count != count;
}

class _ThingsPainter extends CustomPainter {
  _ThingsPainter({
    required this.things,
    required this.travel,
    required this.from,
    required this.dragged,
    required this.palette,
    required this.text,
  }) : super(repaint: Listenable.merge([...travel, dragged]));

  final List<Part> things;
  final List<AnimationController> travel;
  final List<Offset> from;
  final ValueNotifier<(int, Offset)?> dragged;
  final Palette palette;
  final TextStyle text;

  static const _denim = Color(0xFF3E5F8C);

  @override
  void paint(Canvas canvas, Size size) {
    final pocket = _pocketRect(size);
    final spots = _traySpots(size, things.length);
    final held = dragged.value;
    _paintCloth(canvas, size, pocket);

    for (final (index, spot) in spots.indexed) {
      if (held?.$1 == index || things[index].confirmedAt == null) continue;
      final t = travel[index].value;
      final side = math.min(pocket.width / (things.length + .6), 78.0);
      final column = (index - (things.length - 1) / 2) * side * .92;
      final target = Offset(pocket.center.dx + column, pocket.top + 16);
      final start = _art(spot).center + from[index];
      final center = Offset.lerp(start, target, t.clamp(0.0, 1.2))!;
      final scale =
          1 + (side / _art(spot).shortestSide - 1) * t.clamp(0.0, 1.0);
      _paintThing(
        canvas,
        things[index].name,
        Rect.fromCenter(
          center: center,
          width: _art(spot).width * scale,
          height: _art(spot).height * scale,
        ),
        3,
      );
    }
    _paintFront(canvas, pocket);

    for (final (index, spot) in spots.indexed) {
      if (things[index].confirmedAt != null) continue;
      _paintName(canvas, spot, things[index].name);
      if (held?.$1 == index) continue;
      final back = from[index] * -travel[index].value.clamp(-1.0, 1.0);
      _paintThing(canvas, things[index].name, _art(spot).shift(back), 5);
    }
    if (held case (final index, final offset)) {
      _paintThing(
        canvas,
        things[index].name,
        _art(spots[index]).shift(offset + const Offset(0, -4)),
        14,
      );
    }
  }

  Rect _art(Rect spot) {
    final side = math.min(spot.width - 4, spot.height - 30);
    return Rect.fromCenter(
      center: Offset(spot.center.dx, spot.center.dy - 14),
      width: side,
      height: side,
    );
  }

  void _paintName(Canvas canvas, Rect spot, String name) => paintLabel(
    canvas,
    name,
    Offset(spot.center.dx, _art(spot).bottom + 14),
    spot.width,
    text.copyWith(
      fontSize: 16,
      height: 1,
      fontWeight: FontWeight.w700,
      color: const Color(0xFFFFFFFF),
      shadows: const [
        Shadow(color: Color(0xCC1B0E05), blurRadius: 4, offset: Offset(0, 1)),
      ],
    ),
  );

  Paint _clothPaint(Rect rect) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(_denim, palette.sun, .22)!,
        _denim,
        Color.lerp(_denim, palette.shadow, .55)!,
      ],
    ).createShader(rect);

  void _paintWeave(Canvas canvas, Rect rect) {
    final thread = Paint()
      ..color = const Color(0x16FFFFFF)
      ..strokeWidth = 1;
    for (var x = rect.left - rect.height; x < rect.right; x += 5) {
      canvas.drawLine(
        Offset(x, rect.bottom),
        Offset(x + rect.height, rect.top),
        thread,
      );
    }
  }

  void _paintCloth(Canvas canvas, Size size, Rect pocket) {
    final cloth = Rect.fromLTRB(
      -4,
      pocket.top - size.height * .05,
      size.width + 4,
      size.height + 30,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    castShadow(canvas, Path()..addRect(cloth), 7, palette);
    canvas
      ..drawRect(cloth, _clothPaint(cloth))
      ..clipRect(cloth);
    _paintWeave(canvas, cloth);
    final slit = Rect.fromLTWH(
      pocket.left + 4,
      pocket.top - 5,
      pocket.width - 8,
      30,
    );
    canvas
      ..drawOval(slit, Paint()..color = const Color(0xCC0B1526))
      ..restore();
  }

  void _paintFront(Canvas canvas, Rect pocket) {
    final front = Path()
      ..moveTo(pocket.left, pocket.top + 6)
      ..quadraticBezierTo(
        pocket.center.dx,
        pocket.top + 30,
        pocket.right,
        pocket.top + 6,
      )
      ..lineTo(pocket.right - 4, pocket.bottom - 30)
      ..lineTo(pocket.center.dx, pocket.bottom - 6)
      ..lineTo(pocket.left + 4, pocket.bottom - 30)
      ..close();
    castShadow(canvas, front, 4, palette);
    canvas
      ..drawPath(front, _clothPaint(pocket))
      ..save()
      ..clipPath(front);
    _paintWeave(canvas, pocket);
    canvas.restore();
    final stitch = Paint()
      ..color = const Color(0xFFE9A84C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final inner = front.transform(
      (Matrix4.translationValues(pocket.center.dx, pocket.center.dy, 0)
            ..multiply(Matrix4.diagonal3Values(.94, .9, 1))
            ..multiply(
              Matrix4.translationValues(
                -pocket.center.dx,
                -pocket.center.dy,
                0,
              ),
            ))
          .storage,
    );
    for (final metric in inner.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 11) {
        canvas.drawPath(metric.extractPath(at, at + 6), stitch);
      }
    }
    for (final x in [pocket.left + 9, pocket.right - 9]) {
      paintScrew(canvas, Offset(x, pocket.top + 18), 4, 0);
    }
  }

  void _paintThing(Canvas canvas, String name, Rect box, double lift) {
    final word = name.toLowerCase();
    if (word.contains('chave')) {
      final key = Rect.fromCenter(
        center: box.center,
        width: box.height * .42,
        height: box.height * .96,
      );
      paintKey(canvas, key, palette, lift: lift);
    } else if (word.contains('carteira')) {
      _paintWallet(canvas, box, lift);
    } else if (RegExp('document|identidade|cnh|rg|passa').hasMatch(word)) {
      _paintDocument(canvas, box, lift);
    } else {
      _paintPouch(canvas, box, lift);
    }
  }

  RRect _slab(
    Canvas canvas,
    Rect box,
    double heightFactor,
    double lift,
    List<Color> colors,
  ) {
    final rect = Rect.fromCenter(
      center: box.center,
      width: box.width * .92,
      height: box.height * heightFactor,
    );
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(box.width * .08),
    );
    castShadow(canvas, Path()..addRRect(shape), lift, palette);
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect),
    );
    bevel(canvas, shape, strength: .4);
    return shape;
  }

  void _paintWallet(Canvas canvas, Rect box, double lift) {
    final shape = _slab(canvas, box, .7, lift, const [
      Color(0xFFA85F38),
      Color(0xFF7A3E22),
      Color(0xFF472011),
    ]);
    final rect = shape.outerRect;
    final seam = Paint()
      ..color = const Color(0xFFE3B283)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (var x = rect.left + 7; x < rect.right - 8; x += 7) {
      canvas
        ..drawLine(Offset(x, rect.top + 5), Offset(x + 3.5, rect.top + 5), seam)
        ..drawLine(
          Offset(x, rect.bottom - 5),
          Offset(x + 3.5, rect.bottom - 5),
          seam,
        );
    }
    final strap = RRect.fromRectAndCorners(
      Rect.fromLTRB(
        rect.right - rect.width * .36,
        rect.center.dy - rect.height * .17,
        rect.right,
        rect.center.dy + rect.height * .17,
      ),
      topLeft: Radius.circular(rect.height * .17),
      bottomLeft: Radius.circular(rect.height * .17),
    );
    castShadow(canvas, Path()..addRRect(strap), 2, palette);
    canvas.drawRRect(strap, Paint()..color = const Color(0xFF86472A));
    bevel(canvas, strap, strength: .4);
    paintScrew(
      canvas,
      Offset(strap.left + rect.height * .19, rect.center.dy),
      rect.height * .09,
      0,
    );
  }

  void _paintDocument(Canvas canvas, Rect box, double lift) {
    final rect = _slab(canvas, box, .64, lift, const [
      Color(0xFFF3F7EE),
      Color(0xFFCFE0CD),
      Color(0xFF9FBCA5),
    ]).outerRect;
    final photo = Rect.fromLTWH(
      rect.left + rect.width * .08,
      rect.top + rect.height * .24,
      rect.width * .28,
      rect.height * .58,
    );
    canvas
      ..drawRect(photo, Paint()..color = const Color(0xFF6D8C84))
      ..drawCircle(
        photo.center - Offset(0, photo.height * .12),
        photo.width * .24,
        Paint()..color = const Color(0xFFE6EFE6),
      )
      ..save()
      ..clipRect(photo)
      ..drawOval(
        Rect.fromCenter(
          center: photo.bottomCenter,
          width: photo.width * .86,
          height: photo.height * .56,
        ),
        Paint()..color = const Color(0xFFE6EFE6),
      )
      ..restore()
      ..drawRect(
        Rect.fromLTWH(
          rect.left + rect.width * .08,
          rect.top + rect.height * .1,
          rect.width * .84,
          rect.height * .07,
        ),
        Paint()..color = const Color(0xFF2F6D55),
      );
    for (final (row, width) in [(.32, .46), (.48, .34), (.64, .42)]) {
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left + rect.width * .44,
          rect.top + rect.height * row,
          rect.width * width,
          rect.height * .06,
        ),
        Paint()..color = const Color(0xFF47635A),
      );
    }
  }

  void _paintPouch(Canvas canvas, Rect box, double lift) {
    final rect = _slab(canvas, box, .78, lift, const [
      Color(0xFF6FA39B),
      Color(0xFF3F746F),
      Color(0xFF1F4443),
    ]).outerRect;
    final zip = rect.top + rect.height * .24;
    canvas.drawLine(
      Offset(rect.left + 5, zip),
      Offset(rect.right - 5, zip),
      Paint()
        ..color = const Color(0xFF142E2E)
        ..strokeWidth = 4,
    );
    final teeth = Paint()
      ..color = const Color(0xFFE0B157)
      ..strokeWidth = 1.4;
    for (var x = rect.left + 7; x < rect.right - 6; x += 4) {
      canvas.drawLine(Offset(x, zip - 2), Offset(x, zip + 2), teeth);
    }
    final pull = Rect.fromLTWH(
      rect.right - rect.width * .26,
      zip - 3,
      rect.width * .09,
      rect.height * .24,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pull, const Radius.circular(3)),
      brassPaint(pull),
    );
  }

  @override
  bool shouldRepaint(_ThingsPainter old) =>
      old.things != things || old.palette != palette;
}
