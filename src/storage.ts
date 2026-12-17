import { File, Paths } from 'expo-file-system'
import * as SecureStore from 'expo-secure-store'
import { Platform } from 'react-native'

const TOKEN_KEY = 'felt.server.token.v1'
const ISSUED_KEY = 'felt.server.issued.v1'
const CLUB_KEY = 'felt.server.club.v1'

export const storageKeys = { token: TOKEN_KEY, issued: ISSUED_KEY }

export async function readSecret(key: string): Promise<string | null> {
  if (Platform.OS === 'web') {
    try {
      return localStorage.getItem(key)
    } catch {
      return null
    }
  }
  return SecureStore.getItemAsync(key)
}

export async function writeSecret(key: string, value: string): Promise<void> {
  if (Platform.OS === 'web') {
    localStorage.setItem(key, value)
    return
  }
  await SecureStore.setItemAsync(key, value)
}

export async function deleteSecret(key: string): Promise<void> {
  if (Platform.OS === 'web') {
    localStorage.removeItem(key)
    return
  }
  await SecureStore.deleteItemAsync(key)
}

function clubFile(): File {
  return new File(Paths.document, 'felt-club.json')
}

export async function readClubCache(): Promise<string | null> {
  if (Platform.OS === 'web') {
    try {
      return localStorage.getItem(CLUB_KEY)
    } catch {
      return null
    }
  }
  const file = clubFile()
  if (!file.exists) return null
  return file.text()
}

export async function writeClubCache(raw: string | null): Promise<void> {
  if (Platform.OS === 'web') {
    if (raw === null) localStorage.removeItem(CLUB_KEY)
    else localStorage.setItem(CLUB_KEY, raw)
    return
  }
  const file = clubFile()
  if (raw === null) {
    if (file.exists) file.delete()
    return
  }
  if (!file.exists) file.create()
  await file.write(raw)
}
