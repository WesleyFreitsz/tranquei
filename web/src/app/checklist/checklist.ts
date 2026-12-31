export type Gesture = 'key' | 'window' | 'pocket' | 'cats';

export interface ChecklistItem {
  readonly name: string;
  readonly gesture: Gesture;
  readonly room: string;
  readonly critical: boolean;
  readonly parts: readonly string[];
}

export interface Checklist {
  readonly name: string;
  readonly items: readonly ChecklistItem[];
}

export const LIVING_ROOM_WINDOW: ChecklistItem = {
  name: 'Janela da sala',
  gesture: 'window',
  room: 'Sala',
  critical: true,
  parts: [],
};

export const CATS: ChecklistItem = {
  name: 'Gatos',
  gesture: 'cats',
  room: 'Casa toda',
  critical: true,
  parts: ['Mia', 'Tom'],
};

export const POCKET: ChecklistItem = {
  name: 'No bolso',
  gesture: 'pocket',
  room: '',
  critical: false,
  parts: ['Chave', 'Carteira', 'Documento'],
};

export const FRONT_DOOR: ChecklistItem = {
  name: 'Porta da frente',
  gesture: 'key',
  room: 'Entrada',
  critical: true,
  parts: [],
};

export const WORK: Checklist = {
  name: 'Trabalho',
  items: [LIVING_ROOM_WINDOW, CATS, POCKET, FRONT_DOOR],
};
