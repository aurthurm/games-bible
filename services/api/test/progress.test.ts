import assert from 'node:assert/strict'
import { test } from 'node:test'

import { createApp } from '../src/app.ts'
import { dayMs, review } from '../src/fsrs.ts'
import { isoWeekById, isoWeekOf } from '../src/dates.ts'
import { streakOf } from '../src/retention.ts'
import { get, post, signIn } from './support/http.ts'
import { fixturePacks, makeClock } from './support/fixtures.ts'

const contentDir = fixturePacks()

function boot(clock = makeClock()) {
  return { ...createApp({ dataFile: ':memory:', contentDir, sweepMs: 0, clock }), clock }
}

let counter = 0
function eid() {
  counter += 1
  return `event-${String(counter).padStart(6, '0')}`
}

function ago(clock: () => number, ms: number) {
  return new Date(clock() - ms).toISOString()
}

const sync = (app: Parameters<typeof post>[0], token: string, events: unknown[]) => post(app, '/v1/sync/events', token, { events })
const progress = (app: Parameters<typeof get>[0], token: string, query = '') => get(app, `/v1/me/progress${query}`, token)

test('syncing needs a player and a sane event list', async () => {
  const { app } = boot()
  assert.equal((await post(app, '/v1/sync/events', undefined, { events: [] })).status, 401)
  assert.equal((await get(app, '/v1/me/progress')).status, 401)
  const player = await signIn(app, 'Ann')
  assert.equal((await post(app, '/v1/sync/events', player.token, {})).body.code, 'invalid_events')
  assert.equal((await sync(app, player.token, [])).body.code, 'invalid_events')
  const many = Array.from({ length: 101 }, () => ({ eventId: eid(), type: 'xp', amount: 1 }))
  const tooMany = await sync(app, player.token, many)
  assert.equal(tooMany.status, 400)
  assert.equal(tooMany.body.code, 'too_many_events')
})

test('events are idempotent by event id, so a retried batch changes nothing', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Ben')
  const batch = [
    { eventId: eid(), type: 'xp', amount: 40 },
    { eventId: eid(), type: 'play', gameId: 'g01-finish-the-verse', itemId: 'fv-1', correct: true },
    { eventId: eid(), type: 'streak_day', day: '2026-11-25' },
    { eventId: eid(), type: 'memory_review', verseId: 'JHN.3.16', rating: 3 },
  ]
  const first = await sync(app, player.token, batch)
  assert.equal(first.status, 200)
  assert.equal(first.body.applied, 4)
  assert.equal(first.body.duplicates, 0)
  const before = (await progress(app, player.token)).body
  const retry = await sync(app, player.token, [...batch, batch[0]])
  assert.equal(retry.body.applied, 0)
  assert.equal(retry.body.duplicates, 5)
  assert.deepEqual((retry.body.results as { status: string }[]).map((row) => row.status), Array(5).fill('duplicate'))
  assert.deepEqual((await progress(app, player.token)).body, before)
  const together = await sync(app, player.token, [{ eventId: 'event-same-01', type: 'xp', amount: 5 }, { eventId: 'event-same-01', type: 'xp', amount: 5 }])
  assert.deepEqual((together.body.results as { status: string }[]).map((row) => row.status), ['applied', 'duplicate'])
  assert.equal((await progress(app, player.token)).body.xp.total, 45)
})

test('one bad event does not stop the rest of the batch', async () => {
  const { app, clock } = boot()
  const player = await signIn(app, 'Cat')
  const result = await sync(app, player.token, [
    { eventId: eid(), type: 'xp', amount: 10 },
    { eventId: 'x', type: 'xp', amount: 10 },
    { eventId: eid(), type: 'xp', amount: 0 },
    { eventId: eid(), type: 'xp', amount: 501 },
    { eventId: eid(), type: 'xp', amount: 1.5 },
    { eventId: eid(), type: 'nonsense' },
    { eventId: eid(), type: 'play' },
    { eventId: eid(), type: 'play', gameId: 'g01', correct: 'yes' },
    { eventId: eid(), type: 'memory_review', verseId: 'JHN.3.16', rating: 5 },
    { eventId: eid(), type: 'memory_review', verseId: 'has space', rating: 3 },
    { eventId: eid(), type: 'streak_day', day: '2026-13-01' },
    { eventId: eid(), type: 'streak_day', day: '2026-11-30' },
    { eventId: eid(), type: 'xp', amount: 10, at: new Date(clock() + 3_600_000).toISOString() },
    { eventId: eid(), type: 'xp', amount: 10, at: ago(clock, 40 * dayMs) },
    'junk',
    { eventId: eid(), type: 'xp', amount: 20, at: ago(clock, 1000) },
  ])
  const codes = (result.body.results as { status: string; code?: string }[]).map((row) => row.code ?? row.status)
  assert.deepEqual(codes, [
    'applied',
    'invalid_event_id',
    'invalid_xp',
    'invalid_xp',
    'invalid_xp',
    'unknown_event',
    'invalid_game',
    'invalid_play',
    'invalid_rating',
    'invalid_verse',
    'invalid_date',
    'bad_time',
    'bad_time',
    'bad_time',
    'invalid_event_id',
    'applied',
  ])
  assert.equal(result.body.applied, 2)
  assert.equal(result.body.invalid, 14)
  assert.equal((await progress(app, player.token)).body.xp.total, 30)
})

