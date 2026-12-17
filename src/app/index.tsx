import { useClub } from '@/club-context'
import { colors } from '@/theme'
import { router } from 'expo-router'
import { useEffect } from 'react'
import { StyleSheet, Text, View } from 'react-native'

export default function BootScreen() {
  const { status, issuedPassword } = useClub()

  useEffect(() => {
    if (status === 'booting') return
    if (issuedPassword) {
      router.replace('/password')
      return
    }
    router.replace(status === 'ready' ? '/club' : '/door')
  }, [status, issuedPassword])

  return (
    <View style={styles.boot}>
      <Text style={styles.title}>Poker Club</Text>
      <Text style={styles.note}>Opening club…</Text>
    </View>
  )
}

const styles = StyleSheet.create({
  boot: {
    flex: 1,
    backgroundColor: colors.feltDeep,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
  },
  title: {
    color: colors.paper,
    fontSize: 28,
    fontWeight: '700',
  },
  note: {
    color: colors.paper,
    opacity: 0.8,
  },
})
