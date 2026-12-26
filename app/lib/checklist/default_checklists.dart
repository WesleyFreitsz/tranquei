import 'checklist.dart';

const _frontDoor = ChecklistItem(
  name: 'Porta da frente',
  gesture: Gesture.key,
  room: 'Entrada',
  critical: true,
);

const _livingRoomWindow = ChecklistItem(
  name: 'Janela da sala',
  gesture: Gesture.window,
  room: 'Sala',
  critical: true,
);

const _cats = ChecklistItem(
  name: 'Gatos dentro de casa',
  gesture: Gesture.cats,
  room: 'Casa toda',
  critical: true,
);

const defaultChecklists = [
  Checklist(
    id: 1,
    name: 'Trabalho',
    weekdays: {
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    },
    items: [
      _livingRoomWindow,
      _cats,
      ChecklistItem(
        name: 'No bolso',
        gesture: Gesture.pocket,
        parts: ['Chave', 'Carteira', 'Documento'],
      ),
      _frontDoor,
    ],
  ),
  Checklist(
    id: 2,
    name: 'Mercado',
    items: [
      _cats,
      ChecklistItem(
        name: 'No bolso',
        gesture: Gesture.pocket,
        parts: ['Chave', 'Carteira'],
      ),
      _frontDoor,
    ],
  ),
  Checklist(
    id: 3,
    name: 'Viagem',
    items: [
      ChecklistItem(
        name: 'Janela da sala',
        gesture: Gesture.window,
        room: 'Sala',
        critical: true,
        wantsPhoto: true,
      ),
      ChecklistItem(
        name: 'Janela do quarto',
        gesture: Gesture.window,
        room: 'Quarto',
        critical: true,
        wantsPhoto: true,
      ),
      _cats,
      ChecklistItem(
        name: 'No bolso',
        gesture: Gesture.pocket,
        parts: ['Chave', 'Carteira', 'Documento', 'Passagem'],
      ),
      ChecklistItem(
        name: 'Porta da frente',
        gesture: Gesture.key,
        room: 'Entrada',
        critical: true,
        wantsPhoto: true,
      ),
    ],
  ),
];
