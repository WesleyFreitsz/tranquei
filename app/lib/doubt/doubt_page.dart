import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../checklist/checklist.dart';
import '../departure/departure.dart';
import '../departure/gestures/window_gesture.dart';
import '../shared/app_state.dart';
import '../shared/controls.dart';
import '../shared/materials.dart';
import '../shared/theme.dart';
import '../shared/wall.dart';
import 'doubt_answer.dart';

class DoubtPage extends StatelessWidget {
  const DoubtPage({super.key, required this.state, required this.now});

  final AppState state;
  final DateTime now;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => _buildAnswer(context),
  );

  Widget _buildAnswer(BuildContext context) {
    final last = state.lastDeparture;
    final answer = last == null
        ? const DoubtAnswer(
            headline: 'Ainda não há nenhuma saída gravada.',
            note: 'Antes de sair, escolha uma lista e confira na porta. A resposta aparece aqui.',
            lines: [],
          )
        : answerDoubt(
            last,
            now: now,
            photos: state.photos,
            lastExit: state.lastExit,
          );
    final cats = [
      for (final step in last?.steps ?? const <DepartureStep>[])
        if (step.item.gesture == Gesture.cats) ...step.confirmed,
    ].length;
    final text = Theme.of(context).textTheme;
    final note = answer.note;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Wall(
        strength: 0,
        fullBleed: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * .32,
                    child: ExcludeSemantics(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _HousePainter(Palette.of(context), cats),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            answer.headline.replaceAll('às ', 'às\u00A0'),
                            style: text.headlineMedium,
                          ),
                        ),
                        if (note != null) ...[
                          const SizedBox(height: 8),
                          Text(note, style: text.bodyLarge),
                        ],
                        const SizedBox(height: 18),
                        for (final line in answer.lines)
                          _LineView(line: line, state: state),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: PlateButton(
                  label: last == null ? 'Voltar' : 'Era isso, pode fechar',
                  enamel: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LineView extends StatelessWidget {
  const _LineView({required this.line, required this.state});

  final AnswerLine line;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final photo = line.photo;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3, right: 14),
            child: ExcludeSemantics(
              child: CustomPaint(
                size: const Size(22, 22),
                painter: _LampPainter(
                  Palette.of(context),
                  line.outcome == Outcome.done,
                ),
              ),
            ),
          ),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.title, style: text.labelLarge),
                  const SizedBox(height: 2),
                  Text(line.detail, style: text.bodyLarge),
                ],
              ),
            ),
          ),
          if (photo != null) ...[
            const SizedBox(width: 12),
            _PhotoPrint(
              image: FileImage(state.photoFile(photo)),
              label: 'Ver a foto de ${line.title}',
            ),
          ],
        ],
      ),
    );
  }
}

class _PhotoPrint extends StatelessWidget {
  const _PhotoPrint({required this.image, required this.label});

