import * as Clipboard from 'expo-clipboard'
import { Share } from 'react-native'

export async function presentShare(url: string): Promise<void> {
  await Clipboard.setStringAsync(url)
  try {
    await Share.share({ message: url })
  } catch {
    // The link is already on the clipboard when the sheet is unavailable.
  }
}
