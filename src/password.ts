/** Six-digit club password. Same unbiased sampler as the website. */
export const CLUB_PASSWORD_LENGTH = 6

export function generatePassword(): string {
  const combinations = 10 ** CLUB_PASSWORD_LENGTH
  const limit = Math.floor(2 ** 32 / combinations) * combinations
  const value = new Uint32Array(1)
  do {
    crypto.getRandomValues(value)
  } while (value[0] >= limit)
  return String(value[0] % combinations).padStart(CLUB_PASSWORD_LENGTH, '0')
}
