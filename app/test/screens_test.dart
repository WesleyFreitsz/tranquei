import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tranquei/app.dart';
import 'package:tranquei/checklist/checklist.dart';
import 'package:tranquei/departure/departure.dart';
import 'package:tranquei/departure/gestures/cats_gesture.dart';
import 'package:tranquei/departure/gestures/key_gesture.dart';
import 'package:tranquei/departure/gestures/pocket_gesture.dart';
import 'package:tranquei/departure/gestures/window_gesture.dart';
import 'package:tranquei/departure/photo_retention.dart';
import 'package:tranquei/shared/app_state.dart';

import 'fakes.dart';
import 'fixtures.dart';

const _travel = Checklist(id: 5, name: 'Viagem', items: [window, door]);

Future<void> _loadFonts() async {
  for (final (family, files) in [
    ('Sansita', ['Sansita-Bold']),
    (
      'Atkinson Hyperlegible',
      ['AtkinsonHyperlegible-Regular', 'AtkinsonHyperlegible-Bold'],
    ),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
}

Future<AppState> _open(
  WidgetTester tester,
  FakeStore store, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 740),
  Directory? photos,
}) async {
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = size * 2;
  tester.platformDispatcher
    ..platformBrightnessTestValue = brightness
    ..textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final state = (await tester.runAsync(
    () => fakeState(store, photos: photos),
  ))!;
  await tester.pumpWidget(TranqueiApp(boot: () async => state));
  await tester.pumpAndSettle();
  return state;
}

Future<void> _shoot(String name) async {
  if (!autoUpdateGoldenFiles) return;
  await expectLater(
    find.byType(TranqueiApp),
    matchesGoldenFile('telas/$name.png'),
  );
}

Future<void> _hold(WidgetTester tester) async {
  final label = find.textContaining('egure');
  final press = await tester.startGesture(tester.getCenter(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1050));
  await press.up();
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pumpAndSettle();
}

Departure _done(DateTime at, {String? photo}) {
  final departure = Departure.start(work, at)
      .confirm(0, 0, at)
      .confirm(1, 0, at)
      .confirm(1, 1, at)
      .confirm(2, 0, at)
      .confirm(2, 1, at)
      .confirm(2, 2, at)
      .confirm(3, 0, at.add(const Duration(minutes: 1)));
  return photo == null ? departure : departure.attachPhoto(0, photo);
}

