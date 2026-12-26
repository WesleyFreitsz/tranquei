import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../shared/materials.dart';
import '../../shared/theme.dart';
import '../departure.dart';

class CatsGesture extends StatefulWidget {
  const CatsGesture({super.key, required this.cats, required this.onCat});

  final List<Part> cats;
  final ValueChanged<int> onCat;

  @override
  State<CatsGesture> createState() => _CatsGestureState();
}

class _CatsGestureState extends State<CatsGesture>
    with TickerProviderStateMixin {
  late final _settled = [
    for (final cat in widget.cats)
      AnimationController.unbounded(
        vsync: this,
        value: cat.confirmedAt == null ? 0 : 1,
      ),
  ];

  @override
  void didUpdateWidget(CatsGesture old) {
    super.didUpdateWidget(old);
    for (final (index, cat) in widget.cats.indexed) {
      if ((old.cats[index].confirmedAt == null) == (cat.confirmedAt == null)) {
        continue;
      }
      springTo(
        _settled[index],
        cat.confirmedAt == null ? 0 : 1,
        still: MediaQuery.disableAnimationsOf(context),
        velocity: 9,
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _settled) {
      controller.dispose();
    }
    super.dispose();
  }

  void _tap(TapUpDetails details) {
    final spots = _spots(context.size ?? Size.zero, widget.cats.length);
    final index = spots.indexWhere(
      (spot) => spot.contains(details.localPosition),
    );
    if (index < 0 || widget.cats[index].confirmedAt != null) return;
    HapticFeedback.lightImpact();
    widget.onCat(index);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapUp: _tap,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _SofaPainter(Palette.of(context), widget.cats.length),
          ),
        ),
        CustomPaint(
          painter: _CatsPainter(
            widget.cats,
            _settled,
            Palette.of(context),
            DefaultTextStyle.of(context).style,
          ),
        ),
      ],
    ),
  );
}

const _perRow = 3;

int _rowsFor(int count) => (count / _perRow).ceil().clamp(1, 99);

List<Rect> _spots(Size size, int count) {
  final rows = _rowsFor(count);
  final top = size.height * (rows == 1 ? .1 : .04);
  final rowHeight = (size.height * (rows == 1 ? .74 : .92)) / rows;
  return [
    for (var index = 0; index < count; index++)
      () {
        final row = index ~/ _perRow;
        final inRow = math.min(_perRow, count - row * _perRow);
        final width = math.min(size.width / inRow, size.width * .6);
        final left =
            (size.width - width * inRow) / 2 + width * (index % _perRow);
        return Rect.fromLTWH(left, top + row * rowHeight, width, rowHeight);
      }(),
  ];
}

class _SofaPainter extends CustomPainter {
  const _SofaPainter(this.palette, this.count);

  final Palette palette;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final firstRow = _spots(size, count).first;
    final seat = firstRow.bottom - 46;
    final cloth = Color.lerp(palette.enamel, palette.shadow, .15)!;
    void cushion(Rect rect, double radius, double lift) {
      final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
      castShadow(canvas, Path()..addRRect(shape), lift, palette);
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(cloth, palette.sun, .32)!,
              cloth,
              Color.lerp(cloth, palette.shadow, .5)!,
            ],
          ).createShader(rect),
      );
      bevel(canvas, shape, width: 2, strength: .28);
      final stitch = Paint()
        ..color = const Color(0x38FFFFFF)
        ..strokeWidth = 1.2;
      for (var x = rect.left + 16; x < rect.right - 14; x += 9) {
        canvas.drawLine(
          Offset(x, rect.bottom - 8),
          Offset(x + 5, rect.bottom - 8),
          stitch,
        );
      }
    }

    final width = size.width;
    for (final x in [.12, .84]) {
      paintBeam(
        canvas,
        Rect.fromLTWH(width * x, seat + 56, 14, 34),
        palette,
        seed: 41,
      );
    }
    cushion(
      Rect.fromLTRB(width * .07, seat - 118, width * .93, seat + 30),
      26,
      8,
    );
    cushion(Rect.fromLTRB(width * .1, seat, width * .5, seat + 62), 14, 4);
    cushion(Rect.fromLTRB(width * .5, seat, width * .9, seat + 62), 14, 4);
    cushion(Rect.fromLTRB(6, seat - 44, width * .12, seat + 68), 16, 6);
    cushion(Rect.fromLTRB(width * .88, seat - 44, width - 6, seat + 68), 16, 6);
  }

  @override
  bool shouldRepaint(_SofaPainter old) =>
      old.palette != palette || old.count != count;
}

