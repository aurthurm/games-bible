import { ApiError } from './errors.js'

const dayMs = 86_400_000
const dayPattern = /^(\d{4})-(\d{2})-(\d{2})$/
const weekPattern = /^(\d{4})-W(\d{2})$/

export function cleanDay(value: unknown, field = 'date') {
  const match = typeof value === 'string' ? dayPattern.exec(value) : null
  if (!match) throw new ApiError(400, 'invalid_date', `Send ${field} as YYYY-MM-DD.`)
  const parsed = new Date(`${value}T00:00:00Z`)
  if (Number.isNaN(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== value) {
    throw new ApiError(400, 'invalid_date', `Send ${field} as YYYY-MM-DD.`)
  }
  return value as string
}

export function cleanTimeZone(value: unknown) {
  if (value === undefined || value === null || value === '') return 'UTC'
  if (typeof value !== 'string') throw new ApiError(400, 'invalid_timezone', 'Send tz as an IANA time zone.')
  try {
    new Intl.DateTimeFormat('en-CA', { timeZone: value })
  } catch {
    throw new ApiError(400, 'invalid_timezone', 'Send tz as an IANA time zone.')
  }
  return value
}

export function cleanUtcOffset(value: unknown) {
  if (value === undefined || value === null || value === '') return undefined
  const minutes = typeof value === 'string' && /^-?\d{1,4}$/.test(value) ? Number(value) : Number.NaN
  if (!(minutes >= -840 && minutes <= 840)) {
    throw new ApiError(400, 'invalid_timezone', 'Send tzOffsetMinutes as whole minutes from UTC, between -840 and 840.')
  }
  return minutes
}

export function offsetLabel(minutes: number) {
  const sign = minutes < 0 ? '-' : '+'
  const abs = Math.abs(minutes)
  return `UTC${sign}${String(Math.floor(abs / 60)).padStart(2, '0')}:${String(abs % 60).padStart(2, '0')}`
}

export function dayInZone(ms: number, timeZone: string) {
  const parts = new Intl.DateTimeFormat('en-CA', { timeZone, year: 'numeric', month: '2-digit', day: '2-digit' }).formatToParts(new Date(ms))
  const part = (type: string) => parts.find((entry) => entry.type === type)?.value ?? ''
  return `${part('year')}-${part('month')}-${part('day')}`
}

export function utcDay(ms: number) {
  return new Date(ms).toISOString().slice(0, 10)
}

export function addDays(day: string, count: number) {
  return utcDay(Date.parse(`${day}T00:00:00Z`) + count * dayMs)
}

export function daysBetween(from: string, to: string) {
  return Math.round((Date.parse(`${to}T00:00:00Z`) - Date.parse(`${from}T00:00:00Z`)) / dayMs)
}

export interface IsoWeek {
  id: string
  startMs: number
  endMs: number
}

export function isoWeekOf(ms: number): IsoWeek {
  const date = new Date(ms)
  const midnight = Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate())
  const weekday = (new Date(midnight).getUTCDay() + 6) % 7
  const startMs = midnight - weekday * dayMs
  const thursday = new Date(startMs + 3 * dayMs)
  const year = thursday.getUTCFullYear()
  const firstThursday = Date.UTC(year, 0, 4) - ((new Date(Date.UTC(year, 0, 4)).getUTCDay() + 6) % 7) * dayMs + 3 * dayMs
  const week = Math.floor((thursday.getTime() - firstThursday) / (7 * dayMs)) + 1
  return { id: `${year}-W${String(week).padStart(2, '0')}`, startMs, endMs: startMs + 7 * dayMs }
}

export function isoWeekById(value: unknown): IsoWeek {
  const match = typeof value === 'string' ? weekPattern.exec(value) : null
  if (match) {
    const year = Number(match[1])
    const week = Number(match[2])
    const january4 = Date.UTC(year, 0, 4)
    const firstMonday = january4 - ((new Date(january4).getUTCDay() + 6) % 7) * dayMs
    const candidate = isoWeekOf(firstMonday + (week - 1) * 7 * dayMs)
    if (week >= 1 && candidate.id === value) return candidate
  }
  throw new ApiError(400, 'invalid_week', 'Send week as YYYY-Www, for example 2026-W48.')
}
