import {
  buildPuzzle,
  type DailyPuzzle,
  loadPools,
  maxMistakes,
  type Pools,
  publicPuzzle,
  replayGuesses,
  scoreOf,
  shareGrid,
} from './daily.js'
import { addDays, cleanDay, cleanTimeZone, cleanUtcOffset, dayInZone, daysBetween, isoWeekById, isoWeekOf, offsetLabel, utcDay } from './dates.js'
import type { Db } from './db.js'
import { ApiError } from './errors.js'
import { type Card, dayMs, isRating, retrievability, review } from './fsrs.js'
import { now } from './ids.js'
import type { Clock } from './limits.js'
import { cleanRequestId } from './names.js'

interface Player {
  id: string
  displayName: string
}

interface MemoryRow {
  verse_id: string
  stability: number
  difficulty: number
  reps: number
  lapses: number
  last_review: number
  due: number
}

export interface EventResult {
  eventId: string | null
  status: 'applied' | 'duplicate' | 'stale' | 'invalid'
  code?: string
  message?: string
  xp?: number
}

export const maxEventsPerRequest = 100
export const maxXpPerEvent = 500
export const maxXpPerDay = 2000
export const maxTrackedVerses = 5000
export const dailyWindowDays = 30
const maxEventAgeMs = 30 * dayMs
const maxEventSkewMs = 5 * 60_000
const leagueRows = 50

export class Retention {
  private pools: Pools

  constructor(
    private readonly db: Db,
    contentDir: string,
    private readonly clock: Clock = Date.now,
  ) {
    this.pools = loadPools(contentDir)
  }

  daily(player: Player, input: { date?: unknown; tz?: unknown; tzOffsetMinutes?: unknown }) {
    const { day, today, tz } = this.openDay(input.date, input.tz, input.tzOffsetMinutes)
    const puzzle = this.puzzle(day)
    const stored = this.storedResult(player.id, day)
    return { ...publicPuzzle(puzzle), tz, today, yours: stored ? resultView(puzzle, stored, false) : null }
  }

  dailyResult(player: Player, date: unknown, tzInput: unknown, offsetInput: unknown, body: { five?: unknown; connections?: unknown }) {
    const { day } = this.openDay(date, tzInput, offsetInput)
    const puzzle = this.puzzle(day)
    const existing = this.storedResult(player.id, day)
    if (existing) return resultView(puzzle, existing, true)
    const five = body.five
    if (!Array.isArray(five) || five.length !== puzzle.five.length || five.some((step) => typeof step !== 'boolean')) {
      throw new ApiError(400, 'invalid_result', `Send five as ${puzzle.five.length} true or false values, one per step.`)
    }
    const connections = body.connections
    if (!connections || typeof connections !== 'object') {
      throw new ApiError(400, 'invalid_result', 'Send connections with the guesses you made.')
    }
    const replay = replayGuesses(puzzle, (connections as { guesses?: unknown }).guesses)
    const correctSteps = (five as boolean[]).filter(Boolean).length
    const stored: StoredResult = {
      score: scoreOf(correctSteps, replay.solved.length),
      result: { five: five as boolean[], replay },
      grid: shareGrid(day, five as boolean[], replay),
    }
    this.db.run(
      'INSERT INTO daily_results (player_id, day, score, result_json, grid, created_at) VALUES (?, ?, ?, ?, ?, ?)',
      player.id,
      day,
      stored.score,
      JSON.stringify(stored.result),
      stored.grid,
      now(),
    )
    return resultView(puzzle, stored, false)
  }

  syncEvents(player: Player, input: { events?: unknown }) {
    const events = input.events
    if (!Array.isArray(events) || events.length === 0) throw new ApiError(400, 'invalid_events', 'Send an events list.')
    if (events.length > maxEventsPerRequest) {
      throw new ApiError(400, 'too_many_events', `Send at most ${maxEventsPerRequest} events at a time.`)
    }
    const nowMs = this.clock()
    const results = this.db.transact(() => events.map((raw): EventResult => this.applyEvent(player.id, raw, nowMs)))
    const count = (status: EventResult['status']) => results.filter((result) => result.status === status).length
    return { applied: count('applied'), duplicates: count('duplicate'), stale: count('stale'), invalid: count('invalid'), results }
  }

