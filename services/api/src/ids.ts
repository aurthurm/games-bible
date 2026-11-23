import { createHash, randomBytes } from 'node:crypto'

const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'

export function id(prefix: string) {
  return `${prefix}_${randomBytes(8).toString('hex')}`
}

export function roomCode() {
  const bytes = randomBytes(6)
  return [...bytes].map((byte) => alphabet[byte % alphabet.length]).join('')
}

export function newToken() {
  return randomBytes(32).toString('base64url')
}

export function hashToken(token: string) {
  return createHash('sha256').update(token).digest('hex')
}

export function now() {
  return new Date().toISOString()
}
