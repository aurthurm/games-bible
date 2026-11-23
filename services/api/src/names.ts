import { ApiError } from './errors.js'

const slugPattern = /^[a-z0-9]+(?:-[a-z0-9]+)*$/
const reservedSlugs = new Set(['global', 'api', 'admin', 'www'])

export function cleanName(value: unknown) {
  if (typeof value !== 'string') {
    throw new ApiError(400, 'invalid_name', 'Use a display name of 2 to 24 letters or numbers.')
  }
  const name = value.trim().replace(/\s+/g, ' ')
  if (name.length < 2 || name.length > 24 || !/^[\p{L}\p{N} ]+$/u.test(name)) {
    throw new ApiError(400, 'invalid_name', 'Use a display name of 2 to 24 letters or numbers.')
  }
  return name
}

export function cleanSlug(value: unknown) {
  if (typeof value !== 'string' || !slugPattern.test(value) || value.length < 3 || value.length > 32) {
    throw new ApiError(400, 'invalid_slug', 'Use 3 to 32 lowercase letters, numbers, and hyphens.')
  }
  if (reservedSlugs.has(value)) {
    throw new ApiError(409, 'slug_taken', 'That address is already in use.')
  }
  return value
}

export function cleanRequestId(value: unknown) {
  if (typeof value !== 'string' || !/^[A-Za-z0-9_-]{8,80}$/.test(value)) {
    throw new ApiError(400, 'invalid_request', 'Send a request id with the answer.')
  }
  return value
}
