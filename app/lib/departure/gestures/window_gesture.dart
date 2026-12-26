import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../shared/materials.dart';
import '../../shared/theme.dart';

class WindowGesture extends StatefulWidget {
  const WindowGesture({super.key, required this.done, required this.onDone});

  final bool done;
  final VoidCallback onDone;

  @override
  State<WindowGesture> createState() => _WindowGestureState();
}

class _WindowGestureState extends State<WindowGesture>
    with SingleTickerProviderStateMixin {
  late final _closed = AnimationController.unbounded(
    vsync: this,
    value: widget.done ? 1 : 0,
  );
  bool _shut = false;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(WindowGesture old) {
    super.didUpdateWidget(old);
    if (old.done != widget.done) {
      _shut = widget.done;
      springTo(_closed, widget.done ? 1 : 0, still: _still);
    }
  }

  @override
  void dispose() {
    _closed.dispose();
    super.dispose();
  }

  void _pull(DragUpdateDetails details) {
    if (_shut) return;
    final travel = _opening(context.size ?? Size.zero).height * .42;
    final next = (_closed.value + details.delta.dy / travel).clamp(-.04, 1.0);
    _closed.value = next;
    if (next < .94) return;
    _shut = true;
    HapticFeedback.mediumImpact();
    springTo(_closed, 1, still: _still);
    widget.onDone();
  }

  void _release() {
    if (!_shut) springTo(_closed, 0, still: _still);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragStart: (_) => _closed.stop(),
    onVerticalDragUpdate: _pull,
    onVerticalDragEnd: (_) => _release(),
    onVerticalDragCancel: _release,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _ViewPainter(Palette.of(context))),
        ),
        CustomPaint(painter: _SashPainter(_closed, Palette.of(context))),
      ],
    ),
  );
}

Rect _frame(Size size) {
  final height = size.height - 44;
  final width = (size.width - 56).clamp(0.0, height * .86);
  return Rect.fromCenter(
    center: Offset(size.width / 2, height / 2 + 6),
    width: width,
    height: height - 6,
  );
}

Rect _opening(Size size) => _frame(size).deflate(18);

class _ViewPainter extends CustomPainter {
  const _ViewPainter(this.palette);

  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = _frame(size);
    final view = _opening(size);
    paintBeam(canvas, frame, palette, seed: 21, radius: 4, lift: 10);
    canvas
      ..save()
      ..clipRect(view);
    paintDusk(canvas, view, palette);
    _paintRoofs(canvas, view);
    canvas.restore();
    bevel(
      canvas,
      RRect.fromRectAndRadius(view.inflate(3), const Radius.circular(2)),
      width: 4,
      sunken: true,
    );
    paintBeam(
      canvas,
      Rect.fromLTRB(
        frame.left - 16,
        frame.bottom - 4,
        frame.right + 16,
        frame.bottom + 20,
      ),
      palette,
      seed: 22,
      lift: 9,
    );
  }

  void _paintRoofs(Canvas canvas, Rect view) {
    final base = view.bottom;
    void house(double left, double width, double height, double lit) {
      final x = view.left + view.width * left;
      final w = view.width * width;
      final top = base - view.height * height;
      final eave = top + w * .24;
      final tile = Path()
        ..moveTo(x - w * .08, eave)
        ..lineTo(x + w / 2, top)
        ..lineTo(x + w * 1.08, eave)
        ..close();
      canvas
        ..drawRect(
          Rect.fromLTRB(x, eave, x + w, base),
          Paint()..color = Color.lerp(palette.house, palette.shadow, .34)!,
        )
        ..drawPath(
          tile,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFC96F45), Color(0xFF7C3C25)],
            ).createShader(tile.getBounds()),
        );
      if (lit == 0) return;
      canvas.drawRect(
        Rect.fromLTWH(x + w * lit, eave + w * .16, w * .16, w * .22),
        Paint()..color = const Color(0xFFFFD27A),
      );
    }

    house(-.12, .42, .34, .6);
    house(.62, .5, .4, .2);
    house(.2, .5, .27, .42);
  }

  @override
  bool shouldRepaint(_ViewPainter old) => old.palette != palette;
}

