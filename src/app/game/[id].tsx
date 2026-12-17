import { GameDetail } from '@/screens/game-detail'
import { useClub } from '@/club-context'
import { formatPlayedAt } from '@/format'
import { useLocalSearchParams } from 'expo-router'
import { Stack } from 'expo-router/stack'

export default function GameScreen() {
  const { id } = useLocalSearchParams<{ id: string }>()
  const gameId = Array.isArray(id) ? id[0] : id
  const { club } = useClub()
  const game = club?.games.find((item) => item.id === gameId)
  const title = game ? (game.title || formatPlayedAt(game.playedAt)) : 'Game'
  return (
    <>
      <Stack.Screen options={{ title }} />
      <GameDetail />
    </>
  )
}
