import type { Game } from '@/domain/ledger'
import { avatarKey } from '@/domain/avatar'
import {
  ClubOfflineError,
  postClub,
  type ClubResponse,
  type ClubShareResponse,
  type GameShareResponse,
  type ShareCreateResponse,
} from '@/api'
import { sharePageUrl } from '@/links'
import { parseClub, type ClubRecord } from '@/model'
import { generatePassword } from '@/password'
import { deleteSecret, readClubCache, readSecret, storageKeys, writeClubCache, writeSecret } from '@/storage'
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import * as SplashScreen from 'expo-splash-screen'

type OpenResult = 'ok' | 'missing' | 'offline'
type CreateResult = 'ok' | 'empty' | 'name' | 'offline' | 'failed'
type WriteResult = 'ok' | 'failed'

type ClubContextValue = {
  status: 'booting' | 'signed-out' | 'ready'
  club: ClubRecord | null
  offline: boolean
  issuedPassword: string | null
  openClub: (password: string) => Promise<OpenResult>
  createClub: (name: string) => Promise<CreateResult>
  acknowledgePassword: () => Promise<void>
  refresh: () => Promise<void>
  signOut: () => Promise<void>
  saveGame: (game: Game) => Promise<WriteResult>
  deleteGame: (gameId: string) => Promise<WriteResult>
  saveAvatar: (name: string, image: string) => Promise<boolean>
  shareGame: (gameId: string) => Promise<string | null>
  shareClub: () => Promise<string | null>
  photoFor: (name: string) => string | undefined
}

const ClubContext = createContext<ClubContextValue | null>(null)