class _Coat {
  const _Coat(this.light, this.base, this.dark, this.chest, this.eyes);

  final Color light;
  final Color base;
  final Color dark;
  final Color chest;
  final Color eyes;
}

const _coats = [
  _Coat(
    Color(0xFF5B606E),
    Color(0xFF2B2E38),
    Color(0xFF14161D),
    Color(0xFFE9EDF2),
    Color(0xFFE9C64B),
  ),
  _Coat(
    Color(0xFFF5B063),
    Color(0xFFD67F32),
    Color(0xFF8E4A17),
    Color(0xFFFBE3C2),
    Color(0xFF86B354),
  ),
  _Coat(
    Color(0xFFC6CED8),
    Color(0xFF8793A1),
    Color(0xFF4F5A69),
    Color(0xFFE6EBF0),
    Color(0xFF6FB3C9),
  ),
  _Coat(
    Color(0xFFFFFFFF),
    Color(0xFFE4E0D8),
    Color(0xFFA79F93),
    Color(0xFFFFFFFF),
    Color(0xFF5B9BD0),
  ),
];

class _CatsPainter extends CustomPainter {
  _CatsPainter(this.cats, this.settled, this.palette, this.text)
    : super(repaint: Listenable.merge(settled));

  final List<Part> cats;
  final List<AnimationController> settled;
  final Palette palette;
  final TextStyle text;

  @override
  void paint(Canvas canvas, Size size) {
    final spots = _spots(size, cats.length);
    for (final (index, spot) in spots.indexed) {
      final scale = math.min(spot.width / 112, (spot.height - 52) / 122);
      final settle = settled[index].value;
      final squash = 1 - math.sin(settle.clamp(0.0, 1.0) * math.pi) * .1;
      final base = Offset(spot.center.dx, spot.bottom - 40);
      canvas
        ..save()
        ..translate(base.dx, base.dy)
        ..scale(
          scale / squash,
          scale * squash * (1 + (settle - 1).clamp(0.0, 1.0)),
        )
        ..translate(-58, -118);
      _paintCat(canvas, _coats[index % _coats.length], settle, index);
      canvas.restore();
      _paintName(canvas, spot, cats[index]);
    }
  }

