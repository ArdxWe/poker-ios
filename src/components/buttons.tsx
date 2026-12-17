import * as Haptics from 'expo-haptics'
import { Pressable, StyleSheet, Text, type StyleProp, type ViewStyle } from 'react-native'
import { colors } from '@/theme'

export function tapLight() {
  if (process.env.EXPO_OS === 'ios') void Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light)
}

export function PrimaryButton({
  label,
  onPress,
  disabled,
  testID,
}: {
  label: string
  onPress: () => void
  disabled?: boolean
  testID?: string
}) {
  return (
    <Pressable
      accessibilityRole="button"
      testID={testID}
      disabled={disabled}
      onPress={() => {
        tapLight()
        onPress()
      }}
      style={({ pressed }) => [styles.primary, pressed && styles.pressed, disabled && styles.disabled]}
    >
      <Text style={styles.primaryLabel}>{label}</Text>
    </Pressable>
  )
}

export function QuietButton({
  label,
  onPress,
  destructive,
  disabled,
  style,
}: {
  label: string
  onPress: () => void
  destructive?: boolean
  disabled?: boolean
  style?: StyleProp<ViewStyle>
}) {
  return (
    <Pressable
      accessibilityRole="button"
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => [styles.quiet, pressed && styles.pressed, disabled && styles.disabled, style]}
    >
      <Text style={[styles.quietLabel, destructive && styles.destructive]}>{label}</Text>
    </Pressable>
  )
}

const styles = StyleSheet.create({
  primary: {
    backgroundColor: colors.felt,
    borderRadius: 12,
    minHeight: 48,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 16,
  },
  primaryLabel: {
    color: colors.white,
    fontSize: 17,
    fontWeight: '700',
  },
  quiet: {
    minHeight: 44,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 10,
  },
  quietLabel: {
    color: colors.felt,
    fontSize: 16,
    fontWeight: '600',
  },
  destructive: {
    color: colors.danger,
  },
  pressed: {
    opacity: 0.72,
  },
  disabled: {
    opacity: 0.42,
  },
})