  progress(player: Player, input: { tz?: unknown; tzOffsetMinutes?: unknown; limit?: unknown }) {
    const nowMs = this.clock()
    const { today } = this.zone(input.tz, input.tzOffsetMinutes)
    const week = isoWeekOf(nowMs)
    const limit = Math.min(200, Math.max(1, Number.parseInt(String(input.limit ?? '50'), 10) || 50))
    const xp = (from: number, to: number) =>
      this.db.get<{ total: number }>(
        'SELECT COALESCE(SUM(amount), 0) AS total FROM xp_ledger WHERE player_id = ? AND at >= ? AND at < ?',
        player.id,
        from,
        to,
      )?.total ?? 0
    const days = this.db.all<{ day: string }>('SELECT day FROM streak_days WHERE player_id = ? ORDER BY day', player.id).map((row) => row.day)
    const byGame = this.db.all<{ game_id: string; count: number }>(
      'SELECT game_id, COUNT(*) AS count FROM play_log WHERE player_id = ? GROUP BY game_id',
      player.id,
    )
    const due = this.db.all<MemoryRow>(
      'SELECT * FROM memory_state WHERE player_id = ? AND due <= ? ORDER BY due LIMIT ?',
      player.id,
      nowMs,
      limit,
    )
    const counts = this.db.get<{ tracked: number; due: number }>(
      'SELECT COUNT(*) AS tracked, COALESCE(SUM(due <= ?), 0) AS due FROM memory_state WHERE player_id = ?',
      nowMs,
      player.id,
    )
    return {
      week: week.id,
      xp: { total: xp(0, Number.MAX_SAFE_INTEGER), week: xp(week.startMs, week.endMs) },
      streak: streakOf(days, today),
      plays: {
        total: byGame.reduce((sum, row) => sum + row.count, 0),
        byGame: Object.fromEntries(byGame.map((row) => [row.game_id, row.count])),
      },
      memory: {
        tracked: counts?.tracked ?? 0,
        dueCount: counts?.due ?? 0,
        due: due.map((row) => ({
          verseId: row.verse_id,
          dueAt: new Date(row.due).toISOString(),
          lastReviewAt: new Date(row.last_review).toISOString(),
          retrievability: round(retrievability((nowMs - row.last_review) / dayMs, row.stability)),
          stability: round(row.stability),
          difficulty: round(row.difficulty),
          reps: row.reps,
          lapses: row.lapses,
        })),
      },
    }
  }

  league(player: Player, slug: string, weekInput: unknown) {
    const tenant = this.db.get<{ id: string; name: string }>('SELECT id, name FROM tenants WHERE slug = ?', slug)
    const member = tenant
      ? this.db.get('SELECT player_id FROM memberships WHERE tenant_id = ? AND player_id = ?', tenant.id, player.id)
      : undefined
    if (!tenant || !member) throw new ApiError(404, 'tenant_not_found', 'That group was not found.')
    const week = weekInput === undefined || weekInput === '' ? isoWeekOf(this.clock()) : isoWeekById(weekInput)
    const ranked = `WITH totals AS (
        SELECT memberships.player_id AS player_id, players.display_name AS display_name,
          COALESCE((SELECT SUM(amount) FROM xp_ledger WHERE xp_ledger.player_id = memberships.player_id AND at >= ? AND at < ?), 0) AS xp
        FROM memberships JOIN players ON players.id = memberships.player_id
        WHERE memberships.tenant_id = ?
      ), ranked AS (
        SELECT player_id, display_name, xp, RANK() OVER (ORDER BY xp DESC) AS rank FROM totals
      )`
    type Row = { player_id: string; display_name: string; xp: number; rank: number }
    const bounds = [week.startMs, week.endMs, tenant.id] as const
    const top = this.db.all<Row>(`${ranked} SELECT * FROM ranked ORDER BY rank, display_name, player_id LIMIT ${leagueRows}`, ...bounds)
    const mine = this.db.get<Row>(`${ranked} SELECT * FROM ranked WHERE player_id = ?`, ...bounds, player.id)
    return {
      slug,
      name: tenant.name,
      week: week.id,
      startsAt: new Date(week.startMs).toISOString(),
      endsAt: new Date(week.endMs).toISOString(),
      entries: top.map((row) => ({
        rank: row.rank,
        playerId: row.player_id,
        displayName: row.display_name,
        xp: row.xp,
        you: row.player_id === player.id,
      })),
      you: mine ? { rank: mine.rank, xp: mine.xp } : null,
    }
  }

  private zone(tzInput: unknown, offsetInput?: unknown) {
    const offset = cleanUtcOffset(offsetInput)
    const named = tzInput !== undefined && tzInput !== null && tzInput !== ''
    const byOffset = !named && offset !== undefined
    const tz = byOffset ? offsetLabel(offset) : cleanTimeZone(tzInput)
    const today = byOffset ? utcDay(this.clock() + offset * 60_000) : dayInZone(this.clock(), tz)
    return { tz, today }
  }

