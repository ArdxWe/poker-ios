export const SITE_ORIGIN = process.env.EXPO_PUBLIC_SITE_ORIGIN ?? 'https://ardxwe-table.netlify.app'
export const API_URL = process.env.EXPO_PUBLIC_API_URL ?? `${SITE_ORIGIN}/api/club`

export function sharePageUrl(kind: 'game' | 'club', shareId: string, origin = SITE_ORIGIN): string {
  return `${origin}/#${kind === 'club' ? 'cs' : 's'}=${shareId}`
}
