import { PrimaryButton, QuietButton } from '@/components/buttons'
import { PasswordField } from '@/components/password-field'
import { useClub } from '@/club-context'
import { CLUB_PASSWORD_LENGTH } from '@/password'
import { colors } from '@/theme'
import { router } from 'expo-router'
import { useState } from 'react'
import { ScrollView, StyleSheet, Text, TextInput, View } from 'react-native'

export function Door() {
  const { openClub, createClub } = useClub()
  const [creating, setCreating] = useState(false)
  const [password, setPassword] = useState('')
  const [legacy, setLegacy] = useState(false)
  const [name, setName] = useState('')
  const [message, setMessage] = useState('')
  const [pending, setPending] = useState(false)

  const joinReady = legacy ? password.trim().length > 0 : password.length === CLUB_PASSWORD_LENGTH

  async function submit() {
    if (pending) return
    setPending(true)
    setMessage('')
    try {
      if (creating) {
        const result = await createClub(name)
        if (result === 'ok') {
          router.replace('/password')
          return
        }
        if (result === 'name') setMessage('That club name is already used.')
        else if (result === 'empty') setMessage('Add a club name.')
        else if (result === 'offline') setMessage('Could not create the club. Try again.')
        else setMessage('Could not create the club. Try again.')
        return
      }
      const result = await openClub(password)
      if (result === 'ok') {
        router.replace('/club')
        return
      }
      setMessage(result === 'missing' ? 'No club for that password.' : 'Could not open the club. Try again.')
    } finally {
      setPending(false)
    }
  }

  return (
    <ScrollView
      contentInsetAdjustmentBehavior="automatic"
      keyboardShouldPersistTaps="handled"
      automaticallyAdjustKeyboardInsets
      contentContainerStyle={styles.content}
    >
      <View style={styles.switcher}>
        <Text
          accessibilityRole="button"
          onPress={() => {
            setCreating(false)
            setMessage('')
          }}
          style={[styles.switch, !creating && styles.switchOn]}
        >
          Join
        </Text>
        <Text
          accessibilityRole="button"
          onPress={() => {
            setCreating(true)
            setMessage('')
          }}
          style={[styles.switch, creating && styles.switchOn]}
        >
          Create
        </Text>
      </View>
      <View style={styles.card}>
        {creating ? (
          <>
            <Text style={styles.label}>Club name</Text>
            <TextInput
              value={name}
              onChangeText={setName}
              placeholder="Friday night"
              placeholderTextColor={colors.muted}
              style={styles.input}
              testID="club-name"
            />
            <Text style={styles.note}>We'll generate a six-digit password for your club.</Text>
          </>
        ) : (
          <>
            <Text style={styles.label}>Club password</Text>
            <PasswordField value={password} onChange={setPassword} legacy={legacy} />
          </>
        )}
        {message ? <Text style={styles.alert}>{message}</Text> : null}
        <PrimaryButton
          label={pending ? (creating ? 'Creating club…' : 'Joining club…') : (creating ? 'Create club' : 'Join club')}
          onPress={() => void submit()}
          disabled={pending || (creating ? name.trim().length === 0 : !joinReady)}
          testID={creating ? 'create-club' : 'join-club'}
        />
        {creating ? null : (
          <QuietButton
            label={legacy ? 'Use a six-digit password' : 'Use an older password'}
            onPress={() => {
              setLegacy((current) => !current)
              setPassword('')
              setMessage('')
            }}
          />
        )}
      </View>
    </ScrollView>
  )
}

const styles = StyleSheet.create({
  content: {
    padding: 20,
    gap: 16,
  },
  switcher: {
    flexDirection: 'row',
    backgroundColor: colors.card,
    borderRadius: 12,
    padding: 4,
  },
  switch: {
    flex: 1,
    textAlign: 'center',
    paddingVertical: 10,
    borderRadius: 10,
    color: colors.muted,
    fontWeight: '700',
    overflow: 'hidden',
  },
  switchOn: {
    backgroundColor: colors.felt,
    color: colors.white,
  },
  card: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 16,
    gap: 12,
  },
  label: {
    color: colors.ink,
    fontWeight: '600',
  },
  input: {
    height: 48,
    borderRadius: 10,
    backgroundColor: colors.field,
    borderWidth: 1,
    borderColor: colors.line,
    paddingHorizontal: 14,
    color: colors.ink,
    fontSize: 17,
  },
  note: {
    color: colors.muted,
    lineHeight: 20,
  },
  alert: {
    color: colors.danger,
    lineHeight: 20,
  },
})