  private openDay(date: unknown, tzInput: unknown, offsetInput?: unknown) {
    const { tz, today } = this.zone(tzInput, offsetInput)
    const day = date === undefined || date === '' ? today : cleanDay(date)
    if (day > today) throw new ApiError(400, 'future_date', 'That puzzle is not open yet.')
    if (daysBetween(day, today) > dailyWindowDays) throw new ApiError(404, 'puzzle_not_found', 'That puzzle is no longer available.')
    return { day, today, tz }
  }

  private puzzle(day: string): DailyPuzzle {
    const existing = this.db.get<{ puzzle_json: string }>('SELECT puzzle_json FROM daily_puzzles WHERE day = ?', day)
    if (existing) return JSON.parse(existing.puzzle_json) as DailyPuzzle
    const built = buildPuzzle(day, this.pools)
    this.db.run('INSERT OR IGNORE INTO daily_puzzles (day, puzzle_json, created_at) VALUES (?, ?, ?)', day, JSON.stringify(built), now())
    const stored = this.db.get<{ puzzle_json: string }>('SELECT puzzle_json FROM daily_puzzles WHERE day = ?', day)
    return JSON.parse(stored!.puzzle_json) as DailyPuzzle
  }

  private storedResult(playerId: string, day: string): StoredResult | undefined {
    const row = this.db.get<{ score: number; result_json: string; grid: string }>(
      'SELECT score, result_json, grid FROM daily_results WHERE player_id = ? AND day = ?',
      playerId,
      day,
    )
    return row ? { score: row.score, result: JSON.parse(row.result_json) as StoredResult['result'], grid: row.grid } : undefined
  }

  private applyEvent(playerId: string, raw: unknown, nowMs: number): EventResult {
    const event = raw && typeof raw === 'object' ? (raw as Record<string, unknown>) : {}
    let eventId: string | null = null
    try {
      eventId = cleanEventId(event.eventId)
      const seen = this.db.get('SELECT event_id FROM sync_events WHERE player_id = ? AND event_id = ?', playerId, eventId)
      if (seen) return { eventId, status: 'duplicate' }
      const at = eventTime(event.at, nowMs)
      const outcome = this.applyBody(playerId, eventId, event, at, nowMs)
      this.db.run(
        'INSERT INTO sync_events (player_id, event_id, type, at, created_at) VALUES (?, ?, ?, ?, ?)',
        playerId,
        eventId,
        event.type as string,
        at,
        now(),
      )
      return { eventId, ...outcome }
    } catch (error) {
      if (error instanceof ApiError) return { eventId, status: 'invalid', code: error.code, message: error.message }
      throw error
    }
  }

