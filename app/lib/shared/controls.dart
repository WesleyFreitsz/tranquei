import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'materials.dart';
import 'theme.dart';

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.label,
    required this.onPressed,
    required this.builder,
    this.hint,
    this.selected,
    this.toggled,
    this.exclusive = false,
  });

  final String label;
  final String? hint;
  final bool? selected;
  final bool? toggled;
  final bool exclusive;
  final VoidCallback? onPressed;
  final Widget Function(BuildContext context, bool pressed) builder;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  bool _focused = false;

  void _press(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    return Semantics(
      button: widget.toggled == null && !widget.exclusive,
      enabled: onPressed != null,
      label: widget.label,
      hint: widget.hint,
      selected: widget.exclusive ? null : widget.selected,
      checked: widget.exclusive ? widget.selected : null,
      inMutuallyExclusiveGroup: widget.exclusive ? true : null,
      toggled: widget.toggled,
      onTap: onPressed,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: onPressed != null,
        mouseCursor: onPressed == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onPressed?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onPressed == null ? null : (_) => _press(true),
          onTapUp: onPressed == null ? null : (_) => _press(false),
          onTapCancel: onPressed == null ? null : () => _press(false),
          onTap: onPressed,
          child: FocusRing(
            visible: _focused,
            child: widget.builder(context, _pressed),
          ),
        ),
      ),
    );
  }
}

class FocusRing extends StatelessWidget {
  const FocusRing({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: visible
          ? Border.all(color: Palette.of(context).ink, width: 3)
          : null,
    ),
    child: child,
  );
}

class PlateButton extends StatelessWidget {
  const PlateButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.enamel = false,
    this.semanticLabel,
  });

  final String label;
  final String? semanticLabel;
  final bool enamel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Pressable(
      label: semanticLabel ?? label,
      onPressed: onPressed,
      builder: (context, pressed) => Opacity(
        opacity: onPressed == null ? .5 : 1,
        child: PlateSurface(
          enamel: enamel,
          pressed: pressed,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge!
                .copyWith(color: enamel ? Colors.white : palette.ink),
          ),
        ),
      ),
    );
  }
}

class PlateSurface extends StatelessWidget {
  const PlateSurface({
    super.key,
    required this.child,
    this.enamel = false,
    this.pressed = false,
    this.progress = 0,
    this.screws = false,
    this.lamp,
    this.lampBelow = false,
    this.alignment = Alignment.center,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
  });

