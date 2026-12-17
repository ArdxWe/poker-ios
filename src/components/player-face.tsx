import { avatarInitials } from '@/domain/avatar'
import { Image } from 'expo-image'
import { StyleSheet, Text, View } from 'react-native'
import { colors } from '@/theme'

export function PlayerFace({ name, src, size = 36 }: { name: string; src?: string; size?: number }) {
  if (src) {
    return (
      <Image
        source={{ uri: src }}
        style={{ width: size, height: size, borderRadius: size / 2 }}
        accessibilityLabel=""
      />
    )
  }
  return (
    <View style={[styles.fallback, { width: size, height: size, borderRadius: size / 2 }]}>
      <Text style={[styles.initials, { fontSize: size * 0.36 }]}>{avatarInitials(name || '?')}</Text>
    </View>
  )
}

const styles = StyleSheet.create({
  fallback: {
    backgroundColor: colors.feltSoft,
    alignItems: 'center',
    justifyContent: 'center',
  },
  initials: {
    color: colors.feltDeep,
    fontWeight: '700',
  },
})
