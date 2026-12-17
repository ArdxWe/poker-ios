import assert from 'node:assert/strict'
import test from 'node:test'
import { playerGames, savedPlayers, type Game } from './ledger.ts'

const friday: Game = {
  id: 'g1',
  title: 'Friday',
  playedAt: '2026-12-01T12:00:00.000Z',
  oneBuyIn: 200,
  players: [
    { name: 'Alice', buyIns: 1, left: 300, net: 100 },
    { name: 'Bob', buyIns: 1, left: 100, net: -100 },
  ],
}

const saturday: Game = {
  id: 'g2',
  title: '',
  playedAt: '2026-12-08T12:00:00.000Z',
  oneBuyIn: 200,
  players: [
    { name: 'alice', buyIns: 1, left: 250, net: 50 },
    { name: 'Cara', buyIns: 1, left: 150, net: -50 },
  ],
}

test('saved players are the people who have already played, by name', () => {
  assert.deepEqual(savedPlayers([friday, saturday]).map((player) => player.name), ['Alice', 'Bob', 'Cara'])
  assert.equal(savedPlayers([friday, saturday])[0]?.games, 2)
  assert.equal(savedPlayers([friday, saturday])[0]?.net, 150)
  assert.deepEqual(savedPlayers([]), [])
})

test('a saved player lists their games newest first', () => {
  assert.deepEqual(playerGames('Alice', [friday, saturday]), [
    { id: 'g2', title: '', playedAt: saturday.playedAt, net: 50 },
    { id: 'g1', title: 'Friday', playedAt: friday.playedAt, net: 100 },
  ])
  assert.deepEqual(playerGames(' ', [friday]), [])
})

test('a saved player sums duplicate rows within the same game', () => {
  const duplicated: Game = {
    id: 'g3',
    title: 'Sunday',
    playedAt: '2026-12-09T12:00:00.000Z',
    oneBuyIn: 200,
    players: [
      { name: 'Alice', buyIns: 1, left: 300, net: 100 },
      { name: ' alice ', buyIns: 2, left: 250, net: -150 },
      { name: 'Bob', buyIns: 1, left: 250, net: 50 },
    ],
  }
  assert.deepEqual(playerGames('Alice', [duplicated]), [
    { id: 'g3', title: 'Sunday', playedAt: duplicated.playedAt, net: -50 },
  ])
  assert.equal(savedPlayers([duplicated]).find((player) => player.name === 'Alice')?.net, -50)
})
