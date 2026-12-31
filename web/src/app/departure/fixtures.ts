import { type Checklist, FRONT_DOOR, POCKET } from '../checklist/checklist';

export const MARKET: Checklist = { name: 'Mercado', items: [POCKET, FRONT_DOOR] };

export const monday = (hour: number, minute = 0): Date => new Date(2026, 11, 21, hour, minute);