  void _paintCat(Canvas canvas, _Coat coat, double settle, int index) {
    const box = Rect.fromLTWH(14, 6, 74, 114);
    final body = catBody();
    final fur = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [coat.light, coat.base, coat.dark],
        stops: const [0, .42, 1],
      ).createShader(box);
    canvas
      ..drawOval(
        const Rect.fromLTWH(18, 108, 78, 18),
        Paint()
          ..color = palette.shadow.withValues(alpha: .45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(
        catTail(),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..color = coat.dark,
      )
      ..drawPath(body, fur)
      ..save()
      ..clipPath(body)
      ..drawOval(
        const Rect.fromLTWH(37, 60, 27, 44),
        Paint()
          ..color = coat.chest.withValues(alpha: .92)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    if (index % _coats.length != 0) {
      final stripe = Paint()
        ..color = coat.dark.withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 4; i++) {
        final y = 74.0 + i * 10;
        canvas
          ..drawLine(Offset(16, y), Offset(29, y + 3), stripe)
          ..drawLine(Offset(84, y), Offset(71, y + 3), stripe);
      }
      for (final x in [43.0, 50.0, 57.0]) {
        canvas.drawLine(Offset(x, 17), Offset(x, 24), stripe);
      }
    }
    final line = Paint()
      ..color = coat.dark.withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(43, 96), const Offset(43, 118), line)
      ..drawLine(const Offset(57, 96), const Offset(57, 118), line)
      ..drawPath(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              palette.sun.withValues(alpha: .95),
              palette.sun.withValues(alpha: 0),
            ],
            stops: const [0, .5],
          ).createShader(box),
      )
      ..restore();
    for (final (left, inner, tip) in [
      (const Offset(25, 23), const Offset(35, 21), const Offset(24, 12)),
      (const Offset(75, 23), const Offset(65, 21), const Offset(76, 12)),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(left.dx, left.dy)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(inner.dx, inner.dy)
          ..close(),
        Paint()..color = const Color(0xFFD99A93).withValues(alpha: .8),
      );
    }
    _paintFace(canvas, coat, settle);
    _paintCollar(canvas, settle);
  }

  void _paintFace(Canvas canvas, _Coat coat, double settle) {
    canvas.drawOval(
      const Rect.fromLTWH(40, 40, 20, 13),
      Paint()..color = coat.chest,
    );
    final open = (1 - settle).clamp(0.0, 1.0);
    for (final x in [38.5, 61.5]) {
      final eye = Offset(x, 35);
      if (open < .3) {
        canvas.drawArc(
          Rect.fromCenter(center: eye, width: 11, height: 8),
          .2,
          math.pi - .4,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round
            ..color = Color.lerp(coat.dark, coat.eyes, .55)!,
        );
        continue;
      }
      canvas
        ..drawOval(
          Rect.fromCenter(center: eye, width: 12.5, height: 11.5 * open),
          Paint()..color = coat.dark,
        )
        ..drawOval(
          Rect.fromCenter(center: eye, width: 10.5, height: 9.5 * open),
          Paint()..color = coat.eyes,
        )
        ..drawOval(
          Rect.fromCenter(center: eye, width: 3.6, height: 8.5 * open),
          Paint()..color = const Color(0xFF10131A),
        )
        ..drawCircle(
          eye + const Offset(-1.8, -2),
          1.3,
          Paint()..color = const Color(0xE6FFFFFF),
        );
    }
    final whisker = Paint()
      ..color = const Color(0x99FFFFFF)
      ..strokeWidth = .7;
    for (final y in [44.0, 47.5]) {
      canvas
        ..drawLine(Offset(39, y), Offset(22, y - 1.5 + (y - 44)), whisker)
        ..drawLine(Offset(61, y), Offset(78, y - 1.5 + (y - 44)), whisker);
    }
    canvas
      ..drawPath(
        Path()
          ..moveTo(47, 41.5)
          ..lineTo(53, 41.5)
          ..lineTo(50, 45)
          ..close(),
        Paint()..color = const Color(0xFFC4736C),
      )
      ..drawPath(
        Path()
          ..moveTo(45.5, 48)
          ..quadraticBezierTo(48, 50, 50, 47)
          ..quadraticBezierTo(52, 50, 54.5, 48),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0xFF4A3530),
      );
  }

  void _paintCollar(Canvas canvas, double settle) {
    canvas.drawPath(
      Path()
        ..moveTo(35, 57)
        ..quadraticBezierTo(50, 66, 65, 57),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF8E3B2E),
    );
    const medal = Offset(50, 67);
    if (settle > .5) {
      canvas.drawCircle(
        medal,
        9,
        Paint()
          ..color = const Color(0xFFFFD27A).withValues(alpha: .8)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawCircle(
      medal,
      5,
      settle > .5
          ? brassPaint(Rect.fromCircle(center: medal, radius: 5))
          : (Paint()..color = const Color(0xFF6B7683)),
    );
  }

  void _paintName(Canvas canvas, Rect spot, Part cat) {
    final done = cat.confirmedAt != null;
    final plate = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(spot.center.dx - 4, spot.bottom - 14),
        width: math.min(spot.width - 8, 132),
        height: 30,
      ),
      const Radius.circular(5),
    );
    castShadow(canvas, Path()..addRRect(plate), 3, palette);
    canvas.drawRRect(
      plate,
      Paint()..color = done ? palette.enamel : palette.plate,
    );
    bevel(canvas, plate, strength: .5);
    paintLabel(
      canvas,
      cat.name,
      plate.center,
      plate.width - 12,
      text.copyWith(
        fontSize: 16,
        height: 1,
        fontWeight: FontWeight.w700,
        color: done ? const Color(0xFFFFFFFF) : palette.ink,
      ),
    );
  }

  @override
  bool shouldRepaint(_CatsPainter old) =>
      old.cats != cats || old.palette != palette;
}
