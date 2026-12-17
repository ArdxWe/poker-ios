import { HandTable } from '@/components/hand-table'
import { PlayerFace } from '@/components/player-face'
import { QuietButton } from '@/components/buttons'
import { loadShared } from '@/club-context'
import { readAvatarMap } from '@/domain/avatar'
import { formatSigned, standings, type Game } from '@/domain/ledger'
import { formatPlayedAt } from '@/format'
import { colors, toneColor } from '@/theme'
import { router, useLocalSearchParams } from 'expo-router'
import { useEffect, useState } from 'react'
import { ScrollView, StyleSheet, Text, View } from 'react-native'

type SharedReady = {
  clubName?: string
  photo: (name: string) => string | undefined
}

type SharedState =
  | { status: 'loading' | 'missing' | 'offline' }
  | ({ status: 'game'; game: Game } & SharedReady)
  | ({ status: 'club'; games: Game[] } & SharedReady)

export function SharedView() {
  const params = useLocalSearchParams<{ kind: string; id: string }>()
  const kind = Array.isArray(params.kind) ? params.kind[0] : params.kind
  const shareId = Array.isArray(params.id) ? params.id[0] : params.id
  const [state, setState] = useState<SharedState>({ status: 'loading' })
  const [openId, setOpenId] = useState<string | null>(null)
  const [attempt, setAttempt] = useState(0)

  useEffect(() => {
    let cancel = false
    async function load() {
      setState({ status: 'loading' })
      try {
        const result = await loadShared(kind ?? '', shareId ?? '')
        if (cancel) return
        if (!result.ok) {
          setState({ status: 'missing' })
          return
        }
        const avatars = readAvatarMap(result.avatars)
        const photo = (name: string) => avatars[name.trim().toLocaleLowerCase()]
        if ('game' in result) setState({ status: 'game', game: result.game, clubName: result.clubName, photo })
        else setState({ status: 'club', games: result.games, clubName: result.clubName, photo })
      } catch {
        if (!cancel) setState({ status: 'offline' })
      }
    }
    void load()
    return () => {
      cancel = true
    }
  }, [kind, shareId, attempt])

  if (state.status !== 'game' && state.status !== 'club') {
    const note = state.status === 'loading'
      ? 'Opening shared link…'
      : state.status === 'offline'
        ? 'Could not load this share.'
        : 'This share could not be found.'
    return (
      <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.content}>
        <Text style={styles.note}>{note}</Text>
        {state.status === 'offline' ? <QuietButton label="Try again" onPress={() => setAttempt((current) => current + 1)} /> : null}
        <QuietButton label="Open club" onPress={() => router.replace('/door')} />
      </ScrollView>
    )
  }

  const opened = state.status === 'club' && openId ? state.games.find((game) => game.id === openId) : null
  const game = state.status === 'game' ? state.game : opened

  return (
    <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.content}>
      {state.clubName ? <Text style={styles.club}>{state.clubName}</Text> : null}
      {game ? (
        <>
          {opened ? <QuietButton label="Back" onPress={() => setOpenId(null)} /> : null}
          <HandTable game={game} photoFor={state.photo} />
        </>
      ) : state.status === 'club' ? (
        <ClubShare games={state.games} photo={state.photo} onOpen={setOpenId} />
      ) : null}
      <QuietButton label="Open club" onPress={() => router.replace('/door')} />
    </ScrollView>
  )
}

function ClubShare({
  games,
  photo,
  onOpen,
}: {
  games: Game[]
  photo: (name: string) => string | undefined
  onOpen: (id: string) => void
}) {
  const ranks = standings(games)
  return (
    <>
      <View style={styles.card}>
        <Text style={styles.heading}>Ranking</Text>
        {ranks.map((row) => (
          <View key={row.name.toLocaleLowerCase()} style={styles.rank}>
            <PlayerFace name={row.name} src={photo(row.name)} />
            <Text style={styles.name} numberOfLines={1}>{row.name}</Text>
            <Text style={[styles.net, { color: toneColor(row.net) }]}>{formatSigned(row.net)}</Text>
          </View>
        ))}
      </View>
      <View style={styles.card}>
        <Text style={styles.heading}>Game history</Text>
        {games.map((game) => (
          <Text key={game.id} style={styles.link} onPress={() => onOpen(game.id)}>
            {game.title || formatPlayedAt(game.playedAt)}
          </Text>
        ))}
      </View>
    </>
  )
}

const styles = StyleSheet.create({
  content: {
    padding: 20,
    gap: 14,
  },
  note: {
    color: colors.muted,
    lineHeight: 20,
  },
  club: {
    color: colors.muted,
    fontWeight: '600',
  },
  card: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 16,
    gap: 12,
  },
  heading: {
    color: colors.ink,
    fontSize: 20,
    fontWeight: '700',
  },
  rank: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  name: {
    flex: 1,
    color: colors.ink,
    fontSize: 17,
    fontWeight: '600',
  },
  net: {
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
  link: {
    color: colors.felt,
    fontSize: 17,
    fontWeight: '600',
  },
})
