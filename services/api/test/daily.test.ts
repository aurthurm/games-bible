import assert from 'node:assert/strict'
import { mkdtempSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { test } from 'node:test'

import { createApp } from '../src/app.ts'
import { get, post, signIn } from './support/http.ts'
import { boards, fixturePacks, makeClock } from './support/fixtures.ts'

function boot(options: { clock?: () => number; contentDir?: string; dataFile?: string } = {}) {
  return createApp({ dataFile: options.dataFile ?? ':memory:', contentDir: options.contentDir ?? fixturePacks(), sweepMs: 0, clock: options.clock ?? makeClock() })
}

const solveOrder = [0, 1, 2, 3]

function groupsOf(boardId: string) {
  return boards.find((board) => board.id === boardId)!.groups.map((group) => group.words)
}

test('the daily puzzle needs a signed-in player', async () => {
  const { app } = boot()
  assert.equal((await get(app, '/v1/daily')).status, 401)
  assert.equal((await post(app, '/v1/daily/2026-11-25/result', undefined, {})).status, 401)
})

test('everyone gets the same Daily Five and board, and the response has no answer key', async () => {
  const { app } = boot()
  const ann = await signIn(app, 'Ann')
  const ben = await signIn(app, 'Ben')
  const first = await get(app, '/v1/daily?date=2026-11-25&tz=UTC', ann.token)
  const second = await get(app, '/v1/daily?date=2026-11-25&tz=UTC', ben.token)
  assert.equal(first.status, 200)
  assert.deepEqual(first.body, second.body)
  assert.equal(first.body.date, '2026-11-25')
  const steps = first.body.five.steps as { position: number; gameId: string; itemId: string; title: string }[]
  assert.equal(steps.length, 5)
  assert.deepEqual(steps.map((step) => step.gameId), ['g01-finish-the-verse', 'g03-who-am-i', 'g11-verse-scramble', 'g28-find-the-evidence', 'g03-who-am-i'])
  assert.notEqual(steps[1]!.itemId, steps[4]!.itemId)
  const board = first.body.connections as { id: string; words: string[]; groupCount: number; groupSize: number; maxMistakes: number }
  assert.equal(board.words.length, 16)
  assert.equal(new Set(board.words).size, 16)
  assert.equal(board.groupCount, 4)
  assert.equal(board.groupSize, 4)
  assert.equal(board.maxMistakes, 4)
  assert.ok(['alpha', 'bravo', 'charlie'].includes(board.id))
  assert.deepEqual([...board.words].sort(), groupsOf(board.id).flat().sort())
  assert.notDeepEqual(board.words, groupsOf(board.id).flat())
  for (const secret of ['"groups"', '"label"', '"answer":', 'group 0', 'group 1', 'withdrawn', 'duplicate-words']) {
    assert.equal(first.text.includes(secret), false, secret)
  }
  assert.equal(first.body.yours, null)
})

test('the puzzle changes by date but stays stable for a date', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Cy')
  const seen = new Set<string>()
  for (const day of ['20', '21', '22', '23', '24', '25']) {
    const one = await get(app, `/v1/daily?date=2026-11-${day}`, player.token)
    const again = await get(app, `/v1/daily?date=2026-11-${day}`, player.token)
    assert.deepEqual(one.body, again.body)
    seen.add(JSON.stringify([one.body.five, one.body.connections]))
  }
  assert.ok(seen.size > 1)
})

test('a dealt puzzle is kept when the packs change later', async () => {
  const dataFile = join(mkdtempSync(join(tmpdir(), 'bible-daily-')), 'daily.sqlite')
  const clock = makeClock()
  const one = boot({ dataFile, clock })
  const player = await signIn(one.app, 'Di')
  const before = await get(one.app, '/v1/daily?date=2026-11-25', player.token)
  const two = boot({ dataFile, clock, contentDir: fixturePacks({ empty: true }) })
  const after = await get(two.app, '/v1/daily?date=2026-11-25', player.token)
  assert.equal(after.status, 200)
  assert.deepEqual(after.body, before.body)
  const missing = await get(two.app, '/v1/daily?date=2026-11-24', player.token)
  assert.equal(missing.status, 503)
  assert.equal(missing.body.code, 'daily_unavailable')
})