  final Widget child;
  final bool enamel;
  final bool pressed;
  final bool screws;
  final double progress;
  final bool? lamp;
  final bool lampBelow;
  final Alignment alignment;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => AnimatedSlide(
    offset: pressed ? const Offset(0, .03) : Offset.zero,
    duration: const Duration(milliseconds: 110),
    curve: settle,
    child: CustomPaint(
      painter: _PlatePainter(
        palette: Palette.of(context),
        enamel: enamel,
        pressed: pressed,
        screws: screws,
        progress: progress,
        lamp: lamp,
        lampBelow: lampBelow,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52, minWidth: 52),
        child: Padding(
          padding: padding,
          child: Align(
            alignment: alignment,
            widthFactor: 1,
            heightFactor: 1,
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _PlatePainter extends CustomPainter {
  const _PlatePainter({
    required this.palette,
    required this.enamel,
    required this.pressed,
    required this.screws,
    required this.progress,
    required this.lamp,
    required this.lampBelow,
  });

  final Palette palette;
  final bool enamel;
  final bool pressed;
  final bool screws;
  final double progress;
  final bool? lamp;
  final bool lampBelow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    castShadow(canvas, Path()..addRRect(shape), pressed ? 1.5 : 5, palette);
    final top = enamel
        ? Color.lerp(palette.enamel, Colors.white, .16)!
        : Color.lerp(palette.plate, Colors.white, .08)!;
    final bottom = enamel
        ? palette.enamelDeep
        : Color.lerp(palette.plate, palette.plateEdge, .32)!;
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: enamel ? [top, palette.enamel, bottom] : [top, bottom],
        ).createShader(rect),
    );
    if (progress > 0) {
      canvas
        ..save()
        ..clipRRect(shape)
        ..drawRect(
          Rect.fromLTWH(0, 0, size.width * progress, size.height),
          Paint()..color = palette.sun.withValues(alpha: .55),
        )
        ..restore();
    }
    if (enamel) {
      canvas
        ..drawRRect(
          shape.deflate(5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = Colors.white.withValues(alpha: .85),
        )
        ..save()
        ..clipRRect(shape)
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(size.width * .5, 0)
            ..lineTo(size.width * .5 - size.height * .7, size.height)
            ..lineTo(0, size.height)
            ..close(),
          Paint()..color = Colors.white.withValues(alpha: .05),
        )
        ..restore();
    }
    bevel(canvas, shape, sunken: pressed, strength: enamel ? .4 : .75);
    if (screws) {
      paintScrew(canvas, Offset(20, size.height / 2), 5, .7);
      paintScrew(canvas, Offset(size.width - 20, size.height / 2), 5, 2.1);
    }
    if (lamp case final lit?) {
      paintLamp(
        canvas,
        lampBelow
            ? Offset(size.width / 2, size.height - 10)
            : Offset(22, size.height / 2),
        palette,
        lit: lit,
      );
    }
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.pressed != pressed ||
      old.progress != progress ||
      old.enamel != enamel ||
      old.lamp != lamp ||
      old.palette != palette;
}

class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onHeld,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback? onHeld;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton>
    with SingleTickerProviderStateMixin {
  bool _focused = false;
  late final AnimationController _progress =
      AnimationController(
        vsync: this,
        duration: const Duration(seconds: 1),
        reverseDuration: const Duration(milliseconds: 200),
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status != AnimationStatus.completed) return;
        HapticFeedback.mediumImpact();
        _progress.value = 0;
        widget.onHeld?.call();
      });

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _confirm() {
    HapticFeedback.mediumImpact();
    widget.onHeld?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onHeld != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      onTap: enabled ? _confirm : null,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _confirm();
              return null;
            },
          ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: enabled ? (_) => _progress.forward() : null,
          onPointerUp: (_) => _progress.reverse(),
          onPointerCancel: (_) => _progress.reverse(),
          child: FocusRing(
            visible: _focused,
            child: Opacity(
              opacity: enabled ? 1 : .5,
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, child) => PlateSurface(
                  pressed: _progress.value > 0,
                  progress: _progress.value,
                  child: child!,
                ),
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WallSwitch extends StatelessWidget {
  const WallSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.help,
  });

  final String label;
  final String? help;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final help = this.help;
    final text = Theme.of(context).textTheme;
    return Pressable(
      label: help == null ? label : '$label. $help',
      toggled: value,
      onPressed: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      builder: (context, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.labelLarge),
                  if (help != null) Text(help, style: text.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 16),
            CustomPaint(
              size: const Size(48, 60),
              painter: _SwitchPainter(Palette.of(context), value),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  const _SwitchPainter(this.palette, this.on);

  final Palette palette;
  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final plate = RRect.fromRectAndRadius(rect, const Radius.circular(7));
    castShadow(canvas, Path()..addRRect(plate), 4, palette);
    canvas.drawRRect(plate, Paint()..color = palette.plate);
    bevel(canvas, plate, strength: .7);
    final rocker = RRect.fromRectAndRadius(
      Rect.fromLTWH(11, 10, size.width - 22, size.height - 20),
      const Radius.circular(3),
    );
    final raised = Color.lerp(palette.plate, Colors.white, .35)!;
    final sunk = Color.lerp(palette.plate, palette.shadow, .38)!;
    canvas.drawRRect(
      rocker,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: on
              ? [sunk, palette.plate, raised]
              : [raised, palette.plate, sunk],
        ).createShader(rocker.outerRect),
    );
    bevel(canvas, rocker, width: 1, sunken: true, strength: .5);
    paintLamp(
      canvas,
      Offset(size.width / 2, on ? 19 : size.height - 19),
      palette,
      lit: on,
    );
  }

  @override
  bool shouldRepaint(_SwitchPainter old) =>
      old.on != on || old.palette != palette;
}

class ChoicePlate extends StatelessWidget {
  const ChoicePlate({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.semanticLabel,
    this.exclusive = true,
    this.compact = false,
  });

  final String label;
  final String? semanticLabel;
  final bool selected;
  final bool exclusive;
  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    label: semanticLabel ?? label,
    exclusive: exclusive,
    selected: exclusive ? selected : null,
    toggled: exclusive ? null : selected,
    onPressed: () {
      HapticFeedback.selectionClick();
      onPressed();
    },
    builder: (context, pressed) => PlateSurface(
      pressed: pressed || selected,
      lamp: selected,
      lampBelow: compact,
      alignment: compact ? Alignment.center : Alignment.centerLeft,
      padding: compact
          ? const EdgeInsets.only(bottom: 12, top: 4)
          : const EdgeInsets.fromLTRB(42, 14, 16, 14),
      child: Text(label, style: Theme.of(context).textTheme.labelLarge),
    ),
  );
}
