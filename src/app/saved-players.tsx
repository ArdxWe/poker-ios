import { useClub } from '@/club-context'
import { SavedPlayers } from '@/screens/saved-players'
import { router } from 'expo-router'
import { useEffect } from 'react'

export default function SavedPlayersScreen() {
  const { status, issuedPassword } = useClub()

  useEffect(() => {
    if (status === 'booting') return
    if (issuedPassword) {
      router.replace('/password')
      return
    }
    if (status === 'signed-out') router.replace('/door')
  }, [status, issuedPassword])

  return <SavedPlayers />
}