test('xp totals split by ISO week and a daily cap limits farming', async () => {
  const { app, clock } = boot()
  const player = await signIn(app, 'Dee')
  await sync(app, player.token, [
    { eventId: eid(), type: 'xp', amount: 100, at: ago(clock, 5 * dayMs) },
    { eventId: eid(), type: 'xp', amount: 50 },
  ])
  const split = (await progress(app, player.token)).body
  assert.equal(split.week, '2026-W48')
  assert.deepEqual(split.xp, { total: 150, week: 50 })
  const farm = await sync(
    app,
    player.token,
    Array.from({ length: 5 }, () => ({ eventId: eid(), type: 'xp', amount: 500, at: ago(clock, 60_000) })),
  )
  assert.deepEqual((farm.body.results as { xp: number }[]).map((row) => row.xp), [500, 500, 500, 450, 0])
  assert.equal(farm.body.applied, 5)
  assert.equal((await progress(app, player.token)).body.xp.week, 2000)
})

test('streaks count consecutive days and lapse when a day is missed', async () => {
  const { app, clock } = boot()
  const player = await signIn(app, 'Eve')
  await sync(
    app,
    player.token,
    ['2026-11-17', '2026-11-18', '2026-11-19', '2026-11-22', '2026-11-23', '2026-11-24', '2026-11-25'].map((day) => ({ eventId: eid(), type: 'streak_day', day })),
  )
  assert.deepEqual((await progress(app, player.token)).body.streak, { current: 4, best: 4, lastDay: '2026-11-25' })
  await sync(app, player.token, [{ eventId: eid(), type: 'streak_day', day: '2026-11-25' }])
  assert.equal((await progress(app, player.token)).body.streak.current, 4)
  clock.advance(dayMs)
  assert.equal((await progress(app, player.token)).body.streak.current, 4)
  clock.advance(dayMs)
  assert.deepEqual((await progress(app, player.token)).body.streak, { current: 0, best: 4, lastDay: '2026-11-25' })
  const kiritimati = (await progress(app, player.token, '?tz=Pacific/Kiritimati')).body.streak
  assert.equal(kiritimati.current, 0)
  assert.equal((await progress(app, player.token, '?tz=Nowhere/Land')).body.code, 'invalid_timezone')
})

test('progress reads the streak against the phone offset, like the daily puzzle', async () => {
  const { app, clock } = boot()
  const player = await signIn(app, 'Fay')
  await sync(app, player.token, [{ eventId: eid(), type: 'streak_day', day: '2026-11-25' }])
  clock.set(Date.parse('2026-11-26T20:00:00Z'))
  assert.equal((await progress(app, player.token)).body.streak.current, 1)
  assert.equal((await progress(app, player.token, '?tzOffsetMinutes=0')).body.streak.current, 1)
  assert.equal((await progress(app, player.token, '?tzOffsetMinutes=840')).body.streak.current, 0)
  assert.equal((await progress(app, player.token, '?tzOffsetMinutes=-840')).body.streak.current, 1)
  clock.set(Date.parse('2026-11-27T05:00:00Z'))
  assert.equal((await progress(app, player.token)).body.streak.current, 0)
  assert.equal((await progress(app, player.token, '?tzOffsetMinutes=-600')).body.streak.current, 1)
  assert.equal((await progress(app, player.token, '?tz=Pacific/Pago_Pago&tzOffsetMinutes=840')).body.streak.current, 1)
  assert.deepEqual((await progress(app, player.token, '?tzOffsetMinutes=-600')).body.streak, { current: 1, best: 1, lastDay: '2026-11-25' })
})