export function ClubProvider({ children }: { children: ReactNode }) {
  const [status, setStatus] = useState<ClubContextValue['status']>('booting')
  const [club, setClub] = useState<ClubRecord | null>(null)
  const [offline, setOffline] = useState(false)
  const [issuedPassword, setIssuedPassword] = useState<string | null>(null)
  const generation = useRef(0)
  const sequence = useRef(0)
  const applied = useRef(0)

  const remember = useCallback(async (next: ClubRecord, seen: number, seq?: number) => {
    if (seen !== generation.current) return
    if (seq !== undefined && seq <= applied.current) return
    applied.current = seq ?? ++sequence.current
    setClub(next)
    setOffline(false)
    setStatus('ready')
    await writeClubCache(JSON.stringify(next))
  }, [])

  useEffect(() => {
    let cancel = false
    const seen = generation.current
    const seq = ++sequence.current
    async function boot() {
      const [token, issued, cachedRaw] = await Promise.all([
        readSecret(storageKeys.token),
        readSecret(storageKeys.issued),
        readClubCache(),
      ])
      if (cancel || seen !== generation.current) return
      if (issued) setIssuedPassword(issued)
      const cached = parseClub(cachedRaw)
      if (!token) {
        setStatus('signed-out')
        return
      }
      if (cached) {
        setClub(cached)
        setStatus('ready')
      }
      try {
        const result = await postClub<ClubResponse>({ op: 'restore', token })
        if (cancel || seen !== generation.current) return
        if (!result.ok) {
          await deleteSecret(storageKeys.token)
          await writeClubCache(null)
          setClub(null)
          setStatus('signed-out')
          return
        }
        if (seq <= applied.current) return
        await remember(result.club, seen, seq)
      } catch (error) {
        if (cancel || seen !== generation.current || seq <= applied.current) return
        if (error instanceof ClubOfflineError && cached) {
          setOffline(true)
          setStatus('ready')
          return
        }
        if (!cached) setStatus('signed-out')
      }
    }
    void boot()
    return () => {
      cancel = true
    }
  }, [remember])

  useEffect(() => {
    if (status !== 'booting') void SplashScreen.hideAsync()
  }, [status])

  const openClub = useCallback(async (password: string): Promise<OpenResult> => {
    const seen = ++generation.current
    try {
      const result = await postClub<ClubResponse>({ op: 'open', readPassword: password })
      if (seen !== generation.current) return 'offline'
      if (!result.ok) return 'missing'
      await writeSecret(storageKeys.token, result.token)
      await deleteSecret(storageKeys.issued)
      setIssuedPassword(null)
      await remember(result.club, seen)
      return 'ok'
    } catch {
      return 'offline'
    }
  }, [remember])

  const createClub = useCallback(async (name: string): Promise<CreateResult> => {
    const trimmed = name.trim()
    if (!trimmed) return 'empty'
    for (let attempt = 0; attempt < 5; attempt += 1) {
      const password = generatePassword()
      const seen = ++generation.current
      try {
        const result = await postClub<ClubResponse>({
          op: 'create',
          name: trimmed,
          readPassword: password,
          writePassword: password,
          games: [],
        })
        if (seen !== generation.current) return 'failed'
        if (!result.ok) {
          if (result.reason === 'name') return 'name'
          if (result.reason === 'empty') return 'empty'
          if (result.reason === 'failed') return 'failed'
          continue
        }
        await writeSecret(storageKeys.token, result.token)
        await writeSecret(storageKeys.issued, password)
        setIssuedPassword(password)
        await remember(result.club, seen)
        return 'ok'
      } catch {
        return 'offline'
      }
    }
    return 'failed'
  }, [remember])

  const acknowledgePassword = useCallback(async () => {
    setIssuedPassword(null)
    await deleteSecret(storageKeys.issued)
  }, [])

  const refresh = useCallback(async () => {
    const token = await readSecret(storageKeys.token)
    if (!token) return
    const seen = generation.current
    const seq = ++sequence.current
    try {
      const result = await postClub<ClubResponse>({ op: 'refresh', token })
      if (seen !== generation.current || seq <= applied.current || !result.ok) return
      await remember(result.club, seen, seq)
    } catch (error) {
      if (error instanceof ClubOfflineError && seen === generation.current && seq > applied.current) setOffline(true)
    }
  }, [remember])

  const signOut = useCallback(async () => {
    generation.current += 1
    setClub(null)
    setIssuedPassword(null)
    setOffline(false)
    setStatus('signed-out')
    await deleteSecret(storageKeys.token)
    await deleteSecret(storageKeys.issued)
    await writeClubCache(null)
  }, [])

  const saveGame = useCallback(async (game: Game): Promise<WriteResult> => {
    const token = await readSecret(storageKeys.token)
    if (!token) return 'failed'
    const seen = generation.current
    try {
      const result = await postClub<ClubResponse>({ op: 'save', token, writePassword: '', game })
      if (seen !== generation.current || !result.ok) return 'failed'
      await remember(result.club, seen)
      return 'ok'
    } catch {
      return 'failed'
    }
  }, [remember])

  const deleteGame = useCallback(async (gameId: string): Promise<WriteResult> => {
    const token = await readSecret(storageKeys.token)
    if (!token) return 'failed'
    const seen = generation.current
    try {
      const result = await postClub<ClubResponse>({ op: 'delete', token, writePassword: '', gameId })
      if (seen !== generation.current || !result.ok) return 'failed'
      await remember(result.club, seen)
      return 'ok'
    } catch {
      return 'failed'
    }
  }, [remember])

  const saveAvatar = useCallback(async (name: string, image: string): Promise<boolean> => {
    const token = await readSecret(storageKeys.token)
    if (!token) return false
    const seen = generation.current
    try {
      const result = await postClub<ClubResponse>({ op: 'setAvatar', token, name, image })
      if (seen !== generation.current || !result.ok) return false
      await remember(result.club, seen)
      return true
    } catch {
      return false
    }
  }, [remember])

  const shareGame = useCallback(async (gameId: string) => {
    const token = await readSecret(storageKeys.token)
    if (!token) return null
    try {
      const result = await postClub<ShareCreateResponse>({ op: 'shareGame', token, gameId })
      return result.ok ? sharePageUrl('game', result.shareId) : null
    } catch {
      return null
    }
  }, [])

  const shareClub = useCallback(async () => {
    const token = await readSecret(storageKeys.token)
    if (!token) return null
    try {
      const result = await postClub<ShareCreateResponse>({ op: 'shareClub', token })
      return result.ok ? sharePageUrl('club', result.shareId) : null
    } catch {
      return null
    }
  }, [])

  const photoFor = useCallback((name: string) => club?.avatars?.[avatarKey(name)], [club])

  const value = useMemo<ClubContextValue>(() => ({
    status,
    club,
    offline,
    issuedPassword,
    openClub,
    createClub,
    acknowledgePassword,
    refresh,
    signOut,
    saveGame,
    deleteGame,
    saveAvatar,
    shareGame,
    shareClub,
    photoFor,
  }), [
    status,
    club,
    offline,
    issuedPassword,
    openClub,
    createClub,
    acknowledgePassword,
    refresh,
    signOut,
    saveGame,
    deleteGame,
    saveAvatar,
    shareGame,
    shareClub,
    photoFor,
  ])

  return <ClubContext.Provider value={value}>{children}</ClubContext.Provider>
}

export function useClub(): ClubContextValue {
  const value = useContext(ClubContext)
  if (!value) throw new Error('useClub must be used inside ClubProvider')
  return value
}

export async function loadShared(kind: string, shareId: string): Promise<GameShareResponse | ClubShareResponse> {
  if (kind === 'game') return postClub<GameShareResponse>({ op: 'readGameShare', shareId })
  if (kind === 'club') return postClub<ClubShareResponse>({ op: 'readClubShare', shareId })
  return { ok: false, reason: 'missing' }
}
