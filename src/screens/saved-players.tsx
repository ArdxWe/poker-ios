import { PlayerFace } from '@/components/player-face'
import { useClub } from '@/club-context'
import { formatSigned, playerGames, savedPlayers } from '@/domain/ledger'
import { formatPlayedAt } from '@/format'
import { colors, toneColor } from '@/theme'
import { router, useFocusEffect } from 'expo-router'
import { useCallback, useState } from 'react'
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native'

export function SavedPlayers() {
  const { club, refresh, photoFor } = useClub()
  const [openName, setOpenName] = useState<string | null>(null)
  const players = savedPlayers(club?.games ?? [])

  useFocusEffect(useCallback(() => {
    void refresh()
  }, [refresh]))

  if (!club) {
    return (
      <View style={styles.center}>
        <Text style={styles.note}>Opening club…</Text>
      </View>
    )
  }

  if (players.length === 0) {
    return (
      <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.content}>
        <View style={styles.empty}>
          <Text style={styles.emptyTitle}>No saved players yet</Text>
          <Text style={styles.note}>Players stay here after you record a game.</Text>
        </View>
      </ScrollView>
    )
  }

  return (
    <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.content}>
      <Text style={styles.note}>People who have already played in this club.</Text>
      {players.map((player) => {
        const key = player.name.toLocaleLowerCase()
        const open = openName === key
        const games = open ? playerGames(player.name, club.games) : []
        return (
          <View key={key} style={styles.card}>
            <Pressable
              accessibilityRole="button"
              accessibilityState={{ expanded: open }}
              testID={`saved-player-${player.name}`}
              onPress={() => setOpenName(open ? null : key)}
              style={styles.row}
            >
              <PlayerFace name={player.name} src={photoFor(player.name)} />
              <View style={styles.identity}>
                <Text style={styles.name} numberOfLines={1}>{player.name}</Text>
                <Text style={styles.meta}>{player.games} {player.games === 1 ? 'game' : 'games'}</Text>
              </View>
              <Text style={[styles.net, { color: toneColor(player.net) }]}>{formatSigned(player.net)}</Text>
            </Pressable>
            {open ? games.map((game) => (
              <Pressable
                key={game.id}
                accessibilityRole="button"
                onPress={() => router.push(`/game/${game.id}`)}
                style={styles.game}
              >
                <View style={styles.identity}>
                  <Text style={styles.gameTitle}>{game.title || formatPlayedAt(game.playedAt)}</Text>
                  {game.title ? <Text style={styles.meta}>{formatPlayedAt(game.playedAt)}</Text> : null}
                </View>
                <Text style={[styles.gameNet, { color: toneColor(game.net) }]}>{formatSigned(game.net)}</Text>
              </Pressable>
            )) : null}
          </View>
        )
      })}
    </ScrollView>
  )
}

const styles = StyleSheet.create({
  content: {
    padding: 20,
    gap: 12,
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
  empty: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 28,
    gap: 8,
  },
  emptyTitle: {
    color: colors.ink,
    fontSize: 20,
    fontWeight: '700',
  },
  card: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 14,
    gap: 10,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  identity: {
    flex: 1,
    gap: 2,
  },
  name: {
    color: colors.ink,
    fontSize: 17,
    fontWeight: '700',
  },
  meta: {
    color: colors.muted,
    fontSize: 13,
  },
  net: {
    fontSize: 17,
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
  game: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.line,
    paddingTop: 10,
  },
  gameTitle: {
    color: colors.felt,
    fontSize: 16,
    fontWeight: '600',
  },
  gameNet: {
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
})
