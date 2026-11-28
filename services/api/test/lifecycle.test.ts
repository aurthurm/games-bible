import assert from 'node:assert/strict'
import { mkdtempSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { test } from 'node:test'

import { createApp } from '../src/app.ts'
import { Db, openDb } from '../src/db.ts'
import { RateLimiter } from '../src/limits.ts'
import { roomPoints } from '../src/scoring.ts'
import { get, post, signIn } from './support/http.ts'
import { fixturePacks, makeClock } from './support/fixtures.ts'

const contentDir = fixturePacks()

type Options = Partial<Parameters<typeof createApp>[0]>

function boot(options: Options = {}) {
  const clock = options.clock ?? makeClock()
  return { ...createApp({ dataFile: ':memory:', contentDir, sweepMs: 0, clock, ...options }), clock: clock as ReturnType<typeof makeClock> }
}

type Booted = ReturnType<typeof boot>
type Person = { playerId: string; token: string }

async function lobby(booted: Booted, names: string[], room: Record<string, unknown> = {}) {
  const people: Person[] = []
  for (const name of names) people.push(await signIn(booted.app, name))
  const created = await post(booted.app, '/v1/tenants/global/rooms', people[0]!.token, { gameId: 'quiz-trail', questionCount: 3, ...room })
  assert.equal(created.status, 201)
  const roomId = created.body.roomId as string
  for (const person of people.slice(1)) {
    assert.equal((await post(booted.app, '/v1/rooms/join', person.token, { tenantSlug: 'global', code: created.body.code })).status, 200)
  }
  return { people, roomId, code: created.body.code as string }
}

async function open(booted: Booted, roomId: string, host: Person) {
  const started = await post(booted.app, `/v1/rooms/${roomId}/start`, host.token)
  assert.equal(started.status, 200)
  return started.body.question.itemId as string
}

let requests = 0
function answer(booted: Booted, roomId: string, person: Person, itemId: string, value: string) {
  requests += 1
  return post(booted.app, `/v1/rooms/${roomId}/answers`, person.token, { itemId, answer: value, requestId: `request-${requests}-${person.playerId}` })
}

async function eventTypes(booted: Booted, roomId: string, person: Person) {
  const events = await get(booted.app, `/v1/rooms/${roomId}/events?after=0`, person.token)
  return (events.body.events as { type: string; payload: Record<string, unknown> }[])
}

function connect(booted: Booted, person: Person, roomId: string) {
  return booted.bible.connect({ id: person.playerId, displayName: 'Guest' }, roomId)
}

function socket(booted: Booted, roomId: string, playerId: string) {
  const messages: { type: string }[] = []
  const closed: (number | undefined)[] = []
  booted.bible.hub.join(roomId, {
    playerId,
    send: (data) => messages.push(JSON.parse(data) as { type: string }),
    close: (code) => closed.push(code),
  })
  return { messages, closed }
}

test('rule 2 pays 1000 at the start of a round, falling to 500 at the deadline', () => {
  assert.equal(roomPoints(2, 0, 20_000), 1000)
  assert.equal(roomPoints(2, 5_000, 20_000), 875)
  assert.equal(roomPoints(2, 10_000, 20_000), 750)
  assert.equal(roomPoints(2, 20_000, 20_000), 500)
  assert.equal(roomPoints(2, 90_000, 20_000), 500)
  assert.equal(roomPoints(2, -50, 20_000), 1000)
  assert.equal(roomPoints(1, 0, 0), 100)
})

test('a live room scores by server receive time and stores the rule version', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Ann', 'Ben', 'Cy'], { roundSeconds: 20 })
  const [host, ben, cy] = people as [Person, Person, Person]
  const opened = Date.parse('2026-11-25T10:00:00Z')
  const started = await post(booted.app, `/v1/rooms/${roomId}/start`, host.token)
  assert.deepEqual(started.body.scoring, { rule: 2, maxPoints: 1000 })
  assert.equal(started.body.roundSeconds, 20)
  assert.equal(started.body.deadlineAt, new Date(opened + 20_000).toISOString())
  assert.equal(started.body.serverTime, new Date(opened).toISOString())
  const itemId = started.body.question.itemId as string
  const events = await eventTypes(booted, roomId, host)
  const round = events.find((event) => event.type === 'round_opened')!
  assert.equal(round.payload.deadlineAt, new Date(opened + 20_000).toISOString())
  assert.equal(round.payload.roundSeconds, 20)
  assert.equal(JSON.stringify(round).includes('"answer"'), false)

  const fast = await answer(booted, roomId, host, itemId, 'Right')
  assert.equal(fast.body.points, 1000)
  booted.clock.advance(10_000)
  const slow = await answer(booted, roomId, ben, itemId, 'Right')
  assert.equal(slow.body.points, 750)
  const wrong = await answer(booted, roomId, cy, itemId, 'Wrong A')
  assert.equal(wrong.body.correct, false)
  assert.equal(wrong.body.points, 0)

  const snapshot = await get(booted.app, `/v1/rooms/${roomId}`, host.token)
  assert.equal(snapshot.body.revealed, true)
  assert.equal(snapshot.body.deadlineAt, null)
  const totals = new Map((snapshot.body.totals as { playerId: string; points: number }[]).map((row) => [row.playerId, row.points]))
  assert.deepEqual([totals.get(host.playerId), totals.get(ben.playerId), totals.get(cy.playerId)], [1000, 750, 0])
  const stored = booted.bible.db.get<{ score_rule: number; round_seconds: number }>('SELECT score_rule, round_seconds FROM rooms WHERE id = ?', roomId)
  assert.deepEqual({ ...stored }, { score_rule: 2, round_seconds: 20 })
  const elapsed = booted.bible.db.get<{ elapsed_ms: number }>('SELECT elapsed_ms FROM answers WHERE room_id = ? AND player_id = ?', roomId, ben.playerId)
  assert.equal(elapsed?.elapsed_ms, 10_000)
})

