import { API_URL } from '@/links'
import type { ClubRecord } from '@/model'
import type { Game } from '@/domain/ledger'

export class ClubOfflineError extends Error {
  constructor() {
    super('offline')
    this.name = 'ClubOfflineError'
  }
}

export type ClubResponse =
  | { ok: true; token: string; club: ClubRecord }
  | { ok: false; reason: string }

export type ShareCreateResponse = { ok: true; shareId: string } | { ok: false; reason: string }

export type GameShareResponse =
  | { ok: true; game: Game; clubName?: string; avatars?: ClubRecord['avatars'] }
  | { ok: false; reason: string }

export type ClubShareResponse =
  | { ok: true; games: Game[]; clubName?: string; avatars?: ClubRecord['avatars'] }
  | { ok: false; reason: string }

export async function postClub<Result>(body: unknown): Promise<Result> {
  let response: Response
  try {
    response = await fetch(API_URL, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(body),
    })
  } catch {
    throw new ClubOfflineError()
  }
  if (!response.ok) throw new ClubOfflineError()
  return response.json() as Promise<Result>
}
