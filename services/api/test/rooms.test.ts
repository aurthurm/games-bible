import assert from 'node:assert/strict'
import { once } from 'node:events'
import { readFileSync } from 'node:fs'
import type { AddressInfo } from 'node:net'
import { test } from 'node:test'
import { fileURLToPath } from 'node:url'

import { serve } from '@hono/node-server'

import { createApp } from '../src/app.ts'

const contentDir = fileURLToPath(new URL('../../../apps/mobile/assets/packs/', import.meta.url))
const verseText = 'Intreat me not to leave thee'

function boot(limits?: { answersPer10s?: number; joinsPerMinute?: number }) {
  return createApp({ dataFile: ':memory:', contentDir, ...limits })
}

async function post(app: { request: (input: string, init?: RequestInit) => Promise<Response> }, path: string, token: string | undefined, body?: unknown) {
  const headers = new Headers({ 'content-type': 'application/json' })
  if (token) headers.set('authorization', `Bearer ${token}`)
  const response = await app.request(path, { method: 'POST', headers, body: body === undefined ? undefined : JSON.stringify(body) })
  const text = await response.text()
  return { status: response.status, body: text ? JSON.parse(text) as Record<string, unknown> : {}, text }
}

async function get(app: { request: (input: string, init?: RequestInit) => Promise<Response> }, path: string, token?: string) {
  const headers = new Headers()
  if (token) headers.set('authorization', `Bearer ${token}`)
  const response = await app.request(path, { headers })
  const text = await response.text()
  return { status: response.status, body: text ? JSON.parse(text) as Record<string, unknown> : {}, text }
}

async function signIn(app: ReturnType<typeof boot>['app'], name: string) {
  const created = await post(app, '/v1/players', undefined, { displayName: name })
  assert.equal(created.status, 201)
  return created.body as { playerId: string; token: string }
}

test('health and the catalogue hide verse text and answer keys', async () => {
  const { app } = boot()
  const live = await get(app, '/health/live')
  assert.equal(live.status, 200)
  const ready = await get(app, '/health/ready')
  assert.equal(ready.body.status, 'ready')
  const catalogue = await get(app, '/v1/catalogue')
  assert.equal(catalogue.text.includes(verseText), false)
  assert.equal(catalogue.text.includes('"answer"'), false)
  const games = catalogue.body.games as { id: string; live: boolean }[]
  assert.equal(games.find((game) => game.id === 'bible-crossword')?.live, true)
  assert.equal(games.find((game) => game.id === 'charades')?.live, false)
  assert.equal(games.find((game) => game.id === 'bible-taboo')?.live, false)
})

test('two players share a question and the other player cannot see the result early', async () => {
  const { app } = boot()
  const host = await signIn(app, 'Ada')
  const guest = await signIn(app, 'Ben')
  const created = await post(app, '/v1/tenants/global/rooms', host.token, { gameId: 'bible-crossword', questionCount: 1, cap: 2 })
  assert.equal(created.status, 201)
  const roomId = created.body.roomId as string
  const joined = await post(app, '/v1/rooms/join', guest.token, { tenantSlug: 'global', code: created.body.code })
  assert.equal(joined.status, 200)
  const started = await post(app, '/v1/rooms/' + roomId + '/start', host.token)
  assert.equal(started.body.status, 'playing')
  assert.equal(JSON.stringify(started.body.question).includes(verseText), false)
  const first = await post(app, `/v1/rooms/${roomId}/answers`, host.token, {
    itemId: (started.body.question as { itemId: string }).itemId,
    answer: 'Ruth',
    requestId: 'request-host-1',
  })
  assert.equal(first.body.correct, true)
  assert.equal(first.body.points, 100)
  assert.equal(first.body.text ?? first.text.includes(verseText), false)
  const repeated = await post(app, `/v1/rooms/${roomId}/answers`, host.token, {
    itemId: (started.body.question as { itemId: string }).itemId,
    answer: 'Ruth',
    requestId: 'request-host-1',
  })
  assert.equal(repeated.body.duplicate, true)
  assert.equal(repeated.body.points, 100)
  const hidden = await get(app, `/v1/rooms/${roomId}`, guest.token)
  assert.equal(hidden.text.includes('"correct"'), false)
  assert.equal(hidden.text.includes(verseText), false)
  assert.equal(hidden.body.revealed, false)
  const second = await post(app, `/v1/rooms/${roomId}/answers`, guest.token, {
    itemId: (started.body.question as { itemId: string }).itemId,
    answer: 'Ruth',
    requestId: 'request-guest-1',
  })
  assert.equal(second.body.correct, true)
  const revealed = await get(app, `/v1/rooms/${roomId}`, guest.token)
  assert.equal(revealed.body.revealed, true)
  assert.equal(revealed.text.includes(verseText), false)
  const totals = revealed.body.totals as { points: number }[]
  assert.deepEqual(totals.map((row) => row.points), [100, 100])
})