test('a room that predates the speed rule keeps flat points and no deadline', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Dee', 'Eli'])
  booted.bible.db.run('UPDATE rooms SET score_rule = 1, round_seconds = 0 WHERE id = ?', roomId)
  const itemId = await open(booted, roomId, people[0]!)
  booted.clock.advance(3_600_000)
  assert.equal(booted.bible.sweepRounds(), 0)
  const result = await answer(booted, roomId, people[0]!, itemId, 'Right')
  assert.equal(result.body.points, 100)
  const snapshot = await get(booted.app, `/v1/rooms/${roomId}`, people[1]!.token)
  assert.equal(snapshot.body.deadlineAt, null)
  assert.equal(snapshot.body.revealed, false)
})

test('the round reveals itself at the deadline and closes the question', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Fay', 'Gus'], { roundSeconds: 10 })
  const [host, gus] = people as [Person, Person]
  const itemId = await open(booted, roomId, host)
  await answer(booted, roomId, host, itemId, 'Right')
  booted.clock.advance(9_999)
  assert.equal(booted.bible.sweepRounds(), 0)
  booted.clock.advance(1)
  assert.equal(booted.bible.sweepRounds(), 1)
  assert.equal(booted.bible.sweepRounds(), 0)
  const types = (await eventTypes(booted, roomId, host)).map((event) => event.type)
  assert.equal(types.filter((type) => type === 'round_revealed').length, 1)
  const late = await answer(booted, roomId, gus, itemId, 'Right')
  assert.equal(late.status, 409)
  assert.equal(late.body.code, 'round_closed')
  const next = await post(booted.app, `/v1/rooms/${roomId}/next`, host.token)
  assert.equal(next.status, 200)
  assert.equal(next.body.deadlineAt, new Date(booted.clock() + 10_000).toISOString())
  assert.equal(next.body.revealed, false)
})

test('a late answer is refused even before a sweep has run', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Hal', 'Ivy'], { roundSeconds: 10 })
  const itemId = await open(booted, roomId, people[0]!)
  booted.clock.advance(10_000)
  const late = await answer(booted, roomId, people[1]!, itemId, 'Right')
  assert.equal(late.status, 409)
  assert.equal(late.body.code, 'round_closed')
  const snapshot = await get(booted.app, `/v1/rooms/${roomId}`, people[1]!.token)
  assert.equal(snapshot.body.revealed, true)
})

