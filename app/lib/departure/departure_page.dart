import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../checklist/checklist.dart';
import '../shared/app_state.dart';
import '../shared/controls.dart';
import '../shared/theme.dart';
import '../shared/wall.dart';
import '../shared/wording.dart';
import 'departure.dart';
import 'gestures/cats_gesture.dart';
import 'gestures/key_gesture.dart';
import 'gestures/pocket_gesture.dart';
import 'gestures/window_gesture.dart';

class DeparturePage extends StatefulWidget {
  const DeparturePage({
    super.key,
    required this.state,
    required this.departure,
  });

  final AppState state;
  final Departure departure;

  @override
  State<DeparturePage> createState() => _DeparturePageState();
}

class _DeparturePageState extends State<DeparturePage> {
  late Departure _departure = widget.departure;
  late int _index = _departure.nextPending;
  bool _askingPhoto = false;
  bool _sureToSkip = false;
  bool _busy = false;

  DepartureStep get _step => _departure.steps[_index];

  Future<bool> _record(Departure next) async {
    final before = _departure;
    setState(() {
      _busy = true;
      _departure = next;
    });
    final saved = await widget.state.saveDeparture(next);
    if (!mounted) return false;
    setState(() {
      _busy = false;
      if (!saved) _departure = before;
    });
    return saved;
  }

  Future<void> _confirm(int part) async {
    if (_busy) return;
    final saved = await _record(
      _departure.confirm(_index, part, DateTime.now()),
    );
    if (!saved || !mounted || _step.outcome != Outcome.done) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 750));
    if (!mounted) return;
    setState(() => _busy = false);
    if (_step.item.wantsPhoto) {
      setState(() => _askingPhoto = true);
    } else {
      _advance();
    }
  }

  Future<void> _skip() async {
    if (_step.item.critical && !_sureToSkip) {
      setState(() => _sureToSkip = true);
      return;
    }
    if (await _record(_departure.skip(_index, DateTime.now()))) _advance();
  }

  Future<void> _takePhoto() async {
    setState(() => _busy = true);
    XFile? shot;
    try {
      shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 80,
        requestFullMetadata: false,
      );
    } on PlatformException {
      widget.state.report('Não deu para abrir a câmera.');
    }
    final name = shot == null
        ? null
        : await widget.state.keepPhoto(File(shot.path));
    if (!mounted) return;
    setState(() => _busy = false);
    if (name == null) return;
    if (await _record(_departure.attachPhoto(_index, name))) _advance();
  }

  void _advance() {
    if (!mounted) return;
    setState(() {
      _askingPhoto = false;
      _sureToSkip = false;
      _index = _departure.nextPending;
    });
  }

  void _goTo(int index) => setState(() {
    _sureToSkip = false;
    _index = index;
  });

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Wall(
      light: _index < 0
          ? const Rect.fromLTWH(.16, .5, .72, .36)
          : const Rect.fromLTWH(.42, .02, .5, .2),
      cat: _index < 0,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: AnimatedSwitcher(
          duration: still ? Duration.zero : const Duration(milliseconds: 380),
          switchInCurve: settle,
          switchOutCurve: settle.flipped,
          child: KeyedSubtree(
            key: ValueKey(_index),
            child: _index < 0 ? _buildFinished(context) : _buildStep(context),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context) {
    final step = _step;
    final text = Theme.of(context).textTheme;
    final missing = step.parts.indexWhere((part) => part.confirmedAt == null);
    final many = step.parts.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  [
                    '${_index + 1} de ${_departure.steps.length}',
                    if (step.item.room.isNotEmpty) step.item.room,
                  ].join(', '),
                  style: text.bodySmall,
                ),
              ),
              PlateButton(
                label: 'Parar',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Semantics(
            header: true,
            child: Text(step.item.name, style: text.displaySmall),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Semantics(
            liveRegion: true,
            child: Text(_instruction(step), style: text.bodyLarge),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ExcludeSemantics(
            child: AbsorbPointer(absorbing: _busy, child: _gesture(step)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: _askingPhoto
              ? Row(
                  children: [
                    Expanded(
                      child: PlateButton(
                        label: 'Seguir sem foto',
                        onPressed: _busy ? null : _advance,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PlateButton(
                        label: 'Tirar foto',
                        enamel: true,
                        onPressed: _busy ? null : _takePhoto,
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: PlateButton(
                        label: _sureToSkip ? 'Pular mesmo' : 'Pular',
                        semanticLabel: 'Pular ${step.item.name}',
                        onPressed: _busy || missing < 0 ? null : _skip,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: HoldButton(
                        label: many && missing >= 0
                            ? 'Segure: ${step.parts[missing].name}'
                            : 'Ou segure aqui',
                        semanticLabel: missing < 0
                            ? '${step.item.name}, conferido'
                            : 'Confirmar ${step.parts[missing].name}',
                        onHeld: _busy || missing < 0
                            ? null
                            : () => _confirm(missing),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  String _instruction(DepartureStep step) {
    if (_askingPhoto) return 'Quer guardar uma foto? Ela fica só no celular.';
    if (step.outcome == Outcome.done) return 'Gravado ${_recordedAt(step)}.';
    if (_sureToSkip) return 'Este é importante. Se pular, fica como pulado.';
    return switch (step.item.gesture) {
      Gesture.key => 'Gire a chave até o trinco entrar.',
      Gesture.window => 'Puxe a janela para baixo.',
      Gesture.pocket => 'Arraste cada coisa para o bolso.',
      Gesture.cats when step.item.parts.isEmpty =>
        'Toque quando tiver visto todos. Dá para dar nome a cada um na lista.',
      Gesture.cats => 'Toque em cada um que você viu dentro de casa.',
    };
  }

  String _recordedAt(DepartureStep step) =>
      whenItWas(step.confirmed.last.confirmedAt!, DateTime.now());

  Widget _gesture(DepartureStep step) {
    final done = step.outcome == Outcome.done;
    return switch (step.item.gesture) {
      Gesture.key => KeyGesture(done: done, onDone: () => _confirm(0)),
      Gesture.window => WindowGesture(done: done, onDone: () => _confirm(0)),
      Gesture.pocket => PocketGesture(things: step.parts, onThing: _confirm),
      Gesture.cats => CatsGesture(cats: step.parts, onCat: _confirm),
    };
  }

  Widget _buildFinished(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final skipped = [
      for (final (index, step) in _departure.steps.indexed)
        if (step.outcome == Outcome.skipped) (index, step),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
      children: [
        Semantics(
          header: true,
          child: Text('Pode ir.', style: text.displaySmall),
        ),
        const SizedBox(height: 10),
        Text(
          skipped.isEmpty
              ? 'Tudo gravado ${whenItWas(_departure.finishedAt!, DateTime.now())}. '
                    'Se bater a dúvida na rua, toque em "Tô na dúvida".'
              : 'Ficou gravado o que você conferiu. O que você pulou está como pulado:',
          style: text.bodyLarge,
        ),
        const SizedBox(height: 24),
        for (final (index, step) in skipped)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(child: Text(step.item.name, style: text.titleLarge)),
                PlateButton(
                  label: 'Conferir agora',
                  semanticLabel: 'Conferir agora ${step.item.name}',
                  onPressed: () => _goTo(index),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        PlateButton(
          label: 'Fechar',
          enamel: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
