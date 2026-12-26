import 'package:tranquei/checklist/checklist.dart';

const window = ChecklistItem(
  name: 'Janela da sala',
  gesture: Gesture.window,
  room: 'Sala',
  critical: true,
  wantsPhoto: true,
);
const cats = ChecklistItem(
  name: 'Gatos',
  gesture: Gesture.cats,
  critical: true,
  parts: ['Mia', 'Tom'],
);
const pocket = ChecklistItem(
  name: 'No bolso',
  gesture: Gesture.pocket,
  parts: ['Chave', 'Carteira', 'Documento'],
);
const door = ChecklistItem(
  name: 'Porta da frente',
  gesture: Gesture.key,
  room: 'Entrada',
  critical: true,
);

const work = Checklist(
  id: 1,
  name: 'Trabalho',
  items: [window, cats, pocket, door],
  weekdays: {1, 2, 3, 4, 5},
  leaveAt: 8 * 60 + 15,
);
const market = Checklist(id: 2, name: 'Mercado', items: [pocket, door]);

DateTime monday(int hour, [int minute = 0]) =>
    DateTime(2026, 12, 21, hour, minute);