test('the background sweep reveals an expired round without any request', async () => {
  const booted = boot({ sweepMs: 10 })
  const { people, roomId } = await lobby(booted, ['Jon', 'Kay'], { roundSeconds: 5 })
  await open(booted, roomId, people[0]!)
  booted.clock.advance(5_000)
  await new Promise((resolve) => setTimeout(resolve, 80))
  const revealed = booted.bible.db.get<{ type: string }>(`SELECT type FROM events WHERE room_id = ? AND type = 'round_revealed'`, roomId)
  assert.equal(revealed?.type, 'round_revealed')
})

test('round length is clamped between 5 and 120 seconds', async () => {
  const booted = boot()
  const short = await lobby(booted, ['Lou'], { roundSeconds: 1 })
  const long = await post(booted.app, '/v1/tenants/global/rooms', short.people[0]!.token, { gameId: 'quiz-trail', roundSeconds: 900 })
  assert.equal((await get(booted.app, `/v1/rooms/${short.roomId}`, short.people[0]!.token)).body.roundSeconds, 5)
  assert.equal((await get(booted.app, `/v1/rooms/${long.body.roomId}`, short.people[0]!.token)).body.roundSeconds, 120)
  const bad = await post(booted.app, '/v1/tenants/global/rooms', short.people[0]!.token, { gameId: 'quiz-trail', roundSeconds: 'soon' })
  assert.equal(bad.status, 400)
})

test('a removed player stops receiving live events and the socket is closed', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Max', 'Nia', 'Oli'])
  const [host, nia, oli] = people as [Person, Person, Person]
  const removed = socket(booted, roomId, nia.playerId)
  const staying = socket(booted, roomId, oli.playerId)
  const response = await post(booted.app, `/v1/rooms/${roomId}/remove`, host.token, { playerId: nia.playerId })
  assert.equal(response.status, 200)
  assert.deepEqual(removed.closed, [4403])
  assert.equal(booted.bible.hub.connected(roomId, nia.playerId), false)
  assert.equal(booted.bible.hub.connected(roomId, oli.playerId), true)
  const before = removed.messages.length
  await open(booted, roomId, host)
  assert.equal(removed.messages.length, before)
  assert.ok(staying.messages.some((message) => message.type === 'round_opened'))
  assert.equal((await get(booted.app, `/v1/rooms/${roomId}`, nia.token)).status, 404)
})

test('a player who leaves stops receiving live events', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Pam', 'Quin'])
  const gone = socket(booted, roomId, people[1]!.playerId)
  assert.equal((await post(booted.app, `/v1/rooms/${roomId}/leave`, people[1]!.token)).status, 200)
  assert.deepEqual(gone.closed, [4403])
  await open(booted, roomId, people[0]!)
  assert.equal(gone.messages.some((message) => message.type === 'round_opened'), false)
})

test('when the host leaves, the room passes to a connected player or the longest-joined one', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Rae', 'Sol', 'Tia'])
  const [host, sol, tia] = people as [Person, Person, Person]
  connect(booted, tia, roomId)
  const left = await post(booted.app, `/v1/rooms/${roomId}/leave`, host.token)
  assert.equal(left.status, 200)
  const snapshot = await get(booted.app, `/v1/rooms/${roomId}`, sol.token)
  assert.equal(snapshot.body.hostPlayerId, tia.playerId)
  assert.equal(snapshot.body.youAreHost, false)
  assert.equal((await get(booted.app, `/v1/rooms/${roomId}`, tia.token)).body.youAreHost, true)
  const changed = (await eventTypes(booted, roomId, sol)).find((event) => event.type === 'host_changed')
  assert.equal(changed?.payload.playerId, tia.playerId)
  const started = await post(booted.app, `/v1/rooms/${roomId}/start`, tia.token)
  assert.equal(started.status, 200)
  assert.equal((await post(booted.app, `/v1/rooms/${roomId}/start`, host.token)).status, 404)
})