void main() {
  setUpAll(_loadFonts);

  for (final brightness in Brightness.values) {
    final tone = brightness == Brightness.light ? 'claro' : 'escuro';

    testWidgets('os quatro gestos levam até o fim, tema $tone', (tester) async {
      final store = FakeStore([
        const Checklist(
          id: 1,
          name: 'Trabalho',
          items: [window, cats, pocket, door],
        ),
        market,
        _travel,
      ]);
      await _open(tester, store, brightness: brightness);
      await _shoot('${tone}_1_quadro');

      await tester.tap(find.text('Trabalho'));
      await tester.pumpAndSettle();
      await _shoot('${tone}_2_janela_aberta');

      final pane = tester.getCenter(find.byType(WindowGesture));
      await tester.timedDragFrom(
        pane,
        const Offset(0, 50),
        const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      expect(store.departure, isNull);

      await tester.timedDragFrom(
        pane,
        const Offset(0, 260),
        const Duration(milliseconds: 400),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(store.departure!.steps[0].outcome, Outcome.done);
      await _shoot('${tone}_3_janela_fechada');
      await _settle(tester);
      expect(find.textContaining('foto'), findsWidgets);
      await tester.tap(find.text('Seguir sem foto'));
      await tester.pumpAndSettle();

      final sofa = tester.getRect(find.byType(CatsGesture));
      await tester.tapAt(sofa.center - Offset(sofa.width / 4, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(store.departure!.steps[1].outcome, Outcome.pending);
      await _shoot('${tone}_4_gatos');
      await tester.tapAt(sofa.center + Offset(sofa.width / 4, 0));
      await _settle(tester);

      final tray = tester.getRect(find.byType(PocketGesture));
      await tester.timedDragFrom(
        tray.topLeft + Offset(tray.width * .2, tray.height * .25),
        Offset(tray.width * .3, tray.height * .5),
        const Duration(milliseconds: 300),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(store.departure!.steps[2].confirmed.single.name, 'Chave');
      await _shoot('${tone}_5_bolso');
      await _hold(tester);
      await _hold(tester);

      await _shoot('${tone}_6_chave');
      final lock = tester.getRect(find.byType(KeyGesture));
      final center = Offset(lock.left + lock.width * .84 - 104, lock.center.dy);
      final turn = await tester.startGesture(center + const Offset(0, 60));
      for (var step = 1; step <= 18; step++) {
        await turn.moveTo(
          center + Offset.fromDirection(1.5708 + step * .1745, 60),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      await turn.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await _shoot('${tone}_7_chave_trancada');
      await _settle(tester);
      expect(store.departure!.finishedAt, isNotNull);
      expect(find.text('Pode ir.'), findsOneWidget);
      await _shoot('${tone}_8_pode_ir');
    });

    testWidgets('a dúvida responde com hora e foto, tema $tone', (
      tester,
    ) async {
      final taken = DateTime.now().subtract(const Duration(minutes: 20));
      final photo = photoName(taken);
      final folder = (await tester.runAsync(() async {
        final folder = await Directory.systemTemp.createTemp('fotos');
        final recorder = ui.PictureRecorder();
        Canvas(recorder)
          ..drawColor(const Color(0xFF8C6A45), BlendMode.src)
          ..drawCircle(
            const Offset(60, 60),
            30,
            Paint()..color = const Color(0xFFE0B157),
          );
        final image = await recorder.endRecording().toImage(120, 120);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('${folder.path}/$photo')
            .writeAsBytes(bytes!.buffer.asUint8List());
        return folder;
      }))!;
      await _open(
        tester,
        FakeStore([work, market], departure: _done(taken, photo: photo)),
        brightness: brightness,
        photos: folder,
      );
      await tester.runAsync(
        () => precacheImage(
          FileImage(File('${folder.path}/$photo')),
          tester.element(find.text('Tô na dúvida')),
        ),
      );
      await tester.tap(find.text('Tô na dúvida'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Você girou a chave'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      await _shoot('${tone}_9_duvida');
    });

    testWidgets('editar lista e ajustes, tema $tone', (tester) async {
      final store = FakeStore([work, market]);
      await _open(tester, store, brightness: brightness);
      await tester.tap(find.text('Ajustes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ao me afastar de casa'));
      await tester.pumpAndSettle();
      expect(store.saved.home, isNull);
      await _shoot('${tone}_ajustes');
      await tester.scrollUntilVisible(
        find.text('Projeto de portfólio, sem fins comerciais.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await _shoot('${tone}_ajustes_fim');
      await tester.tap(find.text('Pronto'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mudar as listas'));
      await tester.pumpAndSettle();
      await _shoot('${tone}_listas');
      await tester.tap(find.text('Trabalho'));
      await tester.pumpAndSettle();
      await _shoot('${tone}_lista');
      await tester.scrollUntilVisible(
        find.text('Apagar lista'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await _shoot('${tone}_lista_fim');
      await tester.scrollUntilVisible(
        find.text('Gatos'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gatos'));
      await tester.pumpAndSettle();
      await _shoot('${tone}_item');
      await tester.enterText(find.byType(TextField).last, 'Mia, Tom, Nina');
      await tester.tap(find.text('Pronto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pronto'));
      await tester.pumpAndSettle();
      final edited = store.lists.firstWhere((list) => list.id == work.id);
      expect(edited.items[1].parts, ['Mia', 'Tom', 'Nina']);
      expect(edited.items, hasLength(4));
    });
  }

  testWidgets('pular um item importante pede certeza e fica registrado', (
    tester,
  ) async {
    final store = FakeStore([_travel]);
    await _open(tester, store);
    await tester.tap(find.text('Viagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();
    expect(store.departure, isNull);
    await tester.tap(find.text('Pular mesmo'));
    await tester.pumpAndSettle();
    await _hold(tester);
    expect(find.text('Pode ir.'), findsOneWidget);
    expect(store.departure!.steps.map((step) => step.outcome), [
      Outcome.skipped,
      Outcome.done,
    ]);
    await _shoot('claro_pulado');
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tô na dúvida'));
    await tester.pumpAndSettle();
    expect(find.text('Ficou sem conferir: Janela da sala.'), findsOneWidget);
    await _shoot('claro_duvida_com_pulado');
  });

  testWidgets('se a gravação falha, avisa e o item continua em aberto', (
    tester,
  ) async {
    final store = FakeStore([_travel])..broken = true;
    await _open(tester, store);
    await tester.tap(find.text('Viagem'));
    await tester.pumpAndSettle();
    await _hold(tester);
    expect(
      find.text('Não deu para gravar. Confira este item de novo.'),
      findsOneWidget,
    );
    expect(find.text('Puxe a janela para baixo.'), findsOneWidget);
    await _shoot('claro_falha');
    store.broken = false;
    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    await _hold(tester);
    expect(store.departure!.steps.first.outcome, Outcome.done);
  });

  testWidgets('sem registro, a dúvida não inventa resposta', (tester) async {
    await _open(tester, FakeStore([]));
    expect(find.text('Criar a primeira lista'), findsOneWidget);
    await _shoot('claro_vazio');
    await tester.tap(find.text('Tô na dúvida'));
    await tester.pumpAndSettle();
    expect(find.text('Ainda não há nenhuma saída gravada.'), findsOneWidget);
  });

  testWidgets('letra grande em tela baixa não corta nada', (tester) async {
    final store = FakeStore([work, market, _travel]);
    await _open(tester, store, textScale: 1.6, size: const Size(360, 640));
    await _shoot('letra_grande_quadro');
    await tester.tap(find.text('Trabalho'));
    await tester.pumpAndSettle();
    await _shoot('letra_grande_janela');
  });

  testWidgets('leitor de tela confirma sem gesto', (tester) async {
    final semantics = tester.ensureSemantics();
    final store = FakeStore([market]);
    await _open(tester, store);
    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    for (final name in ['Chave', 'Carteira', 'Documento', 'Porta da frente']) {
      tester.semantics.tap(find.semantics.byLabel('Confirmar $name'));
      await _settle(tester);
    }
    expect(store.departure!.finishedAt, isNotNull);
    semantics.dispose();
  });
}