test('progress rejects an offset that is not whole minutes within a day of UTC', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Gus')
  for (const bad of ['841', '-841', '1.5', 'abc', '60min']) {
    const reply = await progress(app, player.token, `?tzOffsetMinutes=${bad}`)
    assert.equal(reply.status, 400, bad)
    assert.equal(reply.body.code, 'invalid_timezone', bad)
  }
  assert.equal((await progress(app, player.token, '?tzOffsetMinutes=840')).status, 200)
  assert.equal((await progress(app, player.token, '?tzOffsetMinutes=-840')).status, 200)
  assert.equal((await progress(app, player.token, '?tzOffsetMinutes=')).status, 200)
})

test('streakOf handles gaps, repeats and a day still in progress', () => {
  assert.deepEqual(streakOf([], '2026-11-25'), { current: 0, best: 0, lastDay: null })
  assert.deepEqual(streakOf(['2026-11-24', '2026-11-24'], '2026-11-25'), { current: 1, best: 1, lastDay: '2026-11-24' })
  assert.deepEqual(streakOf(['2026-11-01', '2026-11-02', '2026-11-03', '2026-11-10'], '2026-11-10'), { current: 1, best: 3, lastDay: '2026-11-10' })
  assert.equal(streakOf(['2026-11-20'], '2026-11-25').current, 0)
})

test('plays are counted per game', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Fox')
  await sync(app, player.token, [
    { eventId: eid(), type: 'play', gameId: 'g01-finish-the-verse', itemId: 'fv-1', correct: true },
    { eventId: eid(), type: 'play', gameId: 'g01-finish-the-verse', correct: false },
    { eventId: eid(), type: 'play', gameId: 'g03-who-am-i' },
  ])
  const plays = (await progress(app, player.token)).body.plays
  assert.deepEqual(plays, { total: 3, byGame: { 'g01-finish-the-verse': 2, 'g03-who-am-i': 1 } })
})

test('memory reviews keep per-verse FSRS state and list what is due', async () => {
  const { app, clock, bible } = boot()
  const player = await signIn(app, 'Gil')
  const other = await signIn(app, 'Hue')
  const start = clock() - 5 * dayMs
  const at = (ms: number) => new Date(ms).toISOString()
  await sync(app, player.token, [
    { eventId: eid(), type: 'memory_review', verseId: 'JHN.3.16', rating: 3, at: at(start) },
    { eventId: eid(), type: 'memory_review', verseId: 'PSA.23.1', rating: 3, at: at(clock()) },
    { eventId: eid(), type: 'memory_review', verseId: 'ROM.8.28', rating: 1, at: at(start) },
  ])
  const first = (await progress(app, player.token)).body.memory
  assert.equal(first.tracked, 3)
  assert.equal(first.dueCount, 2)
  assert.deepEqual(first.due.map((row: { verseId: string }) => row.verseId), ['ROM.8.28', 'JHN.3.16'])
  const john = first.due[1]
  const expected = review(null, 3, start)
  assert.equal(john.stability, Math.round(expected.stability * 1000) / 1000)
  assert.equal(john.dueAt, new Date(expected.due).toISOString())
  assert.equal(john.reps, 1)
  assert.ok(john.retrievability < 0.9 && john.retrievability > 0.5)
  assert.equal(first.due[0].lapses, 0)

  const second = await sync(app, player.token, [{ eventId: eid(), type: 'memory_review', verseId: 'JHN.3.16', rating: 4, at: at(clock()) }])
  assert.equal(second.body.applied, 1)
  const after = (await progress(app, player.token)).body.memory
  assert.equal(after.dueCount, 1)
  assert.deepEqual(after.due.map((row: { verseId: string }) => row.verseId), ['ROM.8.28'])
  const limited = (await progress(app, player.token, '?limit=1')).body.memory
  assert.equal(limited.due.length, 1)
  assert.equal(limited.dueCount, 1)

  const lapse = await sync(app, player.token, [{ eventId: eid(), type: 'memory_review', verseId: 'JHN.3.16', rating: 1, at: at(clock() + 1000) }])
  assert.equal(lapse.body.applied, 1)
  const state = bible.db.get<{ reps: number; lapses: number; stability: number }>(
    `SELECT reps, lapses, stability FROM memory_state WHERE player_id = ? AND verse_id = 'JHN.3.16'`,
    player.playerId,
  )
  assert.equal(state?.reps, 3)
  assert.equal(state?.lapses, 1)
  assert.ok(state!.stability < review(review(expected, 4, clock()), 3, clock()).stability)

  const stale = await sync(app, player.token, [{ eventId: eid(), type: 'memory_review', verseId: 'JHN.3.16', rating: 4, at: at(start) }])
  assert.equal(stale.body.stale, 1)
  assert.equal(stale.body.applied, 0)

  const none = (await progress(app, other.token)).body
  assert.deepEqual(none.memory, { tracked: 0, dueCount: 0, due: [] })
  assert.deepEqual(none.xp, { total: 0, week: 0 })
  assert.deepEqual(none.streak, { current: 0, best: 0, lastDay: null })
})

