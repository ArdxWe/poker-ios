import { isAvatarImage } from '@/domain/avatar'
import { ImageManipulator, SaveFormat } from 'expo-image-manipulator'
import * as ImagePicker from 'expo-image-picker'

const SIDE = 96

export async function pickAvatar(): Promise<string | null> {
  const permission = await ImagePicker.requestMediaLibraryPermissionsAsync()
  if (!permission.granted) return null
  const picked = await ImagePicker.launchImageLibraryAsync({
    mediaTypes: ['images'],
    allowsEditing: true,
    aspect: [1, 1],
    quality: 0.8,
  })
  if (picked.canceled || !picked.assets[0]) return null
  const asset = picked.assets[0]
  return squareJpeg(asset.uri, asset.width, asset.height)
}

async function squareJpeg(uri: string, width: number, height: number): Promise<string> {
  const safeWidth = width > 0 ? width : SIDE
  const safeHeight = height > 0 ? height : SIDE
  const scale = Math.max(SIDE / safeWidth, SIDE / safeHeight)
  const scaledW = Math.max(SIDE, Math.round(safeWidth * scale))
  const scaledH = Math.max(SIDE, Math.round(safeHeight * scale))
  const context = ImageManipulator.manipulate(uri)
  context.resize({ width: scaledW, height: scaledH })
  context.crop({
    originX: Math.max(0, Math.floor((scaledW - SIDE) / 2)),
    originY: Math.max(0, Math.floor((scaledH - SIDE) / 2)),
    width: SIDE,
    height: SIDE,
  })
  const image = await context.renderAsync()
  const saved = await image.saveAsync({ format: SaveFormat.JPEG, compress: 0.72, base64: true })
  const base64 = saved.base64?.replace(/\s/g, '')
  if (!base64) throw new Error('Could not read that image')
  const dataUrl = `data:image/jpeg;base64,${base64}`
  if (!isAvatarImage(dataUrl)) throw new Error('That image is too large')
  return dataUrl
}