test('with nobody connected the longest-joined remaining player becomes host', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Uma', 'Vic', 'Wes'])
  await post(booted.app, `/v1/rooms/${roomId}/leave`, people[0]!.token)
  const snapshot = await get(booted.app, `/v1/rooms/${roomId}`, people[2]!.token)
  assert.equal(snapshot.body.hostPlayerId, people[1]!.playerId)
})

test('a room closes when the last player leaves and cannot be joined again', async () => {
  const booted = boot()
  const { people, roomId, code } = await lobby(booted, ['Xan', 'Yul'])
  await post(booted.app, `/v1/rooms/${roomId}/leave`, people[1]!.token)
  await post(booted.app, `/v1/rooms/${roomId}/leave`, people[0]!.token)
  const status = booted.bible.db.get<{ status: string }>('SELECT status FROM rooms WHERE id = ?', roomId)
  assert.equal(status?.status, 'closed')
  const rejoin = await post(booted.app, '/v1/rooms/join', people[1]!.token, { tenantSlug: 'global', code })
  assert.equal(rejoin.status, 409)
  assert.equal(rejoin.body.code, 'room_closed')
  assert.equal(booted.bible.db.get<{ type: string }>(`SELECT type FROM events WHERE room_id = ? AND type = 'room_closed'`, roomId)?.type, 'room_closed')
})

test('the round reveals when the only player yet to answer leaves', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Zoe', 'Abe', 'Bea'])
  const [host, abe, bea] = people as [Person, Person, Person]
  const itemId = await open(booted, roomId, host)
  await answer(booted, roomId, host, itemId, 'Right')
  await answer(booted, roomId, abe, itemId, 'Right')
  assert.equal((await get(booted.app, `/v1/rooms/${roomId}`, host.token)).body.revealed, false)
  await post(booted.app, `/v1/rooms/${roomId}/leave`, bea.token)
  assert.equal((await get(booted.app, `/v1/rooms/${roomId}`, host.token)).body.revealed, true)
  const types = (await eventTypes(booted, roomId, host)).map((event) => event.type)
  assert.ok(types.indexOf('player_left') < types.indexOf('round_revealed'))
})

test('the round reveals when the host removes the only player yet to answer', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Cal', 'Dot', 'Eno'])
  const [host, dot, eno] = people as [Person, Person, Person]
  const itemId = await open(booted, roomId, host)
  await answer(booted, roomId, host, itemId, 'Right')
  await answer(booted, roomId, dot, itemId, 'Wrong A')
  const removed = await post(booted.app, `/v1/rooms/${roomId}/remove`, host.token, { playerId: eno.playerId })
  assert.equal(removed.body.revealed, true)
})

test('connected flags are cleared when the server boots again', async () => {
  const dataFile = join(mkdtempSync(join(tmpdir(), 'bible-boot-')), 'rooms.sqlite')
  const first = boot({ dataFile })
  const { people, roomId } = await lobby(first, ['Fin', 'Gwen'])
  connect(first, people[0]!, roomId)
  connect(first, people[1]!, roomId)
  assert.equal((await get(first.app, `/v1/rooms/${roomId}`, people[0]!.token)).body.roster.every((row: { connected: boolean }) => row.connected), true)
  const second = boot({ dataFile })
  const roster = (await get(second.app, `/v1/rooms/${roomId}`, people[0]!.token)).body.roster as { connected: boolean }[]
  assert.equal(roster.length, 2)
  assert.equal(roster.some((row) => row.connected), false)
})

