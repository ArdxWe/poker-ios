import assert from 'node:assert/strict'
import test from 'node:test'
import { CLUB_PASSWORD_LENGTH, generatePassword } from './password.ts'

test('a club password is six digits', () => {
  for (let index = 0; index < 20; index += 1) {
    const password = generatePassword()
    assert.match(password, /^\d{6}$/)
    assert.equal(password.length, CLUB_PASSWORD_LENGTH)
  }
})
