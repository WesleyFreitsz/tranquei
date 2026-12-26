import 'package:material_ui/material_ui.dart';

import '../shared/controls.dart';
import '../shared/wall.dart';
import 'checklist.dart';

const _gestureNames = {
  Gesture.key: 'Girar a chave',
  Gesture.window: 'Puxar a janela',
  Gesture.pocket: 'Guardar no bolso',
  Gesture.cats: 'Contar os bichos',
};

class ItemPage extends StatefulWidget {
  const ItemPage({super.key, this.item, required this.onSaved, this.onRemoved});

  final ChecklistItem? item;
  final ValueChanged<ChecklistItem> onSaved;
  final VoidCallback? onRemoved;

  @override
  State<ItemPage> createState() => _ItemPageState();
}

class _ItemPageState extends State<ItemPage> {
  late final _name = TextEditingController(text: widget.item?.name);
  late final _room = TextEditingController(text: widget.item?.room);
  late final _parts = TextEditingController(
    text: widget.item?.parts.join(', '),
  );
  late Gesture _gesture = widget.item?.gesture ?? Gesture.key;
  late bool _critical = widget.item?.critical ?? false;
  late bool _wantsPhoto = widget.item?.wantsPhoto ?? false;
  bool _removed = false;

  bool get _hasParts =>
      _gesture == Gesture.pocket || _gesture == Gesture.cats;

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    _parts.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (_removed || name.isEmpty) return;
    widget.onSaved(
      ChecklistItem(
        name: name,
        gesture: _gesture,
        room: _room.text.trim(),
        critical: _critical,
        wantsPhoto: _wantsPhoto,
        parts: [
          if (_hasParts)
            for (final part in _parts.text.split(','))
              if (part.trim().isNotEmpty) part.trim(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final onRemoved = widget.onRemoved;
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
              title: widget.item == null ? 'Item novo' : 'Mudar o item',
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
                    maxLength: 32,
                    decoration: const InputDecoration(
                      labelText: 'O que conferir',
                      helperText: 'Por exemplo, Porta dos fundos.',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _room,
                    style: text.bodyLarge,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 24,
                    decoration: const InputDecoration(
                      labelText: 'Cômodo (se quiser)',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 28),
                  Semantics(
                    header: true,
                    child: Text(
                      'Gesto para confirmar',
                      style: text.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final MapEntry(key: gesture, value: name)
                      in _gestureNames.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ChoicePlate(
                        label: name,
                        selected: _gesture == gesture,
                        onPressed: () => setState(() => _gesture = gesture),
                      ),
                    ),
                  if (_hasParts) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _parts,
                      style: text.bodyLarge,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 80,
                      decoration: InputDecoration(
                        labelText: _gesture == Gesture.cats
                            ? 'Nome de cada bicho'
                            : 'O que vai no bolso',
                        helperText:
                            'Separe por vírgula. Cada um é confirmado sozinho.',
                        counterText: '',
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  WallSwitch(
                    label: 'Importante',
                    help: 'Entra no lembrete e pede certeza para pular.',
                    value: _critical,
                    onChanged: (value) => setState(() => _critical = value),
                  ),
                  WallSwitch(
                    label: 'Pedir foto',
                    help: 'A foto fica só no celular e se apaga sozinha.',
                    value: _wantsPhoto,
                    onChanged: (value) => setState(() => _wantsPhoto = value),
                  ),
                  if (onRemoved != null) ...[
                    const SizedBox(height: 28),
                    PlateButton(
                      label: 'Tirar da lista',
                      onPressed: () {
                        _removed = true;
                        onRemoved();
                        Navigator.of(context).pop();
                      },
                    ),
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