  private applyBody(playerId: string, eventId: string, event: Record<string, unknown>, at: number, nowMs: number): Pick<EventResult, 'status' | 'xp'> {
    if (event.type === 'xp') {
      const amount = event.amount
      if (typeof amount !== 'number' || !Number.isInteger(amount) || amount < 1 || amount > maxXpPerEvent) {
        throw new ApiError(400, 'invalid_xp', `Send xp as a whole number from 1 to ${maxXpPerEvent}.`)
      }
      const dayStart = Date.parse(`${utcDay(at)}T00:00:00Z`)
      const used = this.db.get<{ total: number }>(
        'SELECT COALESCE(SUM(amount), 0) AS total FROM xp_ledger WHERE player_id = ? AND at >= ? AND at < ?',
        playerId,
        dayStart,
        dayStart + dayMs,
      )?.total ?? 0
      const granted = Math.max(0, Math.min(amount, maxXpPerDay - used))
      if (granted > 0) this.db.run('INSERT INTO xp_ledger (player_id, event_id, at, amount) VALUES (?, ?, ?, ?)', playerId, eventId, at, granted)
      return { status: 'applied', xp: granted }
    }
    if (event.type === 'play') {
      const gameId = cleanKey(event.gameId, 'invalid_game', 'Send the game id.')
      const itemId = event.itemId === undefined ? null : cleanKey(event.itemId, 'invalid_item', 'Send the item id.')
      if (event.correct !== undefined && typeof event.correct !== 'boolean') {
        throw new ApiError(400, 'invalid_play', 'Send correct as true or false.')
      }
      this.db.run(
        'INSERT INTO play_log (player_id, event_id, game_id, item_id, correct, at) VALUES (?, ?, ?, ?, ?, ?)',
        playerId,
        eventId,
        gameId,
        itemId,
        event.correct === undefined ? null : event.correct ? 1 : 0,
        at,
      )
      return { status: 'applied' }
    }
    if (event.type === 'streak_day') {
      const day = cleanDay(event.day, 'day')
      const latest = addDays(utcDay(nowMs), 1)
      if (day > latest || day < addDays(utcDay(nowMs), -dailyWindowDays)) {
        throw new ApiError(400, 'bad_time', 'That day is outside the days the server accepts.')
      }
      this.db.run('INSERT OR IGNORE INTO streak_days (player_id, day) VALUES (?, ?)', playerId, day)
      return { status: 'applied' }
    }
    if (event.type === 'memory_review') {
      const verseId = cleanKey(event.verseId, 'invalid_verse', 'Send the verse id.')
      if (!isRating(event.rating)) throw new ApiError(400, 'invalid_rating', 'Send rating 1 (again), 2 (hard), 3 (good) or 4 (easy).')
      const prior = this.db.get<MemoryRow>('SELECT * FROM memory_state WHERE player_id = ? AND verse_id = ?', playerId, verseId)
      if (prior && at < prior.last_review) return { status: 'stale' }
      if (!prior) {
        const tracked = this.db.get<{ count: number }>('SELECT COUNT(*) AS count FROM memory_state WHERE player_id = ?', playerId)?.count ?? 0
        if (tracked >= maxTrackedVerses) throw new ApiError(400, 'too_many_verses', 'That is more verses than the server tracks.')
      }
      const card: Card | null = prior
        ? { stability: prior.stability, difficulty: prior.difficulty, reps: prior.reps, lapses: prior.lapses, lastReview: prior.last_review, due: prior.due }
        : null
      const next = review(card, event.rating, at)
      this.db.run(
        `INSERT INTO memory_state (player_id, verse_id, stability, difficulty, reps, lapses, last_review, due)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT (player_id, verse_id) DO UPDATE SET
           stability = excluded.stability, difficulty = excluded.difficulty, reps = excluded.reps,
           lapses = excluded.lapses, last_review = excluded.last_review, due = excluded.due`,
        playerId,
        verseId,
        next.stability,
        next.difficulty,
        next.reps,
        next.lapses,
        next.lastReview,
        next.due,
      )
      return { status: 'applied' }
    }
    throw new ApiError(400, 'unknown_event', 'That event type is not used.')
  }
}

interface StoredResult {
  score: number
  result: { five: boolean[]; replay: ReturnType<typeof replayGuesses> }
  grid: string
}

function resultView(puzzle: DailyPuzzle, stored: StoredResult, duplicate: boolean) {
  const { five, replay } = stored.result
  return {
    date: puzzle.day,
    score: stored.score,
    maxScore: scoreOf(puzzle.five.length, puzzle.connections.groups.length),
    five: { correct: five.filter(Boolean).length, total: five.length, steps: five },
    connections: {
      solved: replay.solved.length,
      mistakes: replay.mistakes,
      maxMistakes,
      completed: replay.completed,
      failed: replay.failed,
      groups: puzzle.connections.groups,
    },
    grid: stored.grid,
    duplicate,
  }
}

export function streakOf(days: string[], today: string) {
  const sorted = [...new Set(days)].sort()
  let best = 0
  let run = 0
  let previous: string | null = null
  for (const day of sorted) {
    run = previous !== null && daysBetween(previous, day) === 1 ? run + 1 : 1
    best = Math.max(best, run)
    previous = day
  }
  const lastDay = sorted.at(-1) ?? null
  const alive = lastDay !== null && daysBetween(lastDay, today) <= 1
  return { current: alive ? run : 0, best, lastDay }
}

function cleanEventId(value: unknown) {
  try {
    return cleanRequestId(value)
  } catch {
    throw new ApiError(400, 'invalid_event_id', 'Send an event id of 8 to 80 letters, numbers, dashes or underscores.')
  }
}

function cleanKey(value: unknown, code: string, message: string) {
  if (typeof value !== 'string' || !/^[A-Za-z0-9._:-]{1,120}$/.test(value)) throw new ApiError(400, code, message)
  return value
}

function eventTime(value: unknown, nowMs: number) {
  if (value === undefined || value === null) return nowMs
  const parsed = typeof value === 'string' ? Date.parse(value) : Number.NaN
  if (Number.isNaN(parsed) || parsed > nowMs + maxEventSkewMs || parsed < nowMs - maxEventAgeMs) {
    throw new ApiError(400, 'bad_time', 'Send at as a recent UTC timestamp.')
  }
  return parsed
}

function round(value: number) {
  return Math.round(value * 1000) / 1000
}
