import { PrimaryButton, QuietButton } from '@/components/buttons'
import { useClub } from '@/club-context'
import { colors } from '@/theme'
import * as Clipboard from 'expo-clipboard'
import { router } from 'expo-router'
import { useState } from 'react'
import { ScrollView, StyleSheet, Text, View } from 'react-native'

export function PasswordScreen() {
  const { issuedPassword, acknowledgePassword, club } = useClub()
  const [copied, setCopied] = useState(false)
  const password = issuedPassword ?? ''

  async function enter() {
    await acknowledgePassword()
    router.replace('/club')
  }

  return (
    <ScrollView contentInsetAdjustmentBehavior="automatic" contentContainerStyle={styles.content}>
      <View style={styles.card}>
        <Text style={styles.code} selectable testID="issued-password">{password}</Text>
        <QuietButton
          label={copied ? 'Copied' : 'Copy'}
          onPress={() => {
            void Clipboard.setStringAsync(password).then(() => setCopied(true))
          }}
        />
        <Text style={styles.note}>Save this password. Anyone with it can join and edit games{club ? ` in ${club.name}` : ''}.</Text>
        <PrimaryButton label="Enter club" onPress={() => void enter()} testID="enter-club" />
      </View>
    </ScrollView>
  )
}

const styles = StyleSheet.create({
  content: {
    padding: 20,
  },
  card: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 20,
    gap: 8,
    alignItems: 'flex-start',
  },
  code: {
    color: colors.ink,
    fontSize: 40,
    fontWeight: '700',
    letterSpacing: 6,
    fontVariant: ['tabular-nums'],
  },
  note: {
    color: colors.muted,
    lineHeight: 22,
    marginBottom: 8,
  },
})