  final ImageProvider image;
  final String label;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onPressed: () => Navigator.of(context).push(
      pageRoute<void>(
        Wall(
          strength: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: InteractiveViewer(
                    child: Image(image: image, semanticLabel: label),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Builder(
                  builder: (context) => PlateButton(
                    label: 'Voltar',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    builder: (context, pressed) => Container(
      width: 76,
      height: 76,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3),
        boxShadow: [
          BoxShadow(
            color: Palette.of(context).shadow.withValues(alpha: .4),
            offset: Offset(pressed ? 1 : 3, pressed ? 2 : 5),
            blurRadius: pressed ? 3 : 8,
          ),
        ],
      ),
      child: Image(image: image, fit: BoxFit.cover, excludeFromSemantics: true),
    ),
  );
}

class _LampPainter extends CustomPainter {
  const _LampPainter(this.palette, this.lit);

  final Palette palette;
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final pane = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      const Radius.circular(3),
    );
    if (lit) {
      canvas.drawRRect(
        pane.inflate(3),
        Paint()
          ..color = palette.sun.withValues(alpha: .6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawRRect(
      pane,
      Paint()..color = lit ? const Color(0xFFFFCB66) : const Color(0x00000000),
    );
    final bars = Paint()
      ..color = lit ? palette.woodDark : palette.inkSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(pane, bars);
    if (lit) {
      canvas
        ..drawLine(pane.outerRect.topCenter, pane.outerRect.bottomCenter, bars)
        ..drawLine(pane.outerRect.centerLeft, pane.outerRect.centerRight, bars);
    }
  }

  @override
  bool shouldRepaint(_LampPainter old) =>
      old.lit != lit || old.palette != palette;
}

class _HousePainter extends CustomPainter {
  const _HousePainter(this.palette, this.cats);

  final Palette palette;
  final int cats;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(rect);
    paintDusk(canvas, rect, palette);
    final ground = size.height - 26;
    final unit = math.min(size.width, 420) / 100;
    final left = size.width / 2 - 34 * unit;
    final right = size.width / 2 + 34 * unit;
    final eave = ground - 34 * unit;
    final facade = Rect.fromLTRB(left, eave, right, ground);

    canvas.drawRect(
      Rect.fromLTRB(0, ground, size.width, size.height),
      Paint()..color = Color.lerp(palette.wallTop, palette.shadow, .35)!,
    );
    castShadow(canvas, Path()..addRect(facade), 12, palette);
    canvas.drawRect(
      facade,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(palette.house, palette.skyLow, .35)!,
            Color.lerp(palette.house, palette.shadow, .3)!,
          ],
        ).createShader(facade),
    );
    _paintRoof(canvas, facade, unit);

    final window = Rect.fromLTWH(
      left + 7 * unit,
      eave + 7 * unit,
      26 * unit,
      17 * unit,
    );
    _paintLitWindow(canvas, window, unit);
    final door = Rect.fromLTRB(
      right - 24 * unit,
      eave + 6 * unit,
      right - 9 * unit,
      ground,
    );
    paintBeam(
      canvas,
      Rect.fromLTRB(
        door.left - 1.4 * unit,
        door.top - 1.4 * unit,
        door.right + 1.4 * unit,
        ground,
      ),
      palette,
      seed: 61,
      lift: 2,
    );
    paintBeam(canvas, door, palette, seed: 62, lift: 0);
    bevel(
      canvas,
      RRect.fromRectAndRadius(door.deflate(2.2 * unit), Radius.zero),
      width: 2,
      sunken: true,
    );
    paintScrew(
      canvas,
      Offset(door.left + 2.4 * unit, door.center.dy + unit),
      1.1 * unit,
      1.57,
    );
    canvas
      ..drawPath(
        Path()
          ..moveTo(window.left, ground)
          ..lineTo(window.right, ground)
          ..lineTo(window.right + 12 * unit, size.height)
          ..lineTo(window.left - 6 * unit, size.height)
          ..close(),
        Paint()
          ..color = const Color(0xFFFFC765).withValues(alpha: .45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..restore();
  }

  void _paintRoof(Canvas canvas, Rect facade, double unit) {
    final top = facade.top - 17 * unit;
    final roof = Path()
      ..moveTo(facade.left - 6 * unit, facade.top + 1.5 * unit)
      ..lineTo(facade.left + 9 * unit, top)
      ..lineTo(facade.right - 9 * unit, top)
      ..lineTo(facade.right + 6 * unit, facade.top + 1.5 * unit)
      ..close();
    castShadow(canvas, roof, 6, palette);
    final box = roof.getBounds();
    canvas
      ..drawPath(
        roof,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFD77D4E), Color(0xFFA8522F), Color(0xFF6A2F1C)],
          ).createShader(box),
      )
      ..save()
      ..clipPath(roof);
    final tile = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0x66391509);
    for (var row = 0; row < 5; row++) {
      final y = top + (row + .4) * 3.8 * unit;
      final shift = row.isOdd ? 1.6 * unit : 0;
      for (var x = box.left - shift; x < box.right; x += 3.2 * unit) {
        canvas.drawArc(
          Rect.fromLTWH(x, y, 3.2 * unit, 3.2 * unit),
          0,
          math.pi,
          false,
          tile,
        );
      }
    }
    canvas.restore();
  }

  void _paintLitWindow(Canvas canvas, Rect window, double unit) {
    canvas.drawRect(
      window.inflate(5 * unit),
      Paint()
        ..color = const Color(0xFFFFC25E).withValues(alpha: .55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * unit),
    );
    paintBeam(canvas, window.inflate(1.6 * unit), palette, seed: 63, lift: 2);
    canvas
      ..drawRect(
        window,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.2, -.3),
            radius: .9,
            colors: [Color(0xFFFFF0C2), Color(0xFFFFC964), Color(0xFFE08C2E)],
          ).createShader(window),
      )
      ..save()
      ..clipRect(window);
    final shown = math.min(cats, 3);
    for (var i = 0; i < shown; i++) {
      final scale = .115 * unit;
      final x = window.left + window.width * (i + .5) / shown;
      canvas
        ..save()
        ..translate(x - 50 * scale, window.bottom - 116 * scale)
        ..scale(scale);
      final shape = Paint()..color = const Color(0xFF3A2113);
      canvas
        ..drawPath(catBody(), shape)
        ..drawPath(
          catTail(),
          shape
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round,
        )
        ..restore();
    }
    canvas.restore();
    paintBeam(
      canvas,
      Rect.fromCenter(
        center: window.center,
        width: 1.2 * unit,
        height: window.height,
      ),
      palette,
      seed: 64,
      lift: 0,
    );
    paintBeam(
      canvas,
      Rect.fromLTRB(
        window.left - 3 * unit,
        window.bottom + unit,
        window.right + 3 * unit,
        window.bottom + 3 * unit,
      ),
      palette,
      seed: 65,
      lift: 2,
    );
  }

  @override
  bool shouldRepaint(_HousePainter old) =>
      old.palette != palette || old.cats != cats;
}