test('date and time zone are validated, and tomorrow is not opened early', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Eli')
  const today = await get(app, '/v1/daily', player.token)
  assert.equal(today.body.date, '2026-11-25')
  assert.equal(today.body.today, '2026-11-25')
  assert.equal((await get(app, '/v1/daily?date=2026-11-26', player.token)).body.code, 'future_date')
  const ahead = await get(app, '/v1/daily?tz=Pacific/Kiritimati', player.token)
  assert.equal(ahead.body.date, '2026-11-26')
  assert.equal(ahead.body.tz, 'Pacific/Kiritimati')
  const phoneAhead = await get(app, '/v1/daily?tzOffsetMinutes=840', player.token)
  assert.equal(phoneAhead.body.date, '2026-11-26')
  assert.equal(phoneAhead.body.today, '2026-11-26')
  assert.equal(phoneAhead.body.tz, 'UTC+14:00')
  assert.equal((await get(app, '/v1/daily?date=2026-11-26&tzOffsetMinutes=840', player.token)).status, 200)
  assert.equal((await get(app, '/v1/daily?date=2026-11-26&tzOffsetMinutes=0', player.token)).body.code, 'future_date')
  assert.equal((await get(app, '/v1/daily?tzOffsetMinutes=-660', player.token)).body.today, '2026-11-24')
  assert.equal((await get(app, '/v1/daily?tz=Pacific/Pago_Pago&tzOffsetMinutes=840', player.token)).body.tz, 'Pacific/Pago_Pago')
  for (const bad of ['841', '-841', 'abc', '1.5', '60min']) {
    assert.equal((await get(app, `/v1/daily?tzOffsetMinutes=${bad}`, player.token)).body.code, 'invalid_timezone')
  }
  const behind = await get(app, '/v1/daily?tz=Pacific/Pago_Pago&date=2026-11-24', player.token)
  assert.equal(behind.status, 200)
  assert.equal((await get(app, '/v1/daily?date=2026-02-30', player.token)).body.code, 'invalid_date')
  assert.equal((await get(app, '/v1/daily?date=nope', player.token)).body.code, 'invalid_date')
  assert.equal((await get(app, '/v1/daily?tz=Mars/Base', player.token)).body.code, 'invalid_timezone')
  const old = await get(app, '/v1/daily?date=2026-09-01', player.token)
  assert.equal(old.status, 404)
  assert.equal(old.body.code, 'puzzle_not_found')
})

test('a phone ahead of UTC can open and post its own day by sending its offset', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Jo')
  const body = { five: [true, true, true, true, true], connections: { guesses: [] } }
  assert.equal((await post(app, '/v1/daily/2026-11-26/result', player.token, body)).body.code, 'future_date')
  assert.equal((await post(app, '/v1/daily/2026-11-26/result?tzOffsetMinutes=900', player.token, body)).body.code, 'invalid_timezone')
  const sent = await post(app, '/v1/daily/2026-11-26/result?tzOffsetMinutes=840', player.token, body)
  assert.equal(sent.status, 200)
  assert.equal(sent.body.score, 500)
})

test('a result is scored, stored once, and returns a spoiler-free share grid', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Fay')
  const other = await signIn(app, 'Gus')
  const puzzle = await get(app, '/v1/daily?date=2026-11-25', player.token)
  const groups = groupsOf(puzzle.body.connections.id)
  const oneAway = [...groups[1]!.slice(0, 3), groups[2]![0]!]
  const guesses = [groups[0]!, oneAway, ...solveOrder.slice(1).map((index) => groups[index]!)]
  const sent = await post(app, '/v1/daily/2026-11-25/result', player.token, {
    five: [true, true, false, true, true],
    connections: { guesses },
  })
  assert.equal(sent.status, 200)
  assert.equal(sent.body.score, 4 * 100 + 4 * 100)
  assert.equal(sent.body.maxScore, 900)
  assert.equal(sent.body.duplicate, false)
  assert.deepEqual(sent.body.five, { correct: 4, total: 5, steps: [true, true, false, true, true] })
  assert.equal(sent.body.connections.solved, 4)
  assert.equal(sent.body.connections.mistakes, 1)
  assert.equal(sent.body.connections.completed, true)
  assert.equal(sent.body.connections.groups.length, 4)
  assert.equal(
    sent.body.grid,
    ['Bible Games Daily 2026-11-25', 'Five 🟩🟩🟥🟩🟩 4/5', 'Connections 4/4', '🟨🟨🟨🟨', '🟩🟩🟩🟦', '🟩🟩🟩🟩', '🟦🟦🟦🟦', '🟪🟪🟪🟪'].join('\n'),
  )
  for (const word of groups.flat()) assert.equal(sent.body.grid.includes(word), false)

  const again = await post(app, '/v1/daily/2026-11-25/result', player.token, { five: [false, false, false, false, false], connections: { guesses: [] } })
  assert.equal(again.status, 200)
  assert.equal(again.body.duplicate, true)
  assert.equal(again.body.score, 800)
  assert.equal(again.body.grid, sent.body.grid)

  const mine = await get(app, '/v1/daily?date=2026-11-25', player.token)
  assert.equal(mine.body.yours.score, 800)
  assert.equal(mine.body.yours.grid, sent.body.grid)
  const theirs = await get(app, '/v1/daily?date=2026-11-25', other.token)
  assert.equal(theirs.body.yours, null)

  const second = await post(app, '/v1/daily/2026-11-25/result', other.token, { five: [true, true, true, true, true], connections: { guesses: [] } })
  assert.equal(second.body.score, 500)
  assert.equal(second.body.grid, ['Bible Games Daily 2026-11-25', 'Five 🟩🟩🟩🟩🟩 5/5', 'Connections 0/4'].join('\n'))
})