test('syncing is rate limited per player', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Ivy')
  let last = 200
  for (let index = 0; index < 61; index += 1) last = (await sync(app, player.token, [{ eventId: eid(), type: 'xp', amount: 1 }])).status
  assert.equal(last, 429)
})

test('ISO week helpers agree at year boundaries', () => {
  assert.equal(isoWeekOf(Date.parse('2026-01-01T00:00:00Z')).id, '2026-W01')
  assert.equal(isoWeekOf(Date.parse('2027-01-01T12:00:00Z')).id, '2026-W53')
  assert.equal(isoWeekOf(Date.parse('2024-12-30T00:00:00Z')).id, '2025-W01')
  const week = isoWeekById('2026-W48')
  assert.equal(new Date(week.startMs).toISOString(), '2026-11-23T00:00:00.000Z')
  assert.equal(week.endMs - week.startMs, 7 * dayMs)
  assert.throws(() => isoWeekById('2026-W54'))
  assert.throws(() => isoWeekById('2025-W53'))
  assert.throws(() => isoWeekById('2026-48'))
})

test('a weekly league ranks group members by XP earned this ISO week', async () => {
  const { app, clock } = boot()
  const host = await signIn(app, 'Alice')
  const bob = await signIn(app, 'Bob')
  const cara = await signIn(app, 'Cara')
  const dan = await signIn(app, 'Dan')
  const outsider = await signIn(app, 'Zed')
  const tenant = await post(app, '/v1/tenants', host.token, { name: 'Grace Chapel', slug: 'grace-chapel' })
  for (const member of [bob, cara, dan]) {
    await post(app, '/v1/tenants/grace-chapel/join', member.token, { code: tenant.body.inviteCode })
  }
  await sync(app, host.token, [{ eventId: eid(), type: 'xp', amount: 300 }, { eventId: eid(), type: 'xp', amount: 450, at: ago(clock, 8 * dayMs) }, { eventId: eid(), type: 'xp', amount: 450, at: ago(clock, 8 * dayMs) }])
  await sync(app, bob.token, [{ eventId: eid(), type: 'xp', amount: 300 }])
  await sync(app, cara.token, [{ eventId: eid(), type: 'xp', amount: 100 }])
  await sync(app, outsider.token, [{ eventId: eid(), type: 'xp', amount: 500 }])

  const board = await get(app, '/v1/tenants/grace-chapel/league', cara.token)
  assert.equal(board.status, 200)
  assert.equal(board.body.week, '2026-W48')
  assert.equal(board.body.startsAt, '2026-11-23T00:00:00.000Z')
  assert.equal(board.body.endsAt, '2026-11-30T00:00:00.000Z')
  assert.deepEqual(
    board.body.entries.map((row: { displayName: string; xp: number; rank: number; you: boolean }) => [row.rank, row.displayName, row.xp, row.you]),
    [[1, 'Alice', 300, false], [1, 'Bob', 300, false], [3, 'Cara', 100, true], [4, 'Dan', 0, false]],
  )
  assert.deepEqual(board.body.you, { rank: 3, xp: 100 })
  assert.equal(board.text.includes('Zed'), false)
  assert.equal(board.text.includes('token'), false)

  const last = await get(app, '/v1/tenants/grace-chapel/league?week=2026-W47', bob.token)
  assert.deepEqual(last.body.entries.map((row: { displayName: string; xp: number }) => [row.displayName, row.xp]), [['Alice', 900], ['Bob', 0], ['Cara', 0], ['Dan', 0]])
  assert.equal((await get(app, '/v1/tenants/grace-chapel/league?week=soon', bob.token)).body.code, 'invalid_week')

  const hidden = await get(app, '/v1/tenants/grace-chapel/league', outsider.token)
  assert.equal(hidden.status, 404)
  assert.equal((await get(app, '/v1/tenants/nowhere/league', outsider.token)).status, 404)
  assert.equal((await get(app, '/v1/tenants/grace-chapel/league')).status, 401)

  const world = await get(app, '/v1/tenants/global/league', outsider.token)
  assert.equal(world.body.entries[0].displayName, 'Zed')
  assert.equal(world.body.entries.length, 5)
  assert.equal(world.body.you.rank, 1)

  clock.advance(7 * dayMs)
  const fresh = await get(app, '/v1/tenants/grace-chapel/league', bob.token)
  assert.equal(fresh.body.week, '2026-W49')
  assert.deepEqual(fresh.body.entries.map((row: { xp: number }) => row.xp), [0, 0, 0, 0])
})
