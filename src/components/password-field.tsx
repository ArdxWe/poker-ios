import { CLUB_PASSWORD_LENGTH } from '@/password'
import { colors } from '@/theme'
import { StyleSheet, Text, TextInput, View } from 'react-native'

export function PasswordField({
  value,
  onChange,
  legacy,
}: {
  value: string
  onChange: (value: string) => void
  legacy: boolean
}) {
  if (legacy) {
    return (
      <TextInput
        value={value}
        onChangeText={onChange}
        secureTextEntry
        autoCapitalize="none"
        autoCorrect={false}
        textContentType="password"
        placeholder="Club password"
        placeholderTextColor={colors.muted}
        style={styles.legacy}
        testID="club-password"
      />
    )
  }

  const active = Math.min(value.length, CLUB_PASSWORD_LENGTH - 1)
  return (
    <View>
      <View style={styles.slots} pointerEvents="none">
        {Array.from({ length: CLUB_PASSWORD_LENGTH }, (_, index) => (
          <View key={index} style={[styles.slot, index === active && value.length < CLUB_PASSWORD_LENGTH ? styles.slotActive : null]}>
            <Text style={styles.dot}>{index < value.length ? '●' : ''}</Text>
          </View>
        ))}
      </View>
      <TextInput
        value={value}
        onChangeText={(text) => onChange(text.replace(/\D/g, '').slice(0, CLUB_PASSWORD_LENGTH))}
        keyboardType="number-pad"
        maxLength={CLUB_PASSWORD_LENGTH}
        secureTextEntry
        textContentType="password"
        autoComplete="password"
        accessibilityLabel="Club password"
        style={styles.overlay}
        testID="club-password"
      />
    </View>
  )
}

const styles = StyleSheet.create({
  slots: {
    flexDirection: 'row',
    gap: 8,
  },
  slot: {
    flex: 1,
    height: 52,
    borderRadius: 10,
    backgroundColor: colors.field,
    borderWidth: 1,
    borderColor: colors.line,
    alignItems: 'center',
    justifyContent: 'center',
  },
  slotActive: {
    borderColor: colors.felt,
  },
  dot: {
    color: colors.ink,
    fontSize: 18,
  },
  overlay: {
    ...StyleSheet.absoluteFill,
    color: 'transparent',
  },
  legacy: {
    height: 52,
    borderRadius: 10,
    backgroundColor: colors.field,
    borderWidth: 1,
    borderColor: colors.line,
    paddingHorizontal: 14,
    color: colors.ink,
    fontSize: 17,
  },
})
