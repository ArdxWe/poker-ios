import { PrimaryButton, QuietButton } from '@/components/buttons'
import { PlayerFace } from '@/components/player-face'
import { useClub } from '@/club-context'
import { formatSigned, standings } from '@/domain/ledger'
import { formatPlayedAt } from '@/format'
import { presentShare } from '@/share-sheet'
import { colors, toneColor } from '@/theme'
import { router, useFocusEffect } from 'expo-router'
import { useCallback, useState } from 'react'
import { Alert, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native'

export function ClubHome() {
  const { club, offline, refresh, signOut, deleteGame, shareClub, shareGame, photoFor } = useClub()
  const [notice, setNotice] = useState('')
  const games = [...(club?.games ?? [])].sort((left, right) => right.playedAt.localeCompare(left.playedAt))
  const ranks = standings(games)

  useFocusEffect(useCallback(() => {
    void refresh()
  }, [refresh]))

  async function share(url: Promise<string | null>) {
    setNotice('')
    const link = await url
    if (!link) {
      setNotice('Could not create a share link.')
      return
    }
    await presentShare(link)
    setNotice('Link copied.')
  }

  function confirmRemove(id: string, title: string) {
    Alert.alert('Remove game', `Remove ${title}?`, [
      { text: 'Cancel', style: 'cancel' },
      {
        text: 'Remove',
        style: 'destructive',
        onPress: () => {
          void deleteGame(id).then((result) => {
            if (result !== 'ok') setNotice('Could not remove that game.')
          })
        },
      },
    ])
  }

  if (!club) {
    return (
      <View style={styles.center}>
        <Text style={styles.note}>Opening club…</Text>
      </View>
    )
  }

  return (
    <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.content}>
      {offline ? <Text style={styles.note}>Could not reach the server. Showing the last saved games.</Text> : null}
      {notice ? <Text style={styles.note}>{notice}</Text> : null}
      <PrimaryButton label="New game" testID="new-game" onPress={() => router.push('/game/new')} />
      <Pressable
        accessibilityRole="button"
        testID="saved-players"
        onPress={() => router.push('/saved-players')}
        style={styles.directory}
      >
        <Text style={styles.directoryTitle}>Saved players</Text>
        <Text style={styles.directoryCount}>{ranks.length === 0 ? 'None yet' : String(ranks.length)}</Text>
      </Pressable>
      <View style={styles.tools}>
        <QuietButton label="Share" onPress={() => void share(shareClub())} />
        <QuietButton
          label="Switch club"
          onPress={() => {
            void signOut().then(() => router.replace('/door'))
          }}
        />
      </View>
      {games.length === 0 ? (
        <View style={styles.empty}>
          <Text style={styles.emptyMark}>♣</Text>
          <Text style={styles.emptyTitle}>No games yet</Text>
        </View>
      ) : (
        <>
          <View style={styles.card}>
            <Text style={styles.heading}>Ranking</Text>
            {ranks.map((row) => (
              <View key={row.name.toLocaleLowerCase()} style={styles.rank}>
                <PlayerFace name={row.name} src={photoFor(row.name)} />
                <Text style={styles.rankName} numberOfLines={1}>{row.name}</Text>
                <Text style={styles.games}>{row.games}</Text>
                <Text style={[styles.net, { color: toneColor(row.net) }]}>{formatSigned(row.net)}</Text>
              </View>
            ))}
          </View>
          <View style={styles.card}>
            <Text style={styles.heading}>Game history</Text>
            {games.map((game) => {
              const title = game.title || formatPlayedAt(game.playedAt)
              return (
                <View key={game.id} style={styles.history}>
                  <Text style={styles.historyTitle} onPress={() => router.push(`/game/${game.id}`)}>{title}</Text>
                  {game.title ? <Text style={styles.when}>{formatPlayedAt(game.playedAt)}</Text> : null}
                  <View style={styles.tools}>
                    <QuietButton label="Share" onPress={() => void share(shareGame(game.id))} />
                    <QuietButton label="Remove" destructive onPress={() => confirmRemove(game.id, title)} />
                  </View>
                </View>
              )
            })}
          </View>
        </>
      )}
    </ScrollView>
  )
}

const styles = StyleSheet.create({
  content: {
    padding: 20,
    gap: 16,
  },
  center: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  note: {
    color: colors.muted,
    lineHeight: 20,
  },
  tools: {
    flexDirection: 'row',
    justifyContent: 'flex-end',
  },
  directory: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    backgroundColor: colors.card,
    borderRadius: 16,
    paddingHorizontal: 16,
    paddingVertical: 14,
  },
  directoryTitle: {
    color: colors.ink,
    fontSize: 17,
    fontWeight: '700',
  },
  directoryCount: {
    color: colors.felt,
    fontWeight: '700',
  },
  empty: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 32,
    alignItems: 'center',
    gap: 8,
  },
  emptyMark: {
    color: colors.felt,
    fontSize: 36,
  },
  emptyTitle: {
    color: colors.ink,
    fontSize: 20,
    fontWeight: '700',
  },
  card: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 16,
    gap: 14,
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
  rankName: {
    flex: 1,
    color: colors.ink,
    fontSize: 17,
    fontWeight: '600',
  },
  games: {
    color: colors.muted,
    fontVariant: ['tabular-nums'],
    width: 28,
    textAlign: 'right',
  },
  net: {
    width: 88,
    textAlign: 'right',
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
  history: {
    gap: 2,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.line,
    paddingTop: 12,
  },
  historyTitle: {
    color: colors.ink,
    fontSize: 17,
    fontWeight: '600',
  },
  when: {
    color: colors.muted,
    fontSize: 13,
  },
})
