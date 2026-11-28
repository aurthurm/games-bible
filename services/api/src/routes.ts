import type { Hono } from 'hono'
import { bodyLimit } from 'hono/body-limit'

import type { BibleServer } from './bible.js'
import { ApiError } from './errors.js'
import type { Hub } from './hub.js'
import type { Retention } from './retention.js'

type App = Hono<{ Variables: { requestId: string; player: { id: string; displayName: string } } }>

type LiveSocket = {
  send: (data: string) => void
  close: (code?: number, reason?: string) => void
}

type Upgrade = (
  handler: (c: { req: { query: (name: string) => string | undefined } }) => {
    onOpen?: (event: Event, ws: LiveSocket) => void
    onMessage?: (event: { data: unknown }, ws: LiveSocket) => void
    onClose?: () => void
  },
) => any

export function mount(app: App, bible: BibleServer, retention: Retention, hub: Hub, upgradeWebSocket: Upgrade, trustProxy = false) {
  app.get('/health/live', (c) => c.json({ status: 'live' }))
  app.get('/health/ready', (c) => {
    bible.db.get('SELECT 1 AS ok')
    return c.json({ status: 'ready', games: bible.catalogue.live.size })
  })
  app.get('/v1/catalogue', (c) => c.json(bible.catalogueView()))
  app.post('/v1/players', async (c) => {
    bible.limiter.take(`ip:${clientIp(c, trustProxy)}`, bible.limits.playersPerHour, 3_600_000)
    const body = await readBody(c)
    return c.json(bible.createPlayer(body.displayName), 201)
  })

  app.use('*', async (c, next) => {
    const path = c.req.path
    if (!path.startsWith('/v1/') || path === '/v1/catalogue' || path === '/v1/players') return next()
    const header = c.req.header('authorization') ?? ''
    const token = header.startsWith('Bearer ') ? header.slice('Bearer '.length) : ''
    if (!token && c.req.path !== '/v1/live') throw new ApiError(401, 'unauthorized', 'Sign in again.')
    if (token) c.set('player', bible.playerFromToken(token))
    await next()
  })

  app.post(
    '/v1/reflect',
    bodyLimit({
      maxSize: 8 * 1024,
      onError: () => {
        throw new ApiError(413, 'payload_too_large', 'That request is too large.')
      },
    }),
    async (c) => c.json(await bible.reflect(player(c), await readBody(c))),
  )
  app.get('/v1/me', (c) => c.json(bible.me(player(c))))
  app.get('/v1/me/progress', (c) => c.json(retention.progress(player(c), { tz: c.req.query('tz'), tzOffsetMinutes: c.req.query('tzOffsetMinutes'), limit: c.req.query('limit') })))
  app.post(
    '/v1/sync/events',
    bodyLimit({
      maxSize: 64 * 1024,
      onError: () => {
        throw new ApiError(413, 'payload_too_large', 'That request is too large.')
      },
    }),
    async (c) => {
      bible.limiter.take(`sync:${player(c).id}`, 60, 60_000)
      return c.json(retention.syncEvents(player(c), await readBody(c)))
    },
  )
  app.get('/v1/daily', (c) => c.json(retention.daily(player(c), { date: c.req.query('date'), tz: c.req.query('tz'), tzOffsetMinutes: c.req.query('tzOffsetMinutes') })))
  app.post('/v1/daily/:date/result', async (c) => {
    const body = await readBody(c)
    return c.json(retention.dailyResult(player(c), c.req.param('date'), c.req.query('tz'), c.req.query('tzOffsetMinutes'), body))
  })
  app.get('/v1/tenants/:slug/league', (c) => c.json(retention.league(player(c), c.req.param('slug'), c.req.query('week'))))
  app.post('/v1/tenants', async (c) => {
    const body = await readBody(c)
    return c.json(bible.createTenant(player(c), body), 201)
  })
  app.get('/v1/tenants/:slug', (c) => c.json(bible.tenant(player(c), c.req.param('slug'))))
  app.post('/v1/tenants/:slug/join', async (c) => {
    const body = await readBody(c)
    return c.json(bible.joinTenant(player(c), c.req.param('slug'), body.code))
  })
  app.post('/v1/tenants/:slug/rooms', async (c) => {
    const body = await readBody(c)
    return c.json(bible.createRoom(player(c), c.req.param('slug'), body), 201)
  })
  app.post('/v1/rooms/join', async (c) => c.json(bible.joinRoom(player(c), await readBody(c))))
  app.get('/v1/rooms/:id', (c) => c.json(bible.snapshot(player(c), c.req.param('id'))))
  app.post('/v1/rooms/:id/ready', (c) => c.json(bible.ready(player(c), c.req.param('id'))))
  app.post('/v1/rooms/:id/lock', (c) => c.json(bible.lock(player(c), c.req.param('id'))))
  app.post('/v1/rooms/:id/start', (c) => c.json(bible.start(player(c), c.req.param('id'))))
  app.post('/v1/rooms/:id/answers', async (c) => c.json(bible.answer(player(c), c.req.param('id'), await readBody(c))))
  app.post('/v1/rooms/:id/reveal', (c) => c.json(bible.reveal(player(c), c.req.param('id'))))
  app.post('/v1/rooms/:id/next', (c) => c.json(bible.next(player(c), c.req.param('id'))))
  app.post('/v1/rooms/:id/leave', (c) => c.json(bible.leave(player(c), c.req.param('id'))))
  app.post('/v1/rooms/:id/remove', async (c) => {
    const body = await readBody(c)
    return c.json(bible.remove(player(c), c.req.param('id'), body.playerId))
  })
  app.post('/v1/rooms/:id/transfer', async (c) => {
    const body = await readBody(c)
    return c.json(bible.transfer(player(c), c.req.param('id'), body.playerId))
  })
  app.get('/v1/rooms/:id/events', (c) => {
    const after = Number(c.req.query('after') ?? '0')
    return c.json({ events: bible.events(player(c), c.req.param('id'), Number.isFinite(after) ? after : 0) })
  })
  app.post('/v1/tenants/:slug/challenges', async (c) => {
    const body = await readBody(c)
    return c.json(bible.createChallenge(player(c), c.req.param('slug'), body), 201)
  })
  app.post('/v1/challenges/join', async (c) => c.json(bible.joinChallenge(player(c), await readBody(c))))
  app.get('/v1/challenges/:id', (c) => c.json(bible.challenge(player(c), c.req.param('id'))))
  app.post('/v1/challenges/:id/answers', async (c) => c.json(bible.answerChallenge(player(c), c.req.param('id'), await readBody(c))))
  app.post('/v1/challenges/:id/finish', (c) => c.json(bible.finishChallenge(player(c), c.req.param('id'))))
  app.post('/v1/tenants/:slug/tournaments', async (c) => {
    const body = await readBody(c)
    return c.json(bible.createTournament(player(c), c.req.param('slug'), body), 201)
  })
  app.post('/v1/tournaments/join', async (c) => c.json(bible.joinTournament(player(c), await readBody(c))))
  app.get('/v1/tournaments/:id', (c) => c.json(bible.tournament(player(c), c.req.param('id'))))
  app.post('/v1/tournaments/:id/start', (c) => c.json(bible.startTournament(player(c), c.req.param('id'))))

  app.get('/v1/live', upgradeWebSocket((c) => {
    const roomId = c.req.query('roomId') ?? ''
    const token = c.req.query('token') ?? ''
    let playerId = ''
    let detach = () => {}
    return {
      onOpen(_event, ws) {
        try {
          const current = bible.playerFromToken(token)
          playerId = current.id
          detach = hub.join(roomId, { playerId, send: (data) => ws.send(data), close: (code, reason) => ws.close(code, reason) })
          const snapshot = bible.connect(current, roomId)
          ws.send(JSON.stringify({ type: 'snapshot', ...snapshot }))
        } catch (error) {
          detach()
          detach = () => {}
          const message = error instanceof ApiError ? error.message : 'Could not join the room.'
          ws.close(4401, message.slice(0, 120))
        }
      },
      onMessage(event, ws) {
        if (!playerId) return
        let body: Record<string, unknown>
        try {
          const parsed: unknown = JSON.parse(String(event.data))
          if (!parsed || typeof parsed !== 'object') throw new Error('bad')
          body = parsed as Record<string, unknown>
        } catch {
          ws.send(JSON.stringify({ type: 'error', code: 'invalid_message', message: 'Send JSON.', retryable: false }))
          return
        }
        try {
          const current = bible.playerFromToken(token)
          if (body.type === 'answer') {
            ws.send(JSON.stringify({ type: 'answer_result', ...bible.answer(current, roomId, body) }))
          } else if (body.type === 'ready') {
            bible.ready(current, roomId)
          } else if (body.type === 'reaction') {
            bible.react(current, roomId, body.reaction)
          } else {
            ws.send(JSON.stringify({ type: 'error', code: 'unknown_message', message: 'That message is not used.', retryable: false }))
          }
        } catch (error) {
          if (error instanceof ApiError) {
            ws.send(JSON.stringify({ type: 'error', code: error.code, message: error.message, retryable: error.retryable }))
          }
        }
      },
      onClose() {
        detach()
        detach = () => {}
        if (playerId) bible.disconnect(playerId, roomId)
      },
    }
  }))
}

function clientIp(c: { req: { header: (name: string) => string | undefined }; env: unknown }, trustProxy: boolean) {
  const forwarded = trustProxy ? c.req.header('x-forwarded-for') : undefined
  if (forwarded) return forwarded.split(',').at(-1)!.trim()
  const env = c.env as { incoming?: { socket?: { remoteAddress?: string } } } | undefined
  return env?.incoming?.socket?.remoteAddress ?? 'unknown'
}

function player(c: { get: (key: 'player') => { id: string; displayName: string } }) {
  return c.get('player')
}

async function readBody(c: { req: { json: () => Promise<unknown> } }) {
  let body: unknown
  try {
    body = await c.req.json()
  } catch {
    throw new ApiError(400, 'invalid_body', 'Send a JSON object.')
  }
  if (!body || typeof body !== 'object') throw new ApiError(400, 'invalid_body', 'Send a JSON object.')
  return body as Record<string, unknown>
}
