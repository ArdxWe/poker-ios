import { HandTable } from '@/components/hand-table'
import { QuietButton } from '@/components/buttons'
import { useClub } from '@/club-context'
import { formatPlayedAt } from '@/format'
import { presentShare } from '@/share-sheet'
import { colors } from '@/theme'
import { router, useLocalSearchParams } from 'expo-router'
import { useState } from 'react'
import { Alert, ScrollView, StyleSheet, Text } from 'react-native'

export function GameDetail() {
  const { id } = useLocalSearchParams<{ id: string }>()
  const gameId = Array.isArray(id) ? id[0] : id
  const { club, shareGame, deleteGame, photoFor } = useClub()
  const [notice, setNotice] = useState('')
  const game = club?.games.find((item) => item.id === gameId) ?? null

  if (!game) {
    return (
      <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.content}>
        <Text style={styles.note}>This game is not in the club.</Text>
      </ScrollView>
    )
  }

  const title = game.title || formatPlayedAt(game.playedAt)

  return (
    <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.content}>
      <HandTable game={game} photoFor={photoFor} />
      {notice ? <Text style={styles.note}>{notice}</Text> : null}
      <QuietButton
        label="Share"
        onPress={() => {
          void shareGame(game.id).then(async (url) => {
            if (!url) {
              setNotice('Could not create a share link.')
              return
            }
            await presentShare(url)
            setNotice('Link copied.')
          })
        }}
      />
      <QuietButton
        label="Remove"
        destructive
        onPress={() => {
          Alert.alert('Remove game', `Remove ${title}?`, [
            { text: 'Cancel', style: 'cancel' },
            {
              text: 'Remove',
              style: 'destructive',
              onPress: () => {
                void deleteGame(game.id).then((result) => {
                  if (result === 'ok') router.back()
                  else setNotice('Could not remove that game.')
                })
              },
            },
          ])
        }}
      />
    </ScrollView>
  )
}

const styles = StyleSheet.create({
  content: {
    padding: 20,
    gap: 12,
  },
  note: {
    color: colors.muted,
    lineHeight: 20,
  },
})
