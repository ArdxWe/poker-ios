import { PrimaryButton, QuietButton, tapLight } from '@/components/buttons'
import { PlayerFace } from '@/components/player-face'
import { useClub } from '@/club-context'
import { chipsLeft, formatAmount, formatSigned, newId, playerNet, recordGame, savedPlayers, summarize, wholeNumber, type Player, type Session } from '@/domain/ledger'
import { pickAvatar } from '@/photos'
import { colors, toneColor } from '@/theme'
import { router } from 'expo-router'
import { useMemo, useState } from 'react'
import { Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native'

export function NewGame() {
  const { club, saveGame, saveAvatar, photoFor } = useClub()
  const roster = useMemo(() => savedPlayers(club?.games ?? []).map((row) => row.name), [club])
  const [session, setSession] = useState<Session>({ oneBuyIn: 200, players: [] })
  const [buyInText, setBuyInText] = useState('200')
  const [draftName, setDraftName] = useState('')
  const [draftAvatar, setDraftAvatar] = useState<string | null>(null)
  const [gameName, setGameName] = useState('')
  const [naming, setNaming] = useState(false)
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState('')
  const [photoError, setPhotoError] = useState('')

  const buyIn = chipsLeft(buyInText)
  const hasBuyIn = buyIn !== null && buyIn >= 1
  const oneBuyIn = hasBuyIn ? buyIn : session.oneBuyIn
  const summary = summarize({ ...session, oneBuyIn })
  const seated = new Set(session.players.map((player) => player.name.trim().toLocaleLowerCase()))
  const available = roster.filter((name) => !seated.has(name.toLocaleLowerCase()))
  const missingNames = session.players.some((player) => !player.name.trim())
  const missingStacks = session.players.flatMap((player, index) => (
    player.left === null ? [player.name.trim() || `player ${index + 1}`] : []
  ))
  const ready = hasBuyIn && !missingNames && missingStacks.length === 0 && session.players.length > 0
  const balanceMessage = ready && summary.offBy !== 0
    ? `${formatAmount(Math.abs(summary.offBy))} ${summary.offBy > 0 ? 'more' : 'fewer'} chips left than bought in.`
    : ''

  function updatePlayer(id: string, patch: Partial<Player>) {
    setSession((current) => ({
      ...current,
      players: current.players.map((player) => (player.id === id ? { ...player, ...patch } : player)),
    }))
  }

  function seat(name: string, avatar?: string | null) {
    const trimmed = name.trim()
    if (!trimmed) return
    const key = trimmed.toLocaleLowerCase()
    if (seated.has(key)) return
    const photo = avatar && avatar.length > 0 ? avatar : undefined
    setSession((current) => ({
      ...current,
      players: [...current.players, { id: newId(), name: trimmed, buyIns: 1, left: null, ...(photo ? { avatar: photo } : {}) }],
    }))
    setDraftName('')
    setDraftAvatar(null)
    setNaming(false)
    if (photo) void saveAvatar(trimmed, photo)
  }

  async function choosePhoto(apply: (image: string) => void) {
    setPhotoError('')
    try {
      const image = await pickAvatar()
      if (image) apply(image)
    } catch {
      setPhotoError('Could not use that image. Choose a smaller photo.')
    }
  }

  async function save() {
    if (!ready || saving || !hasBuyIn) return
    const identity = { id: newId(), playedAt: new Date().toISOString() }
    const game = recordGame({ ...session, oneBuyIn }, identity.playedAt, identity.id, gameName)
    if (!game) return
    setSaving(true)
    setError('')
    const result = await saveGame(game)
    setSaving(false)
    if (result !== 'ok') {
      setError('Could not save. This game is still here.')
      return
    }
    router.replace(`/game/${game.id}`)
  }

  return (
    <ScrollView
      contentInsetAdjustmentBehavior="automatic"
      keyboardShouldPersistTaps="handled"
      automaticallyAdjustKeyboardInsets
      contentContainerStyle={styles.content}
    >
      <View style={styles.card}>
        <Text style={styles.label}>One buy-in</Text>
        <TextInput
          value={buyInText}
          onChangeText={(text) => {
            const digits = text.replace(/\D/g, '')
            setBuyInText(digits)
            const parsed = chipsLeft(digits)
            if (parsed !== null && parsed >= 1) setSession((current) => ({ ...current, oneBuyIn: parsed }))
          }}
          keyboardType="number-pad"
          style={styles.input}
          testID="buy-in"
        />
        {available.length > 0 ? (
          <View style={styles.savedBlock}>
            <Text style={styles.savedLabel}>Saved players</Text>
            <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.savedRow}>
              {available.map((name) => (
                <Pressable key={name.toLocaleLowerCase()} style={styles.saved} onPress={() => seat(name, photoFor(name) ?? null)}>
                  <PlayerFace name={name} src={photoFor(name)} size={28} />
                  <Text style={styles.savedName}>{name}</Text>
                </Pressable>
              ))}
            </ScrollView>
          </View>
        ) : null}
        <View style={styles.addRow}>
          <Pressable accessibilityRole="button" accessibilityLabel="Player photo" onPress={() => void choosePhoto(setDraftAvatar)}>
            <PlayerFace name={draftName || 'Player'} src={draftAvatar ?? undefined} />
          </Pressable>
          <TextInput
            value={draftName}
            onChangeText={setDraftName}
            placeholder="Player name"
            placeholderTextColor={colors.muted}
            style={[styles.input, styles.nameInput]}
            testID="player-name"
            onSubmitEditing={() => seat(draftName, draftAvatar)}
          />
          <PrimaryButton label="Add" testID="add-player" onPress={() => seat(draftName, draftAvatar)} disabled={draftName.trim().length === 0} />
        </View>
        {photoError ? <Text style={styles.alert}>{photoError}</Text> : null}
      </View>

      {session.players.map((player) => {
        const net = hasBuyIn ? playerNet(player, oneBuyIn) : null
        return (
          <View key={player.id} style={styles.card}>
            <View style={styles.playerHead}>
              <Pressable accessibilityRole="button" accessibilityLabel={`Photo for ${player.name}`} onPress={() => void choosePhoto((image) => {
                updatePlayer(player.id, { avatar: image })
                if (player.name.trim()) void saveAvatar(player.name, image)
              })}>
                <PlayerFace name={player.name || 'Player'} src={player.avatar ?? photoFor(player.name)} />
              </Pressable>
              <TextInput
                value={player.name}
                onChangeText={(name) => updatePlayer(player.id, { name })}
                style={[styles.input, styles.nameInput]}
                accessibilityLabel={`Name for ${player.name || 'player'}`}
              />
              <QuietButton label="Remove" destructive onPress={() => setSession((current) => ({
                ...current,
                players: current.players.filter((item) => item.id !== player.id),
              }))} />
            </View>
            <View style={styles.stats}>
              <View style={styles.stat}>
                <Text style={styles.statLabel}>Buy-ins</Text>
                <View style={styles.stepper}>
                  <Pressable accessibilityLabel={`Remove a buy-in from ${player.name}`} style={styles.step} onPress={() => {
                    const next = wholeNumber(player.buyIns - 1)
                    if (next === null) return
                    tapLight()
                    updatePlayer(player.id, { buyIns: next })
                  }}>
                    <Text style={styles.stepLabel}>−</Text>
                  </Pressable>
                  <Text style={styles.stepValue}>{player.buyIns}</Text>
                  <Pressable accessibilityLabel={`Add a buy-in for ${player.name}`} style={styles.step} onPress={() => {
                    tapLight()
                    updatePlayer(player.id, { buyIns: player.buyIns + 1 })
                  }}>
                    <Text style={styles.stepLabel}>+</Text>
                  </Pressable>
                </View>
              </View>
              <View style={styles.stat}>
                <Text style={styles.statLabel}>Left</Text>
                <TextInput
                  value={player.left === null ? '' : String(player.left)}
                  onChangeText={(text) => {
                    if (text === '') {
                      updatePlayer(player.id, { left: null })
                      return
                    }
                    const parsed = chipsLeft(text.replace(/\D/g, ''))
                    if (parsed !== null) updatePlayer(player.id, { left: parsed })
                  }}
                  keyboardType="number-pad"
                  placeholder="0"
                  placeholderTextColor={colors.muted}
                  style={styles.input}
                  accessibilityLabel={`Chips left for ${player.name}`}
                />
              </View>
              <View style={styles.stat}>
                <Text style={styles.statLabel}>Net</Text>
                <Text style={[styles.net, { color: toneColor(net) }]}>{net === null ? '—' : formatSigned(net)}</Text>
              </View>
            </View>
          </View>
        )
      })}

      <View style={styles.summary}>
        <SummaryItem label="Buy-ins" value={formatAmount(summary.totalBuyIns)} />
        <SummaryItem label="Total in" value={hasBuyIn ? formatAmount(summary.totalIn) : '—'} />
        <SummaryItem label="Total left" value={formatAmount(summary.totalLeft)} />
        <SummaryItem label="Off by" value={ready || (hasBuyIn && missingStacks.length === 0) ? formatSigned(summary.offBy) : '—'} tone={summary.offBy} />
      </View>

      {!hasBuyIn ? <Text style={styles.alert}>Enter a buy-in amount greater than 0.</Text> : null}
      {missingNames ? <Text style={styles.alert}>Enter a name for each player.</Text> : null}
      {missingStacks.length > 0 ? (
        <Text style={styles.alert}>Enter chips left for {missingStacks.join(', ')}. Enter 0 for anyone who ran out of chips.</Text>
      ) : null}
      {balanceMessage ? <Text style={styles.alert}>{balanceMessage}</Text> : null}
      {error ? <Text style={styles.alert}>{error}</Text> : null}

      {naming ? (
        <View style={styles.card}>
          <Text style={styles.label}>Game name <Text style={styles.optional}>optional</Text></Text>
          <TextInput value={gameName} onChangeText={setGameName} style={styles.input} testID="game-name" />
          <View style={styles.actions}>
            <QuietButton label="Cancel" onPress={() => setNaming(false)} />
            <PrimaryButton
              label={saving ? 'Saving…' : balanceMessage ? 'Save anyway' : 'Save'}
              onPress={() => void save()}
              disabled={!ready || saving}
              testID="save-game"
            />
          </View>
        </View>
      ) : (
        <View style={styles.actions}>
          <QuietButton
            label="Clear"
            disabled={session.players.length === 0}
            onPress={() => setSession((current) => ({ ...current, players: [] }))}
          />
          <PrimaryButton label="Record" testID="record-game" disabled={!ready} onPress={() => setNaming(true)} />
        </View>
      )}
    </ScrollView>
  )
}

