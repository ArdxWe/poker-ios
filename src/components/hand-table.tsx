import { formatAmount, formatSigned, playersByNet, type Game, type GamePlayer } from '@/domain/ledger'
import { PlayerFace } from '@/components/player-face'
import { formatPlayedAt } from '@/format'
import { colors, toneColor } from '@/theme'
import { StyleSheet, Text, View } from 'react-native'

export function HandTable({
  game,
  photoFor,
  saved,
}: {
  game: Game
  photoFor: (name: string) => string | undefined
  saved?: boolean
}) {
  const players = playersByNet(game.players)
  const buyIns = players.reduce((sum, player) => sum + player.buyIns, 0)
  const net = players.reduce((sum, player) => sum + player.net, 0)
  return (
    <View style={styles.card}>
      {saved ? <Text style={styles.saved}>Game saved</Text> : null}
      <Text style={styles.unit}>Buy-in {formatAmount(game.oneBuyIn)} each</Text>
      {players.map((player) => (
        <PlayerRow key={player.name.toLocaleLowerCase()} player={player} photo={photoFor(player.name)} />
      ))}
      <View style={styles.total}>
        <Text style={styles.totalLabel}>Total</Text>
        <Text style={styles.totalQty}>{formatAmount(buyIns)}</Text>
        <Text style={[styles.totalNet, { color: toneColor(net) }]}>{formatSigned(net)}</Text>
      </View>
      {game.title ? <Text style={styles.when}>{formatPlayedAt(game.playedAt)}</Text> : null}
    </View>
  )
}

function PlayerRow({ player, photo }: { player: GamePlayer; photo?: string }) {
  return (
    <View style={styles.row}>
      <PlayerFace name={player.name} src={photo} />
      <View style={styles.nameBlock}>
        <Text style={styles.name} numberOfLines={1}>{player.name}</Text>
        <Text style={styles.meta}>{player.buyIns} buy-ins · {formatAmount(player.left)} left</Text>
      </View>
      <Text style={[styles.net, { color: toneColor(player.net) }]}>{formatSigned(player.net)}</Text>
    </View>
  )
}

const styles = StyleSheet.create({
  card: {
    backgroundColor: colors.card,
    borderRadius: 16,
    padding: 16,
    gap: 12,
  },
  saved: {
    color: colors.felt,
    fontWeight: '700',
  },
  unit: {
    color: colors.muted,
    fontSize: 13,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  nameBlock: {
    flex: 1,
    gap: 2,
  },
  name: {
    color: colors.ink,
    fontSize: 17,
    fontWeight: '600',
  },
  meta: {
    color: colors.muted,
    fontSize: 13,
  },
  net: {
    fontSize: 17,
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
  total: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: colors.line,
    paddingTop: 12,
  },
  totalLabel: {
    flex: 1,
    color: colors.ink,
    fontWeight: '700',
  },
  totalQty: {
    color: colors.muted,
    fontVariant: ['tabular-nums'],
  },
  totalNet: {
    fontSize: 17,
    fontWeight: '700',
    fontVariant: ['tabular-nums'],
  },
  when: {
    color: colors.muted,
    fontSize: 13,
  },
})
