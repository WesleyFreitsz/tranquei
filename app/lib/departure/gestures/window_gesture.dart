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
    final travel = _sashTravel(context.size ?? Size.zero) * .92;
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
    child: LayoutBuilder(
      builder: (context, constraints) {
        final palette = Palette.of(context);
        final travel = _sashTravel(constraints.biggest);
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: _ViewPainter(palette))),
            AnimatedBuilder(
              animation: _closed,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, travel * _closed.value),
                child: child,
              ),
              child: RepaintBoundary(
                child: CustomPaint(painter: _LowerSashPainter(palette)),
              ),
            ),
            CustomPaint(painter: _LatchPainter(_closed, palette)),
          ],
        );
      },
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

double _sashHeight(Size size) => _opening(size).height / 2 + 7;

double _sashTravel(Size size) =>
    _opening(size).height - _sashHeight(size) - _ajar;

const _ajar = 14.0;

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
    _paintSash(
      canvas,
      Rect.fromLTWH(view.left, view.top, view.width, _sashHeight(size)),
      palette,
      31,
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
    Offset at(double x, double y) =>
        Offset(view.left + view.width * x, base - view.height * y);
    final far = Color.lerp(palette.skyLow, palette.skyTop, .55)!;
    canvas.drawPath(
      Path()
        ..moveTo(view.left, base)
        ..lineTo(at(0, .36).dx, at(0, .36).dy)
        ..quadraticBezierTo(
          at(.2, .46).dx,
          at(.2, .46).dy,
          at(.45, .37).dx,
          at(.45, .37).dy,
        )
        ..quadraticBezierTo(
          at(.75, .5).dx,
          at(.75, .5).dy,
          at(1, .4).dx,
          at(1, .4).dy,
        )
        ..lineTo(view.right, base)
        ..close(),
      Paint()..color = Color.lerp(far, palette.shadow, .18)!,
    );
    _paintHouse(canvas, view, -.14, .44, .33, const [.62]);
    _paintHouse(canvas, view, .6, .52, .39, const [.14, .5]);
    for (final (x, y, r) in [
      (.5, .22, .1),
      (.58, .27, .085),
      (.44, .17, .08),
    ]) {
      final leaf = Rect.fromCircle(center: at(x, y), radius: view.width * r);
      canvas.drawCircle(
        leaf.center,
        leaf.width / 2,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.5, -.5),
            colors: [
              Color.lerp(const Color(0xFF7E9A5B), palette.skyLow, .25)!,
              Color.lerp(const Color(0xFF3E5B45), palette.shadow, .35)!,
            ],
          ).createShader(leaf),
      );
    }
    _paintHouse(canvas, view, .13, .56, .25, const [.16, .58]);
  }

  void _paintHouse(
    Canvas canvas,
    Rect view,
    double left,
    double width,
    double height,
    List<double> lights,
  ) {
    final x = view.left + view.width * left;
    final w = view.width * width;
    final top = view.bottom - view.height * height;
    final eave = top + w * .24;
    final wall = Rect.fromLTRB(x, eave, x + w, view.bottom + 2);
    canvas.drawRect(
      wall,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(palette.house, palette.skyLow, .38)!,
            Color.lerp(palette.house, palette.shadow, .42)!,
          ],
        ).createShader(wall),
    );
    final roof = Path()
      ..moveTo(x - w * .09, eave + 2)
      ..lineTo(x + w / 2, top)
      ..lineTo(x + w * 1.09, eave + 2)
      ..close();
    castShadow(canvas, roof, 4, palette);
    canvas
      ..drawPath(
        roof,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFDB8455), Color(0xFFA24E2E), Color(0xFF6B3120)],
          ).createShader(roof.getBounds()),
      )
      ..save()
      ..clipPath(roof);
    final rib = Paint()
      ..color = const Color(0x40381408)
      ..strokeWidth = 1;
    for (var i = -2; i < 22; i++) {
      final foot = x - w * .09 + i * w * .06;
      canvas.drawLine(
        Offset(foot, eave + 2),
        Offset(foot + (x + w / 2 - foot) * .35, top),
        rib,
      );
    }
    canvas.restore();
    for (final light in lights) {
      final pane = Rect.fromLTWH(
        x + w * light,
        eave + w * .13,
        w * .2,
        w * .24,
      );
      canvas
        ..drawRect(
          pane.inflate(w * .05),
          Paint()
            ..color = const Color(0x80FFC25E)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .05),
        )
        ..drawRect(pane, Paint()..color = const Color(0xFFFFD98C));
      final bar = Paint()
        ..color = const Color(0xFF6E4527)
        ..strokeWidth = 1.6;
      canvas
        ..drawLine(pane.topCenter, pane.bottomCenter, bar)
        ..drawLine(pane.centerLeft, pane.centerRight, bar)
        ..drawRect(pane, bar..style = PaintingStyle.stroke);
    }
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
    view.top + view.height * .555,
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

class _LowerSashPainter extends CustomPainter {
  const _LowerSashPainter(this.palette);

  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final view = _opening(size);
    final sash = Rect.fromLTWH(
      view.left,
      view.top + _ajar,
      view.width,
      _sashHeight(size),
    );
    _paintSash(canvas, sash, palette, 32);
    final lift = Rect.fromCenter(
      center: Offset(sash.center.dx, sash.bottom - 10),
      width: 58,
      height: 11,
    );
    final handle = RRect.fromRectAndRadius(lift, const Radius.circular(5));
    castShadow(canvas, Path()..addRRect(handle), 3, palette);
    canvas.drawRRect(handle, brassPaint(lift));
    bevel(canvas, handle);
  }

  @override
  bool shouldRepaint(_LowerSashPainter old) => old.palette != palette;
}

class _LatchPainter extends CustomPainter {
  _LatchPainter(this.closed, this.palette) : super(repaint: closed);

  final Animation<double> closed;
  final Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final view = _opening(size);
    final latch = Offset(
      view.center.dx,
      view.top + _ajar + 8 + _sashTravel(size) * closed.value,
    );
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

  @override
  bool shouldRepaint(_LatchPainter old) => old.palette != palette;
}

void _paintSash(Canvas canvas, Rect sash, Palette palette, int seed) {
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