test('a reused request id cannot change the answer', async () => {
  const { app } = boot()
  const host = await signIn(app, 'Cara')
  const created = await post(app, '/v1/tenants/global/rooms', host.token, { gameId: 'theme-trail', questionCount: 1 })
  const roomId = created.body.roomId as string
  await post(app, `/v1/rooms/${roomId}/start`, host.token)
  const open = await get(app, `/v1/rooms/${roomId}`, host.token)
  const itemId = (open.body.question as { itemId: string }).itemId
  await post(app, `/v1/rooms/${roomId}/answers`, host.token, { itemId, answer: 'Genesis 1:1', requestId: 'same-request' })
  const conflict = await post(app, `/v1/rooms/${roomId}/answers`, host.token, { itemId, answer: 'John 11:35', requestId: 'same-request' })
  assert.equal(conflict.status, 409)
  assert.equal(conflict.body.code, 'idempotency_conflict')
})

test('an organization room stays inside that organization', async () => {
  const { app } = boot()
  const host = await signIn(app, 'Host')
  const outsider = await signIn(app, 'Outsider')
  const tenant = await post(app, '/v1/tenants', host.token, { name: 'Grace Chapel', slug: 'grace-chapel' })
  assert.equal(tenant.status, 201)
  const created = await post(app, '/v1/tenants/grace-chapel/rooms', host.token, { gameId: 'reviewed-riddle', questionCount: 1 })
  const roomId = created.body.roomId as string
  const hidden = await get(app, `/v1/rooms/${roomId}`, outsider.token)
  assert.equal(hidden.status, 404)
  const blocked = await post(app, '/v1/rooms/join', outsider.token, { tenantSlug: 'grace-chapel', code: created.body.code })
  assert.equal(blocked.status, 403)
  assert.equal(blocked.body.code, 'not_a_member')
  const joinedGroup = await post(app, '/v1/tenants/grace-chapel/join', outsider.token, { code: tenant.body.inviteCode })
  assert.equal(joinedGroup.status, 200)
  const joinedRoom = await post(app, '/v1/rooms/join', outsider.token, { tenantSlug: 'grace-chapel', code: created.body.code })
  assert.equal(joinedRoom.status, 200)
  const globalMiss = await post(app, '/v1/rooms/join', outsider.token, { tenantSlug: 'global', code: created.body.code })
  assert.equal(globalMiss.status, 404)
})

test('a judged party game is not opened by the server', async () => {
  const { app } = boot()
  const host = await signIn(app, 'Dana')
  const refused = await post(app, '/v1/tenants/global/rooms', host.token, { gameId: 'charades' })
  assert.equal(refused.status, 409)
  assert.equal(refused.body.code, 'game_not_live')
})

