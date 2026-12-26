import 'package:material_ui/material_ui.dart';

import '../settings/settings.dart';
import '../shared/app_state.dart';
import '../shared/controls.dart';
import '../shared/theme.dart';
import '../shared/wall.dart';
import '../shared/wording.dart';
import 'checklist.dart';
import 'item_page.dart';

class ChecklistsPage extends StatelessWidget {
  const ChecklistsPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => Wall(
    strength: .5,
    light: const Rect.fromLTWH(.34, .56, .56, .26),
    child: ListenableBuilder(
      listenable: state,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Suas listas',
            trailing: PlateButton(
              label: 'Pronto',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (state.checklists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Text(
                      'Nenhuma lista ainda. Crie uma para cada tipo de saída.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                for (final checklist in state.checklists)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _ChecklistPlate(
                      checklist: checklist,
                      onPressed: () => _edit(context, checklist),
                    ),
                  ),
                const SizedBox(height: 6),
                PlateButton(
                  label: 'Criar lista',
                  enamel: true,
                  onPressed: () => _edit(
                    context,
                    Checklist(
                      id: DateTime.now().millisecondsSinceEpoch,
                      name: '',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  void _edit(BuildContext context, Checklist checklist) => Navigator.of(context)
      .push(
        pageRoute<void>(ChecklistPage(state: state, checklist: checklist)),
      );
}

String describeWeekdays(Set<int> weekdays) {
  if (weekdays.isEmpty || weekdays.length == 7) return 'qualquer dia';
  return joinNames([
    for (var day = 1; day <= 7; day++)
      if (weekdays.contains(day)) weekdayNames[day - 1],
  ]);
}

class _ChecklistPlate extends StatelessWidget {
  const _ChecklistPlate({required this.checklist, required this.onPressed});

  final Checklist checklist;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final count = checklist.items.length;
    final summary =
        '$count ${count == 1 ? 'item' : 'itens'}, ${describeWeekdays(checklist.weekdays)}';
    return Pressable(
      label: 'Editar ${checklist.name}, $summary',
      onPressed: onPressed,
      builder: (context, pressed) => PlateSurface(
        pressed: pressed,
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(checklist.name, style: text.titleLarge),
              const SizedBox(height: 4),
              Text(summary, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class ChecklistPage extends StatefulWidget {
  const ChecklistPage({super.key, required this.state, required this.checklist});

  final AppState state;
  final Checklist checklist;

  @override
  State<ChecklistPage> createState() => _ChecklistPageState();
}

class _ChecklistPageState extends State<ChecklistPage> {
  late final _name = TextEditingController(text: widget.checklist.name);
  late final _items = [...widget.checklist.items];
  late final _weekdays = {...widget.checklist.weekdays};
  late int? _leaveAt = widget.checklist.leaveAt;
  bool _deleted = false;

  bool get _existing =>
      widget.state.checklists.any((other) => other.id == widget.checklist.id);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (_deleted || (name.isEmpty && _items.isEmpty && !_existing)) return;
    widget.state.saveChecklist(
      Checklist(
        id: widget.checklist.id,
        name: name.isEmpty ? 'Sem nome' : name,
        items: _items,
        weekdays: _weekdays,
        leaveAt: _leaveAt,
      ),
    );
  }

  Future<void> _delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Palette.of(context).wallTop,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Apagar esta lista?',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text('Os itens dela somem junto. Não dá para desfazer.'),
              const SizedBox(height: 20),
              PlateButton(
                label: 'Ficar com a lista',
                enamel: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
              const SizedBox(height: 12),
              PlateButton(
                label: 'Apagar',
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ),
      ),
    );
    if (sure != true || !mounted) return;
    _deleted = await widget.state.deleteChecklist(widget.checklist.id);
    if (_deleted && mounted) Navigator.of(context).pop();
  }

  Future<void> _pickTime() async {
    final leaveAt = _leaveAt ?? 8 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: leaveAt ~/ 60, minute: leaveAt % 60),
      helpText: 'A que horas você costuma sair?',
    );
    if (picked == null || !mounted) return;
    setState(() => _leaveAt = picked.hour * 60 + picked.minute);
  }

  void _editItem(int? index) => Navigator.of(context).push(
    pageRoute<void>(
      ItemPage(
        item: index == null ? null : _items[index],
        onSaved: (item) => setState(() {
          if (index == null) {
            _items.add(item);
          } else {
            _items[index] = item;
          }
        }),
        onRemoved: index == null
            ? null
            : () => setState(() => _items.removeAt(index)),
      ),
    ),
  );

  void _move(int from, int to) =>
      setState(() => _items.insert(to, _items.removeAt(from)));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final leaveAt = _leaveAt;
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) _save();
      },
      child: Wall(
        strength: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: _existing ? 'Mudar a lista' : 'Lista nova',
              trailing: PlateButton(
                label: 'Pronto',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  TextField(
                    controller: _name,
                    style: text.bodyLarge,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 24,
                    decoration: const InputDecoration(
                      labelText: 'Nome da lista',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 28),
                  _Title('O que conferir, nesta ordem'),
                  if (_items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        'Lista vazia. Ponha primeiro o que fica longe da porta.',
                        style: text.bodyLarge,
                      ),
                    ),
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    onReorderItem: _move,
                    proxyDecorator: (child, _, _) =>
                        Material(type: MaterialType.transparency, child: child),
                    children: [
                      for (final (index, item) in _items.indexed)
                        Padding(
                          key: ObjectKey(item),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ItemPlate(
                            item: item,
                            onPressed: () => _editItem(index),
                          ),
                        ),
                    ],
                  ),
                  if (_items.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        'Segure um item para mudar de lugar.',
                        style: text.bodySmall,
                      ),
                    ),
                  PlateButton(
                    label: 'Acrescentar item',
                    enamel: true,
                    onPressed: () => _editItem(null),
                  ),
                  const SizedBox(height: 32),
                  _Title('Dias da semana'),
                  Text(
                    'A lista do dia aparece marcada no quadro. Sem dia marcado, vale para qualquer um.',
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final (index, name) in weekdayNames.indexed)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: index == 0 ? 0 : 5),
                            child: ChoicePlate(
                              label: name[0].toUpperCase(),
                              semanticLabel: name,
                              exclusive: false,
                              compact: true,
                              selected: _weekdays.contains(index + 1),
                              onPressed: () => setState(() {
                                if (!_weekdays.remove(index + 1)) {
                                  _weekdays.add(index + 1);
                                }
                              }),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  _Title('Horário de sair'),
                  Text(
                    widget.state.settings.reminder == ReminderMode.time
                        ? 'Você recebe um lembrete perto desse horário.'
                        : 'Só avisa com o lembrete por horário ligado nos ajustes.',
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: PlateButton(
                          label: leaveAt == null
                              ? 'Escolher horário'
                              : clockOfMinute(leaveAt),
                          semanticLabel: leaveAt == null
                              ? null
                              : 'Horário de sair, ${clockOfMinute(leaveAt)}. Mudar',
                          onPressed: _pickTime,
                        ),
                      ),
                      if (leaveAt != null) ...[
                        const SizedBox(width: 12),
                        PlateButton(
                          label: 'Tirar',
                          semanticLabel: 'Tirar o horário',
                          onPressed: () => setState(() => _leaveAt = null),
                        ),
                      ],
                    ],
                  ),
                  if (_existing) ...[
                    const SizedBox(height: 40),
                    PlateButton(label: 'Apagar lista', onPressed: _delete),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class _ItemPlate extends StatelessWidget {
  const _ItemPlate({required this.item, required this.onPressed});

  final ChecklistItem item;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final traits = [
      if (item.parts.isNotEmpty) joinNames(item.parts),
      if (item.room.isNotEmpty) item.room,
      if (item.critical) 'importante',
      if (item.wantsPhoto) 'com foto',
    ].join(', ');
    return Pressable(
      label: 'Editar ${item.name}, $traits',
      onPressed: onPressed,
      builder: (context, pressed) => PlateSurface(
        pressed: pressed,
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name, style: text.labelLarge),
              if (traits.isNotEmpty) Text(traits, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
