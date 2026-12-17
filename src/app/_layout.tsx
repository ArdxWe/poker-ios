import { ClubProvider } from '@/club-context'
import { colors } from '@/theme'
import { Stack } from 'expo-router/stack'
import * as SplashScreen from 'expo-splash-screen'
import { StatusBar } from 'expo-status-bar'

SplashScreen.preventAutoHideAsync()

export default function RootLayout() {
  return (
    <ClubProvider>
      <StatusBar style="light" />
      <Stack
        screenOptions={{
          headerStyle: { backgroundColor: colors.feltDeep },
          headerTintColor: colors.paper,
          headerTitleStyle: { fontWeight: '700', color: colors.paper },
          headerShadowVisible: false,
          contentStyle: { backgroundColor: colors.paper },
        }}
      >
        <Stack.Screen name="index" options={{ headerShown: false }} />
        <Stack.Screen name="door" options={{ title: 'Poker Club', headerBackVisible: false }} />
        <Stack.Screen name="password" options={{ title: 'Club password', headerBackVisible: false, gestureEnabled: false }} />
        <Stack.Screen name="club" options={{ headerBackVisible: false, gestureEnabled: false }} />
        <Stack.Screen name="saved-players" options={{ title: 'Saved players' }} />
        <Stack.Screen name="game/new" options={{ title: 'New game' }} />
        <Stack.Screen name="game/[id]" options={{ title: 'Game' }} />
        <Stack.Screen name="share/[kind]/[id]" options={{ title: 'Shared' }} />
      </Stack>
    </ClubProvider>
  )
}
