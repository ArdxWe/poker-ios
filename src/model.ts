import type { AvatarMap } from '@/domain/avatar'
import type { Game } from '@/domain/ledger'

export type ClubRecord = {
  id: string
  name: string
  readHash: string
  writeHash: string
  readerId: string
  writerId: string
  games: Game[]
  avatars?: AvatarMap
}

export function parseClub(raw: string | null): ClubRecord | null {
  if (!raw) return null
  try {
    const parsed: unknown = JSON.parse(raw)
    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) return null
    const club = parsed as ClubRecord
    if (typeof club.name !== 'string' || !club.name || !Array.isArray(club.games)) return null
    if (typeof club.id !== 'string' || typeof club.readHash !== 'string') return null
    return club
  } catch {
    return null
  }
}