test('an async challenge hides the other score until both finish', async () => {
  const { app } = boot()
  const host = await signIn(app, 'Eve')
  const friend = await signIn(app, 'Finn')
  const created = await post(app, '/v1/tenants/global/challenges', host.token, { gameId: 'bible-crossword', questionCount: 1 })
  const challengeId = created.body.challengeId as string
  await post(app, '/v1/challenges/join', friend.token, { tenantSlug: 'global', code: created.body.code })
  const open = await get(app, `/v1/challenges/${challengeId}`, host.token)
  const itemId = (open.body.questions as { itemId: string }[])[0]!.itemId
  await post(app, `/v1/challenges/${challengeId}/answers`, host.token, { itemId, answer: 'Ruth', requestId: 'challenge-host' })
  const waiting = await get(app, `/v1/challenges/${challengeId}`, friend.token)
  assert.equal(waiting.body.closed, false)
  assert.equal(JSON.stringify(waiting.body.players).includes('100'), false)
  assert.equal(waiting.text.includes(verseText), false)
  await post(app, `/v1/challenges/${challengeId}/answers`, friend.token, { itemId, answer: 'Noah', requestId: 'challenge-friend' })
  const closed = await get(app, `/v1/challenges/${challengeId}`, friend.token)
  assert.equal(closed.body.closed, true)
  const players = closed.body.players as { points: number }[]
  assert.deepEqual(players.map((row) => row.points).sort(), [0, 100])
  assert.equal(closed.text.includes(verseText), false)
})

test('order questions are not shown in the answer order', async () => {
  const { app } = boot()
  const pack = JSON.parse(readFileSync(fileURLToPath(new URL('../../../apps/mobile/assets/packs/local_p2_v1.json', import.meta.url)), 'utf8')) as {
    games: { id: string; items: { options: string[] }[] }[]
  }
  const correct = pack.games.find((game) => game.id === 'passage-jigsaw')!.items[0]!.options
  const host = await signIn(app, 'Gail')
  const created = await post(app, '/v1/tenants/global/rooms', host.token, { gameId: 'passage-jigsaw', questionCount: 1 })
  await post(app, `/v1/rooms/${created.body.roomId}/start`, host.token)
  const open = await get(app, `/v1/rooms/${created.body.roomId}`, host.token)
  const question = open.body.question as { options: string[]; itemId: string }
  assert.notDeepEqual(question.options, correct)
  const scored = await post(app, `/v1/rooms/${created.body.roomId}/answers`, host.token, {
    itemId: question.itemId,
    answer: correct,
    requestId: 'order-request',
  })
  assert.equal(scored.body.correct, true)
  assert.equal(scored.text.includes('In the beginning God created the heaven and the earth.'), false)
})

test('answer bursts are limited', async () => {
  const { app } = boot({ answersPer10s: 2 })
  const host = await signIn(app, 'Hope')
  const created = await post(app, '/v1/tenants/global/rooms', host.token, { gameId: 'theme-trail', questionCount: 1 })
  await post(app, `/v1/rooms/${created.body.roomId}/start`, host.token)
  const open = await get(app, `/v1/rooms/${created.body.roomId}`, host.token)
  const itemId = (open.body.question as { itemId: string }).itemId
  const first = await post(app, `/v1/rooms/${created.body.roomId}/answers`, host.token, { itemId, answer: 'John 11:35', requestId: 'limit-one' })
  assert.equal(first.status, 200)
  const second = await post(app, `/v1/rooms/${created.body.roomId}/answers`, host.token, { itemId, answer: 'John 11:35', requestId: 'limit-two' })
  assert.equal(second.status, 200)
  const third = await post(app, `/v1/rooms/${created.body.roomId}/answers`, host.token, { itemId, answer: 'John 11:35', requestId: 'limit-three' })
  assert.equal(third.status, 429)
})