test('a retried challenge answer returns the original result even after the challenge closed', async () => {
  const booted = boot()
  const host = await signIn(booted.app, 'Hugh')
  const friend = await signIn(booted.app, 'Iris')
  const created = await post(booted.app, '/v1/tenants/global/challenges', host.token, { gameId: 'quiz-trail', questionCount: 2 })
  const challengeId = created.body.challengeId as string
  await post(booted.app, '/v1/challenges/join', friend.token, { tenantSlug: 'global', code: created.body.code })
  const questions = (await get(booted.app, `/v1/challenges/${challengeId}`, host.token)).body.questions as { itemId: string }[]
  const send = (person: Person, itemId: string, value: string, requestId: string) =>
    post(booted.app, `/v1/challenges/${challengeId}/answers`, person.token, { itemId, answer: value, requestId })
  const first = await send(host, questions[0]!.itemId, 'Right', 'host-first-answer')
  assert.equal(first.body.duplicate, false)
  await post(booted.app, `/v1/challenges/${challengeId}/finish`, host.token)
  await post(booted.app, `/v1/challenges/${challengeId}/finish`, friend.token)
  assert.equal((await get(booted.app, `/v1/challenges/${challengeId}`, host.token)).body.closed, true)

  const retried = await send(host, questions[0]!.itemId, 'Right', 'host-first-answer')
  assert.equal(retried.status, 200)
  assert.equal(retried.body.duplicate, true)
  assert.equal(retried.body.points, 100)
  const fresh = await send(host, questions[1]!.itemId, 'Right', 'host-second-answer')
  assert.equal(fresh.status, 409)
  assert.equal(fresh.body.code, 'challenge_closed')
})

async function tournamentWith(booted: Booted, names: string[]) {
  const people: Person[] = []
  for (const name of names) people.push(await signIn(booted.app, name))
  const created = await post(booted.app, '/v1/tenants/global/tournaments', people[0]!.token, { name: 'Youth night', gameId: 'quiz-trail' })
  assert.equal(created.status, 201)
  for (const person of people.slice(1)) {
    assert.equal((await post(booted.app, '/v1/tournaments/join', person.token, { tenantSlug: 'global', code: created.body.code })).status, 200)
  }
  return { people, tournamentId: created.body.tournamentId as string, code: created.body.code as string }
}

test('starting a tournament puts the whole roster in the room and returns its join code', async () => {
  const booted = boot()
  const { people, tournamentId } = await tournamentWith(booted, ['Jade', 'Kit', 'Lee'])
  const [host, kit, lee] = people as [Person, Person, Person]
  const started = await post(booted.app, `/v1/tournaments/${tournamentId}/start`, host.token)
  assert.equal(started.status, 200)
  assert.equal(started.body.status, 'playing')
  assert.equal(started.body.tenantSlug, 'global')
  assert.match(started.body.roomCode, /^[A-Z2-9]{6}$/)
  assert.equal(started.body.standings, null)
  const roomId = started.body.roomId as string
  for (const person of [kit, lee]) {
    const room = await get(booted.app, `/v1/rooms/${roomId}`, person.token)
    assert.equal(room.status, 200)
    assert.equal((room.body.roster as { state: string }[]).filter((row) => row.state === 'joined').length, 3)
    assert.equal(room.body.code, started.body.roomCode)
  }
  const me = await get(booted.app, '/v1/me', kit.token)
  assert.ok((me.body.rooms as { id: string }[]).some((room) => room.id === roomId))
  const again = await post(booted.app, `/v1/tournaments/${tournamentId}/start`, host.token)
  assert.equal(again.body.roomId, roomId)
  const guestStart = await post(booted.app, `/v1/tournaments/${tournamentId}/start`, kit.token)
  assert.equal(guestStart.status, 403)
  const late = await signIn(booted.app, 'Latecomer')
  const closed = await post(booted.app, '/v1/tournaments/join', late.token, { tenantSlug: 'global', code: started.body.code })
  assert.equal(closed.status, 409)
  assert.equal(closed.body.code, 'tournament_closed')
  const joinByCode = await post(booted.app, '/v1/rooms/join', kit.token, { tenantSlug: 'global', code: started.body.roomCode })
  assert.equal(joinByCode.status, 200)
})