function SummaryItem({ label, value, tone = 0 }: { label: string; value: string; tone?: number }) {
  return (
    <View style={styles.summaryItem}>
      <Text style={styles.statLabel}>{label}</Text>
      <Text style={[styles.summaryValue, { color: toneColor(tone) }]}>{value}</Text>
    </View>
  )
}

const styles = StyleSheet.create({
  content: {
    padding: 20,
    gap: 14,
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
  optional: {
    color: colors.muted,
    fontWeight: '400',
  },
  input: {
    height: 44,
    borderRadius: 10,
    backgroundColor: colors.field,
    borderWidth: 1,
    borderColor: colors.line,
    paddingHorizontal: 12,
    color: colors.ink,
    fontSize: 17,
  },
  nameInput: {
    flex: 1,
  },
  addRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
  },
  savedBlock: {
    gap: 8,
  },
  savedLabel: {
    color: colors.muted,
    fontSize: 13,
    fontWeight: '600',
  },
  savedRow: {
    gap: 8,
  },
  saved: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    backgroundColor: colors.field,
    borderRadius: 999,
    paddingVertical: 6,
    paddingHorizontal: 10,
  },
  savedName: {
    color: colors.ink,
    fontWeight: '600',
  },
  alert: {
    color: colors.danger,
    lineHeight: 20,
  },
  playerHead: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
  },
  stats: {
    flexDirection: 'row',
    gap: 10,
  },
  stat: {
    flex: 1,
    gap: 6,
  },
  statLabel: {
    color: colors.muted,
    fontSize: 13,
  },
  stepper: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    backgroundColor: colors.field,
    borderRadius: 10,
    borderWidth: 1,
    borderColor: colors.line,
    height: 44,
  },
  step: {
    width: 36,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  stepLabel: {
    color: colors.felt,
    fontSize: 22,
    fontWeight: '600',
  },
  stepValue: {
    color: colors.ink,
    fontSize: 17,
    fontVariant: ['tabular-nums'],
    fontWeight: '700',
  },
  net: {
    height: 44,
    lineHeight: 44,
    fontSize: 17,
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
  summary: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 12,
  },
  summaryItem: {
    width: '47%',
    backgroundColor: colors.card,
    borderRadius: 12,
    padding: 12,
    gap: 4,
  },
  summaryValue: {
    fontSize: 18,
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
  actions: {
    flexDirection: 'row',
    justifyContent: 'flex-end',
    alignItems: 'center',
    gap: 8,
  },
})