test('both sockets see the same opened question and not the answer', async () => {
  const { app, injectWebSocket } = boot()
  const server = serve({ fetch: app.fetch, port: 0, hostname: '127.0.0.1' })
  injectWebSocket(server)
  await once(server, 'listening')
  const port = (server.address() as AddressInfo).port
  const base = `http://127.0.0.1:${port}`
  try {
    const host = await (await fetch(base + '/v1/players', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ displayName: 'Ivy' }) })).json() as { token: string }
    const guest = await (await fetch(base + '/v1/players', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ displayName: 'Jon' }) })).json() as { token: string }
    const created = await (await fetch(base + '/v1/tenants/global/rooms', {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${host.token}` },
      body: JSON.stringify({ gameId: 'reviewed-riddle', questionCount: 1 }),
    })).json() as { roomId: string; code: string }
    await fetch(base + '/v1/rooms/join', {
      method: 'POST',
      headers: { 'content-type': 'application/json', authorization: `Bearer ${guest.token}` },
      body: JSON.stringify({ tenantSlug: 'global', code: created.code }),
    })
    const hostMessages = collect(`ws://127.0.0.1:${port}/v1/live?roomId=${created.roomId}&token=${encodeURIComponent(host.token)}`)
    const guestMessages = collect(`ws://127.0.0.1:${port}/v1/live?roomId=${created.roomId}&token=${encodeURIComponent(guest.token)}`)
    await hostMessages.opened
    await guestMessages.opened
    await fetch(base + `/v1/rooms/${created.roomId}/start`, { method: 'POST', headers: { authorization: `Bearer ${host.token}` } })
    const hostOpened = await hostMessages.waitFor('round_opened')
    const guestOpened = await guestMessages.waitFor('round_opened')
    assert.equal(hostOpened.payload.itemId, guestOpened.payload.itemId)
    assert.equal(JSON.stringify(hostOpened).includes('"answer"'), false)
    assert.equal(JSON.stringify(guestOpened).includes(verseText), false)
    hostMessages.close()
    guestMessages.close()
  } finally {
    server.close()
  }
})

test('a church tournament has a roster and no prizes', async () => {
  const { app } = boot()
  const host = await signIn(app, 'Host')
  const guest = await signIn(app, 'Guest')
  const created = await post(app, '/v1/tenants/global/tournaments', host.token, { name: 'Youth night', gameId: 'bible-crossword' })
  assert.equal(created.status, 201)
  assert.equal(created.body.prizes, false)
  assert.equal(created.body.note, 'No prizes.')
  const joined = await post(app, '/v1/tournaments/join', guest.token, { tenantSlug: 'global', code: created.body.code })
  assert.equal(joined.status, 200)
  const started = await post(app, `/v1/tournaments/${created.body.tournamentId}/start`, host.token)
  assert.equal(started.status, 200)
  assert.equal(typeof started.body.roomId, 'string')
  assert.equal(started.text.includes('In the beginning God created'), false)
})

function collect(url: string) {
  const socket = new WebSocket(url)
  const messages: { type: string; payload: Record<string, unknown> }[] = []
  const opened = new Promise<void>((resolve, reject) => {
    socket.addEventListener('message', (event) => {
      messages.push(JSON.parse(String(event.data)) as { type: string; payload: Record<string, unknown> })
      resolve()
    })
    socket.addEventListener('error', () => reject(new Error('socket failed')))
  })
  return {
    opened,
    close: () => socket.close(),
    waitFor: async (type: string) => {
      const found = () => messages.find((message) => message.type === type)
      const existing = found()
      if (existing) return existing
      return new Promise<{ type: string; payload: Record<string, unknown> }>((resolve, reject) => {
        const timer = setTimeout(() => reject(new Error(`missing ${type}`)), 3000)
        socket.addEventListener('message', (event) => {
          const message = JSON.parse(String(event.data)) as { type: string; payload: Record<string, unknown> }
          messages.push(message)
          if (message.type === type) {
            clearTimeout(timer)
            resolve(message)
          }
        })
      })
    },
  }
}
