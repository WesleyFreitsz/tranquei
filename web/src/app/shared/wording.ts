const WEEKDAYS = ['domingo', 'segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado'];

const twoDigits = (value: number): string => String(value).padStart(2, '0');

export function joinNames(names: readonly string[]): string {
  return names.length < 2 ? names.join('') : `${names.slice(0, -1).join(', ')} e ${names.at(-1)}`;
}

export function clock(at: Date): string {
  return `${twoDigits(at.getHours())}h${twoDigits(at.getMinutes())}`;
}

export function sameDay(a: Date, b: Date): boolean {
  return a.toDateString() === b.toDateString();
}

export function whenItWas(at: Date, now: Date): string {
  if (sameDay(at, now)) return `às ${clock(at)}`;
  if (sameDay(at, new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1))) {
    return `ontem, às ${clock(at)}`;
  }
  const date = `${twoDigits(at.getDate())}/${twoDigits(at.getMonth() + 1)}`;
  return `${WEEKDAYS[at.getDay()]}, ${date}, às ${clock(at)}`;
}