test('a finished tournament reports standings', async () => {
  const booted = boot()
  const { people, tournamentId } = await tournamentWith(booted, ['Mia', 'Ned', 'Ola'])
  const [host, ned, ola] = people as [Person, Person, Person]
  const started = await post(booted.app, `/v1/tournaments/${tournamentId}/start`, host.token)
  const roomId = started.body.roomId as string
  let itemId = await open(booted, roomId, host)
  for (let round = 0; round < 3; round += 1) {
    await answer(booted, roomId, host, itemId, 'Right')
    await answer(booted, roomId, ned, itemId, round === 0 ? 'Wrong A' : 'Right')
    await answer(booted, roomId, ola, itemId, 'Wrong B')
    const next = await post(booted.app, `/v1/rooms/${roomId}/next`, host.token)
    assert.equal(next.status, 200)
    if (round < 2) itemId = next.body.question.itemId as string
    else assert.equal(next.body.status, 'finished')
  }
  const view = await get(booted.app, `/v1/tournaments/${tournamentId}`, ola.token)
  assert.equal(view.body.status, 'finished')
  assert.deepEqual(
    view.body.standings.map((row: { rank: number; displayName: string; points: number }) => [row.rank, row.displayName, row.points]),
    [[1, 'Mia', 3000], [2, 'Ned', 2000], [3, 'Ola', 0]],
  )
  assert.equal(view.text.includes('"answer"'), false)
})

test('a tournament closes with standings when everyone leaves its room', async () => {
  const booted = boot()
  const { people, tournamentId } = await tournamentWith(booted, ['Pia', 'Raj'])
  const started = await post(booted.app, `/v1/tournaments/${tournamentId}/start`, people[0]!.token)
  for (const person of people) await post(booted.app, `/v1/rooms/${started.body.roomId}/leave`, person.token)
  const view = await get(booted.app, `/v1/tournaments/${tournamentId}`, people[0]!.token)
  assert.equal(view.body.status, 'finished')
  assert.equal(view.body.standings.length, 2)
})

test('a tournament holds no more players than a room', async () => {
  const booted = boot()
  const names = Array.from({ length: 20 }, (_, index) => `Player ${index + 1}`)
  const { people, tournamentId, code } = await tournamentWith(booted, names)
  const extra = await signIn(booted.app, 'Extra')
  const refused = await post(booted.app, '/v1/tournaments/join', extra.token, { tenantSlug: 'global', code })
  assert.equal(refused.status, 409)
  assert.equal(refused.body.code, 'tournament_full')
  const again = await post(booted.app, '/v1/tournaments/join', people[5]!.token, { tenantSlug: 'global', code })
  assert.equal(again.status, 200)
  const started = await post(booted.app, `/v1/tournaments/${tournamentId}/start`, people[0]!.token)
  const room = await get(booted.app, `/v1/rooms/${started.body.roomId}`, people[19]!.token)
  assert.equal(room.body.cap, 20)
  assert.equal((room.body.roster as unknown[]).length, 20)
})

test('creating players is limited by IP, and a spoofed header does not bypass it', async () => {
  const strict = boot({ playersPerHour: 2 })
  await signIn(strict.app, 'One A', { 'x-forwarded-for': '1.1.1.1' })
  await signIn(strict.app, 'Two B', { 'x-forwarded-for': '2.2.2.2' })
  const blocked = await post(strict.app, '/v1/players', undefined, { displayName: 'Three C' }, { 'x-forwarded-for': '3.3.3.3' })
  assert.equal(blocked.status, 429)
  assert.equal(blocked.body.code, 'rate_limited')
  strict.clock.advance(3_600_001)
  assert.equal((await post(strict.app, '/v1/players', undefined, { displayName: 'Four D' })).status, 201)

  const proxied = boot({ playersPerHour: 1, trustProxy: true })
  await signIn(proxied.app, 'Five E', { 'x-forwarded-for': '9.9.9.9, 10.0.0.1' })
  assert.equal((await post(proxied.app, '/v1/players', undefined, { displayName: 'Six F' }, { 'x-forwarded-for': '9.9.9.9, 10.0.0.1' })).status, 429)
  assert.equal((await post(proxied.app, '/v1/players', undefined, { displayName: 'Seven G' }, { 'x-forwarded-for': '9.9.9.9, 10.0.0.2' })).status, 201)
})

