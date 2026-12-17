export const colors = {
  felt: '#305786',
  feltDeep: '#203b60',
  feltSoft: '#e8eef7',
  paper: '#e8dece',
  card: '#f5ecdc',
  field: '#fff6e7',
  ink: '#232c3b',
  muted: '#566273',
  line: '#d8c9b4',
  danger: '#b42318',
  gain: '#b42318',
  loss: '#157a45',
  white: '#fffdf8',
}

export function toneColor(value: number | null): string {
  if (value === null || value === 0) return colors.muted
  return value > 0 ? colors.gain : colors.loss
}
