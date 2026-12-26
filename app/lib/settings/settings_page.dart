import 'package:material_ui/material_ui.dart';

import '../departure/photo_retention.dart';
import '../shared/app_state.dart';
import '../shared/controls.dart';
import '../shared/wall.dart';
import 'settings.dart';

const _reminderNames = {
  ReminderMode.off: 'Desligado',
  ReminderMode.time: 'Por horário',
  ReminderMode.place: 'Ao me afastar de casa',
};

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _explainingPlace = false;
  bool _busy = false;

  Future<void> _remindBy(ReminderMode mode) async {
    setState(() => _busy = true);
    final changed = await widget.state.remindBy(mode);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (changed) _explainingPlace = false;
    });
  }

  void _choose(ReminderMode mode) {
    if (_busy) return;
    if (mode == ReminderMode.place) {
      setState(() => _explainingPlace = true);
    } else {
      setState(() => _explainingPlace = false);
      _remindBy(mode);
    }
  }

  @override
  Widget build(BuildContext context) => Wall(
    strength: .5,
    light: const Rect.fromLTWH(.5, .03, .42, .2),
    child: ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final text = Theme.of(context).textTheme;
        final settings = widget.state.settings;
        final reminder = _explainingPlace
            ? ReminderMode.place
            : settings.reminder;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: 'Ajustes',
              trailing: PlateButton(
                label: 'Pronto',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Semantics(
                    header: true,
                    child: Text('Lembrete de saída', style: text.titleLarge),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Avisa quando você sai sem conferir, enquanto ainda dá para voltar.',
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  for (final MapEntry(key: mode, value: name)
                      in _reminderNames.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ChoicePlate(
                        label: name,
                        selected: reminder == mode,
                        onPressed: () => _choose(mode),
                      ),
                    ),
                  const SizedBox(height: 4),
                  if (_explainingPlace) ...[
                    Text(
                      _busy
                          ? 'Procurando a sua posição. Pode levar meio minuto.'
                          : 'Para isso o celular vai pedir a sua localização o tempo todo. '
                                'O Tranquei usa para uma coisa só: perceber que você saiu de casa. '
                                'A posição da casa fica gravada neste aparelho e não vai para lugar nenhum.',
                      style: text.bodyLarge,
                    ),
                    const SizedBox(height: 14),
                    PlateButton(
                      label: 'Estou em casa, pode ligar',
                      enamel: true,
                      onPressed: _busy
                          ? null
                          : () => _remindBy(ReminderMode.place),
                    ),
                    const SizedBox(height: 10),
                    PlateButton(
                      label: 'Agora não',
                      onPressed: _busy
                          ? null
                          : () => setState(() => _explainingPlace = false),
                    ),
                  ] else
                    Text(switch (settings.reminder) {
                      ReminderMode.off => 'Nenhum aviso.',
                      ReminderMode.time =>
                        'O horário é escolhido em cada lista. O aviso pode atrasar alguns minutos.',
                      ReminderMode.place =>
                        'Avisa a uns 120 metros de casa. Mudou de casa? Escolha de novo quando estiver nela.',
                    }, style: text.bodyMedium),
                  const SizedBox(height: 34),
                  Semantics(
                    header: true,
                    child: Text('Fotos', style: text.titleLarge),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ficam na pasta privada do app, fora da galeria, e se apagam sozinhas depois de:',
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (final days in photoRetentionDays)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: days == photoRetentionDays.first ? 0 : 10,
                            ),
                            child: ChoicePlate(
                              label: days == 1 ? '1 dia' : '$days dias',
                              selected: settings.photoDays == days,
                              onPressed: () => widget.state.keepPhotosFor(days),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 34),
                  Semantics(
                    header: true,
                    child: Text('Só no seu celular', style: text.titleLarge),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Não tem conta, servidor nem medição de uso. Fica gravada só a última saída.',
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  PlateButton(
                    label: 'Ver licenças',
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: 'Tranquei',
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Projeto de portfólio, sem fins comerciais.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