test('creating groups, challenges and tournaments is limited per player', async () => {
  const booted = boot({ tenantsPerHour: 2, createsPerHour: 2 })
  const player = await signIn(booted.app, 'Sky')
  assert.equal((await post(booted.app, '/v1/tenants', player.token, { name: 'Group One', slug: 'group-one' })).status, 201)
  const duplicate = await post(booted.app, '/v1/tenants', player.token, { name: 'Group One', slug: 'group-one' })
  assert.equal(duplicate.status, 409)
  assert.equal(duplicate.body.code, 'slug_taken')
  assert.equal((await post(booted.app, '/v1/tenants', player.token, { name: 'Group Two', slug: 'group-two' })).status, 429)
  booted.clock.advance(3_600_001)
  assert.equal((await post(booted.app, '/v1/tenants', player.token, { name: 'Group Two', slug: 'group-two' })).status, 201)

  assert.equal((await post(booted.app, '/v1/tenants/global/challenges', player.token, { gameId: 'quiz-trail' })).status, 201)
  assert.equal((await post(booted.app, '/v1/tenants/global/tournaments', player.token, { name: 'Night', gameId: 'quiz-trail' })).status, 201)
  assert.equal((await post(booted.app, '/v1/tenants/global/challenges', player.token, { gameId: 'quiz-trail' })).status, 429)
  assert.equal((await post(booted.app, '/v1/tenants/global/tournaments', player.token, { name: 'Night', gameId: 'quiz-trail' })).status, 429)
})

test('invite guesses, challenge codes and tournament codes share the join limit', async () => {
  const booted = boot({ joinsPerMinute: 2 })
  const owner = await signIn(booted.app, 'Tom')
  const guesser = await signIn(booted.app, 'Una')
  await post(booted.app, '/v1/tenants', owner.token, { name: 'Closed Group', slug: 'closed-group' })
  const guess = (code: string) => post(booted.app, '/v1/tenants/closed-group/join', guesser.token, { code })
  assert.equal((await guess('AAAAAA')).status, 404)
  assert.equal((await guess('BBBBBB')).status, 404)
  assert.equal((await guess('CCCCCC')).status, 429)
  assert.equal((await post(booted.app, '/v1/challenges/join', guesser.token, { tenantSlug: 'global', code: 'AAAAAA' })).status, 429)
  assert.equal((await post(booted.app, '/v1/tournaments/join', guesser.token, { tenantSlug: 'global', code: 'AAAAAA' })).status, 429)
  booted.clock.advance(60_000)
  assert.equal((await post(booted.app, '/v1/challenges/join', guesser.token, { tenantSlug: 'global', code: 'AAAAAA' })).status, 404)
})

test('old rate limit keys are evicted', () => {
  let current = 0
  const limiter = new RateLimiter(() => current, 1000)
  for (let index = 0; index < 500; index += 1) limiter.take(`ip:${index}`, 5, 10_000)
  assert.equal(limiter.size, 500)
  current = 5_000
  limiter.take('fresh', 5, 10_000)
  assert.equal(limiter.size, 501)
  current = 11_000
  limiter.take('later', 5, 10_000)
  assert.equal(limiter.size, 2)
  current = 30_000
  limiter.take('last', 5, 1_000)
  assert.equal(limiter.size, 1)
})

test('a rejected request does not extend its own penalty past the window', () => {
  let current = 0
  const limiter = new RateLimiter(() => current)
  limiter.take('key', 1, 1000)
  assert.throws(() => limiter.take('key', 1, 1000))
  current = 1000
  limiter.take('key', 1, 1000)
})