void paintDusk(Canvas canvas, Rect view, Palette palette) {
  canvas.drawRect(
    view,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          palette.skyTop,
          Color.lerp(palette.skyTop, palette.skyLow, .45)!,
          palette.skyLow,
        ],
        stops: const [0, .5, .86],
      ).createShader(view),
  );
  final sun = Offset(
    view.left + view.width * .24,
    view.top + view.height * .62,
  );
  canvas
    ..drawCircle(
      sun,
      view.width * .2,
      Paint()
        ..color = const Color(0xFFFFE3A6).withValues(alpha: .5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, view.width * .1),
    )
    ..drawCircle(
      sun,
      view.width * .055,
      Paint()..color = const Color(0xFFFFF1CC),
    );
}

class _SashPainter extends CustomPainter {
  _SashPainter(this.closed, this.palette) : super(repaint: closed);

  final Animation<double> closed;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final view = _opening(size);
    final half = view.height / 2 + 7;
    _paintSash(canvas, Rect.fromLTWH(view.left, view.top, view.width, half), 31);
    final top = view.top + 14 + (view.bottom - half - view.top - 14) * closed.value;
    final sash = Rect.fromLTWH(view.left, top, view.width, half);
    _paintSash(canvas, sash, 32);

    final lift = Rect.fromCenter(
      center: Offset(sash.center.dx, sash.bottom - 10),
      width: 58,
      height: 11,
    );
    final handle = RRect.fromRectAndRadius(lift, const Radius.circular(5));
    castShadow(canvas, Path()..addRRect(handle), 3, palette);
    canvas.drawRRect(handle, brassPaint(lift));
    bevel(canvas, handle);

    final latch = Offset(sash.center.dx, sash.top + 8);
    final turned = ((closed.value - .9) / .1).clamp(0.0, 1.0);
    canvas
      ..save()
      ..translate(latch.dx, latch.dy)
      ..rotate((1 - turned) * 1.35);
    final arm = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-6, -5, 36, 10),
      const Radius.circular(5),
    );
    castShadow(canvas, Path()..addRRect(arm), 2, palette);
    canvas
      ..drawRRect(arm, brassPaint(arm.outerRect))
      ..restore();
    paintScrew(canvas, latch, 6, .8);
  }

  void _paintSash(Canvas canvas, Rect sash, int seed) {
    const rail = 15.0;
    final glass = sash.deflate(rail);
    castShadow(
      canvas,
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(sash)
        ..addRect(glass),
      5,
      palette,
    );
    canvas
      ..drawRect(glass, Paint()..color = const Color(0x1FDCEBFF))
      ..drawPath(
        Path()
          ..moveTo(glass.left + glass.width * .16, glass.top)
          ..lineTo(glass.left + glass.width * .36, glass.top)
          ..lineTo(glass.left + glass.width * .16, glass.bottom)
          ..lineTo(glass.left, glass.bottom)
          ..lineTo(glass.left, glass.top + glass.height * .62)
          ..close(),
        Paint()..color = const Color(0x2BFFFFFF),
      );
    paintBeam(
      canvas,
      Rect.fromCenter(center: glass.center, width: 9, height: glass.height),
      palette,
      seed: seed + 5,
      lift: 2,
      radius: 1,
    );
    for (final (index, bar) in [
      Rect.fromLTRB(sash.left, glass.top, glass.left, glass.bottom),
      Rect.fromLTRB(glass.right, glass.top, sash.right, glass.bottom),
      Rect.fromLTRB(sash.left, sash.top, sash.right, glass.top),
      Rect.fromLTRB(sash.left, glass.bottom, sash.right, sash.bottom),
    ].indexed) {
      paintBeam(canvas, bar, palette, seed: seed + index, radius: 1, lift: 0);
    }
  }

  @override
  bool shouldRepaint(_SashPainter old) => old.palette != palette;
}
