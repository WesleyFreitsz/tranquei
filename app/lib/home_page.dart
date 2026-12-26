import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'checklist/checklist.dart';
import 'checklist/checklist_page.dart';
import 'departure/departure.dart';
import 'departure/departure_page.dart';
import 'departure/departure_reminder.dart';
import 'doubt/doubt_page.dart';
import 'settings/settings_page.dart';
import 'shared/app_state.dart';
import 'shared/controls.dart';
import 'shared/materials.dart';
import 'shared/theme.dart';
import 'shared/wall.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.state});

  final AppState state;

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(pageRoute<void>(page));

  void _startChecking(BuildContext context, Checklist checklist) {
    if (checklist.items.isEmpty) {
      _open(context, ChecklistPage(state: state, checklist: checklist));
      return;
    }
    HapticFeedback.lightImpact();
    final now = DateTime.now();
    final last = state.lastDeparture;
    final unfinished =
        last != null &&
        last.checklistId == checklist.id &&
        last.finishedAt == null &&
        now.difference(last.lastTouchedAt) < departureWindow;
    _open(
      context,
      DeparturePage(
        state: state,
        departure: unfinished ? last : Departure.start(checklist, now),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Wall(
    light: const Rect.fromLTWH(.2, .5, .66, .27),
    cat: true,
    child: ListenableBuilder(
      listenable: state,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Tranquei',
            trailing: PlateButton(
              label: 'Ajustes',
              onPressed: () => _open(context, SettingsPage(state: state)),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              children: [
                _KeyRack(
                  checklists: state.checklists,
                  today: checklistForDay(
                    state.checklists,
                    DateTime.now().weekday,
                  ),
                  onPick: (checklist) => _startChecking(context, checklist),
                ),
                const SizedBox(height: 10),
                Align(
                  child: PlateButton(
                    label: state.checklists.isEmpty
                        ? 'Criar a primeira lista'
                        : 'Mudar as listas',
                    onPressed: () =>
                        _open(context, ChecklistsPage(state: state)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: _DoubtPlaque(
              onPressed: () =>
                  _open(context, DoubtPage(state: state, now: DateTime.now())),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DoubtPlaque extends StatelessWidget {
  const _DoubtPlaque({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    label: 'Tô na dúvida',
    hint: 'Mostra o que você conferiu na última saída',
    onPressed: () {
      HapticFeedback.lightImpact();
      onPressed();
    },
    builder: (context, pressed) => PlateSurface(
      enamel: true,
      screws: true,
      pressed: pressed,
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 26),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: Text(
          'Tô na dúvida',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall!.copyWith(
            color: Colors.white,
            shadows: const [
              Shadow(color: Color(0x80000000), offset: Offset(0, 1.5)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _KeyRack extends StatelessWidget {
  const _KeyRack({
    required this.checklists,
    required this.today,
    required this.onPick,
  });

  final List<Checklist> checklists;
  final Checklist? today;
  final ValueChanged<Checklist> onPick;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final perBoard = MediaQuery.textScalerOf(context).scale(10) > 12.5 ? 2 : 3;
    if (checklists.isEmpty) {
      return Column(
        children: [
          SizedBox(
            height: 56,
            width: double.infinity,
            child: CustomPaint(painter: _BoardPainter(palette, 3, 0)),
          ),
          const SizedBox(height: 24),
          Text(
            'Nenhuma lista pendurada.',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
        ],
      );
    }
    return Column(
      children: [
        for (var from = 0; from < checklists.length; from += perBoard)
          Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 56,
                child: CustomPaint(
                  painter: _BoardPainter(
                    palette,
                    math.min(perBoard, checklists.length - from),
                    from,
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final checklist in checklists.skip(from).take(perBoard))
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: _HangingKey(
                            checklist: checklist,
                            today: checklist == today,
                            onPressed: () => onPick(checklist),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

const _hookY = 38.0;

class _BoardPainter extends CustomPainter {
  const _BoardPainter(this.palette, this.hooks, this.seed);

  final Palette palette;
  final int hooks;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    paintBeam(
      canvas,
      Offset.zero & size,
      palette,
      seed: 71 + seed,
      radius: 6,
      lift: 9,
    );
    paintScrew(canvas, const Offset(14, 14), 5, .6);
    paintScrew(canvas, Offset(size.width - 14, 14), 5, 2.4);
    for (var i = 0; i < hooks; i++) {
      final at = Offset(size.width * (i + .5) / hooks, _hookY);
      castShadow(
        canvas,
        Path()..addOval(Rect.fromCircle(center: at, radius: 9)),
        5,
        palette,
      );
      final ball = Rect.fromCircle(center: at, radius: 9);
      canvas
        ..drawCircle(at, 9, brassPaint(ball))
        ..drawCircle(
          at - const Offset(3, 3),
          2.4,
          Paint()..color = const Color(0xCCFFFFFF),
        );
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.palette != palette || old.hooks != hooks;
}

class _HangingKey extends StatefulWidget {
  const _HangingKey({
    required this.checklist,
    required this.today,
    required this.onPressed,
  });

  final Checklist checklist;
  final bool today;
  final VoidCallback onPressed;

  @override
  State<_HangingKey> createState() => _HangingKeyState();
}

class _HangingKeyState extends State<_HangingKey>
    with SingleTickerProviderStateMixin {
  late final _swing = AnimationController.unbounded(vsync: this, value: 0);

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  void _pick() {
    springTo(
      _swing,
      0,
      still: MediaQuery.disableAnimationsOf(context),
      velocity: 2.6,
      spring: const SpringDescription(mass: 1, stiffness: 90, damping: 3.2),
    );
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final checklist = widget.checklist;
    final count = checklist.items.length;
    final palette = Palette.of(context);
    return Pressable(
      label: [
        checklist.name,
        if (widget.today) 'lista de hoje',
        '$count ${count == 1 ? 'item' : 'itens'}',
      ].join(', '),
      hint: 'Começar a conferir',
      onPressed: _pick,
      builder: (context, pressed) => AnimatedBuilder(
        animation: _swing,
        builder: (context, child) => Transform.rotate(
          angle: _swing.value * .3,
          origin: const Offset(0, _hookY),
          alignment: Alignment.topCenter,
          child: child,
        ),
        child: CustomPaint(
          painter: _KeyPainter(palette, widget.today, pressed),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 158, 6, 14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 48,
                minWidth: double.infinity,
              ),
              child: Center(
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
                  child: Column(
                    children: [
                      Text(
                        checklist.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: widget.today ? Colors.white : palette.ink,
                        ),
                      ),
                      if (widget.today)
                        Text(
                          'hoje',
                          style: Theme.of(context).textTheme.bodySmall!
                              .copyWith(color: Colors.white, height: 1.2),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KeyPainter extends CustomPainter {
  const _KeyPainter(this.palette, this.today, this.pressed);

  final Palette palette;
  final bool today;
  final bool pressed;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final lift = pressed ? 3.0 : 8.0;
    final tag = RRect.fromRectAndRadius(
      Rect.fromLTRB(6, 158, size.width - 6, size.height - 14),
      const Radius.circular(7),
    );
    final cord = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = Color.lerp(palette.woodLight, palette.ink, .25)!;
    canvas.drawPath(
      Path()
        ..moveTo(x, _hookY + 7)
        ..quadraticBezierTo(x + 26, 96, x, tag.top + 9),
      cord,
    );
    paintKey(
      canvas,
      Rect.fromLTWH(x - 25, _hookY - 7, 46, 108),
      palette,
      lift: lift,
    );
    castShadow(canvas, Path()..addRRect(tag), lift, palette);
    canvas.drawRRect(
      tag,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: today
              ? [
                  Color.lerp(palette.enamel, Colors.white, .12)!,
                  palette.enamelDeep,
                ]
              : [
                  palette.plate,
                  Color.lerp(palette.plate, palette.plateEdge, .35)!,
                ],
        ).createShader(tag.outerRect),
    );
    bevel(canvas, tag, strength: .5, sunken: pressed);
    canvas
      ..drawCircle(
        Offset(x, tag.top + 9),
        4.5,
        brassPaint(Rect.fromCircle(center: Offset(x, tag.top + 9), radius: 5)),
      )
      ..drawCircle(
        Offset(x, tag.top + 9),
        2.2,
        Paint()..color = palette.shadow,
      );
  }

  @override
  bool shouldRepaint(_KeyPainter old) =>
      old.palette != palette || old.today != today || old.pressed != pressed;
}