test('the database uses WAL, a busy timeout, indexes, and upgrades older tables', () => {
  const path = join(mkdtempSync(join(tmpdir(), 'bible-db-')), 'old.sqlite')
  const old = new DatabaseSync(path)
  old.exec(`CREATE TABLE rooms (id TEXT PRIMARY KEY, tenant_id TEXT NOT NULL, code TEXT NOT NULL, host_player_id TEXT NOT NULL, game_id TEXT NOT NULL,
    title TEXT NOT NULL, kind TEXT NOT NULL, pack_id TEXT NOT NULL, pack_revision INTEGER NOT NULL, status TEXT NOT NULL, seed INTEGER NOT NULL,
    cap INTEGER NOT NULL, cursor_index INTEGER NOT NULL, revealed INTEGER NOT NULL, sequence INTEGER NOT NULL, created_at TEXT NOT NULL);
    CREATE TABLE answers (room_id TEXT NOT NULL, player_id TEXT NOT NULL, item_id TEXT NOT NULL, request_id TEXT NOT NULL, answer_json TEXT NOT NULL,
    correct INTEGER NOT NULL, points INTEGER NOT NULL, created_at TEXT NOT NULL, PRIMARY KEY (room_id, player_id, item_id));
    INSERT INTO rooms VALUES ('room_old', 'ten_global', 'OLDOLD', 'ply_x', 'g', 'Old', 'choose', 'p', 1, 'playing', 1, 8, 0, 0, 0, '2026-01-01T00:00:00Z');`)
  old.close()
  const db = openDb(path)
  assert.equal(db.get<{ journal_mode: string }>('PRAGMA journal_mode')?.journal_mode, 'wal')
  assert.equal(db.get<{ timeout: number }>('PRAGMA busy_timeout')?.timeout, 5000)
  const columns = db.all<{ name: string }>('PRAGMA table_info(rooms)').map((row) => row.name)
  assert.ok(['round_seconds', 'score_rule', 'round_opened_at'].every((name) => columns.includes(name)))
  assert.ok(db.all<{ name: string }>('PRAGMA table_info(answers)').some((row) => row.name === 'elapsed_ms'))
  assert.deepEqual({ ...db.get<Record<string, number>>('SELECT score_rule, round_seconds FROM rooms WHERE id = ?', 'room_old') }, { score_rule: 1, round_seconds: 0 })
  const indexes = db.all<{ name: string }>(`SELECT name FROM sqlite_master WHERE type = 'index'`).map((row) => row.name)
  for (const name of ['answers_item', 'room_members_player', 'memberships_player', 'xp_ledger_at', 'memory_state_due']) assert.ok(indexes.includes(name), name)
  openDb(path)
})

test('multi-write operations roll back together and publish only after commit', () => {
  const db = new Db(new DatabaseSync(':memory:'))
  db.exec('CREATE TABLE t (id INTEGER PRIMARY KEY)')
  const seen: string[] = []
  assert.throws(() =>
    db.transact(() => {
      db.run('INSERT INTO t (id) VALUES (1)')
      db.afterCommit(() => seen.push('rolled back'))
      throw new Error('boom')
    }),
  )
  assert.equal(db.all('SELECT id FROM t').length, 0)
  db.transact(() => {
    db.run('INSERT INTO t (id) VALUES (2)')
    db.transact(() => {
      db.run('INSERT INTO t (id) VALUES (3)')
      db.afterCommit(() => seen.push(`committed ${db.all('SELECT id FROM t').length}`))
    })
    assert.deepEqual(seen, [])
  })
  assert.deepEqual(seen, ['committed 2'])
  db.afterCommit(() => seen.push('immediate'))
  assert.equal(seen.at(-1), 'immediate')
})

test('a failed multi-step room action leaves no half-written state', async () => {
  const booted = boot()
  const { people, roomId } = await lobby(booted, ['Vera', 'Walt'])
  const before = booted.bible.db.get<{ count: number }>('SELECT COUNT(*) AS count FROM events WHERE room_id = ?', roomId)?.count
  const removed = await post(booted.app, `/v1/rooms/${roomId}/remove`, people[0]!.token, { playerId: people[0]!.playerId })
  assert.equal(removed.status, 400)
  const after = booted.bible.db.get<{ count: number }>('SELECT COUNT(*) AS count FROM events WHERE room_id = ?', roomId)?.count
  assert.equal(after, before)
  const full = await signIn(booted.app, 'Xena')
  booted.bible.db.run('UPDATE rooms SET cap = 2 WHERE id = ?', roomId)
  const refused = await post(booted.app, '/v1/rooms/join', full.token, { tenantSlug: 'global', code: (await get(booted.app, `/v1/rooms/${roomId}`, people[0]!.token)).body.code })
  assert.equal(refused.status, 409)
  const roster = booted.bible.db.get<{ count: number }>('SELECT COUNT(*) AS count FROM room_members WHERE room_id = ?', roomId)?.count
  assert.equal(roster, 2)
})