test('four mistakes end the board and nothing more can be guessed', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Hal')
  const puzzle = await get(app, '/v1/daily?date=2026-11-25', player.token)
  const groups = groupsOf(puzzle.body.connections.id)
  const miss = (shift: number) => [groups[0]![0]!, groups[0]![1]!, groups[1]![shift]!, groups[2]![shift]!]
  const failed = await post(app, '/v1/daily/2026-11-25/result', player.token, {
    five: [false, false, false, false, false],
    connections: { guesses: [miss(0), miss(1), miss(2), miss(3)] },
  })
  assert.equal(failed.status, 200)
  assert.equal(failed.body.connections.failed, true)
  assert.equal(failed.body.connections.mistakes, 4)
  assert.equal(failed.body.score, 0)

  const over = await signIn(app, 'Ida')
  const extra = await post(app, '/v1/daily/2026-11-25/result', over.token, {
    five: [true, true, true, true, true],
    connections: { guesses: [miss(0), miss(1), miss(2), miss(3), groups[3]!] },
  })
  assert.equal(extra.status, 400)
  assert.equal(extra.body.code, 'invalid_guesses')
})

test('bad results are rejected and do not use up the one attempt', async () => {
  const { app } = boot()
  const player = await signIn(app, 'Joy')
  const puzzle = await get(app, '/v1/daily?date=2026-11-25', player.token)
  const groups = groupsOf(puzzle.body.connections.id)
  const send = (body: unknown) => post(app, '/v1/daily/2026-11-25/result', player.token, body)
  assert.equal((await send({ five: [true], connections: { guesses: [] } })).body.code, 'invalid_result')
  assert.equal((await send({ five: [1, 1, 1, 1, 1], connections: { guesses: [] } })).body.code, 'invalid_result')
  assert.equal((await send({ five: [true, true, true, true, true] })).body.code, 'invalid_result')
  assert.equal((await send({ five: [true, true, true, true, true], connections: { guesses: [['x', 'y', 'z', 'w']] } })).body.code, 'invalid_guesses')
  assert.equal((await send({ five: [true, true, true, true, true], connections: { guesses: [groups[0]!.slice(0, 3)] } })).body.code, 'invalid_guesses')
  assert.equal((await send({ five: [true, true, true, true, true], connections: { guesses: [groups[0], groups[0]] } })).body.code, 'invalid_guesses')
  const repeated = [groups[0]![0]!, groups[0]![0]!, groups[0]![1]!, groups[0]![2]!]
  assert.equal((await send({ five: [true, true, true, true, true], connections: { guesses: [repeated] } })).body.code, 'invalid_guesses')
  const reused = [groups[0]![0]!, groups[1]![0]!, groups[1]![1]!, groups[1]![2]!]
  assert.equal((await send({ five: [true, true, true, true, true], connections: { guesses: [groups[0], reused] } })).body.code, 'invalid_guesses')
  assert.equal((await post(app, '/v1/daily/2026-11-26/result', player.token, { five: [], connections: {} })).body.code, 'future_date')
  const lowercase = groups[0]!.map((word) => word.toLowerCase())
  const fine = await send({ five: [true, true, true, true, true], connections: { guesses: [lowercase] } })
  assert.equal(fine.status, 200)
  assert.equal(fine.body.connections.solved, 1)
})
