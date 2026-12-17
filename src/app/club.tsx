import { useClub } from '@/club-context'
import { ClubHome } from '@/screens/club-home'
import { router } from 'expo-router'
import { Stack } from 'expo-router/stack'
import { useEffect } from 'react'

export default function ClubScreen() {
  const { status, club, issuedPassword } = useClub()

  useEffect(() => {
    if (status === 'booting') return
    if (issuedPassword) {
      router.replace('/password')
      return
    }
    if (status === 'signed-out') router.replace('/door')
  }, [status, issuedPassword])

  return (
    <>
      <Stack.Screen options={{ title: club?.name ?? 'Poker Club' }} />
      <ClubHome />
    </>
  )
}
