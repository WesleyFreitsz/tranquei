import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'home_page.dart';
import 'shared/app_state.dart';
import 'shared/controls.dart';
import 'shared/theme.dart';
import 'shared/wall.dart';

class TranqueiApp extends StatefulWidget {
  const TranqueiApp({super.key, required this.boot});

  final Future<AppState> Function() boot;

  @override
  State<TranqueiApp> createState() => _TranqueiAppState();
}

class _TranqueiAppState extends State<TranqueiApp> {
  AppState? _state;
  bool _failed = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _state?.refresh());
    _boot();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    setState(() => _failed = false);
    try {
      final state = await widget.boot();
      if (mounted) setState(() => _state = state);
    } on Exception catch (error, stack) {
      debugPrintStack(label: '$error', stackTrace: stack);
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    return MaterialApp(
      title: 'Tranquei',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Palette.lateAfternoon, Brightness.light),
      darkTheme: buildTheme(Palette.nightfall, Brightness.dark),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Stack(
        children: [
          child!,
          if (state != null) _ProblemNotice(state: state),
        ],
      ),
      home: state != null
          ? HomePage(state: state)
          : _failed
          ? _BootFailed(onRetry: _boot)
          : const Wall(child: SizedBox.expand()),
    );
  }
}

class _BootFailed extends StatelessWidget {
  const _BootFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Wall(
      strength: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Não consegui abrir os registros.', style: text.displaySmall),
            const SizedBox(height: 12),
            Text(
              'Eles continuam no aparelho. Tente de novo ou reinicie o celular.',
              style: text.bodyLarge,
            ),
            const SizedBox(height: 24),
            PlateButton(
              label: 'Tentar de novo',
              enamel: true,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProblemNotice extends StatelessWidget {
  const _ProblemNotice({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final problem = state.problem;
      if (problem == null) return const SizedBox.shrink();
      final palette = Palette.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: palette.ink,
            elevation: 10,
            shadowColor: palette.shadow,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      problem,
                      style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                        color: palette.wallTop,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PlateButton(
                    label: 'Entendi',
                    onPressed: () => state.report(null),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
