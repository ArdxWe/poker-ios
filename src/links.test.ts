import assert from 'node:assert/strict'
import test from 'node:test'
import { sharePageUrl } from './links.ts'

test('share links match the website hash the club already opens', () => {
  assert.equal(sharePageUrl('game', 'Abcd1234abcd_-90', 'https://example.com'), 'https://example.com/#s=Abcd1234abcd_-90')
  assert.equal(sharePageUrl('club', 'Abcd1234abcd_-90', 'https://example.com'), 'https://example.com/#cs=Abcd1234abcd_-90')
})
