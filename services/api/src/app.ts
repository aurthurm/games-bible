import { randomBytes } from 'node:crypto'
import { createNodeWebSocket } from '@hono/node-ws'
import { Hono } from 'hono'

import { BibleServer, type Limits } from './bible.js'
import { loadCatalogue } from './catalogue.js'
import { openDb } from './db.js'
import { ApiError, errorBody } from './errors.js'
import { Hub } from './hub.js'
import { Retention } from './retention.js'
import { mount } from './routes.js'

export function createApp(options: {
  dataFile: string
  contentDir: string
  answersPer10s?: number
  joinsPerMinute?: number
  reflectsPerDay?: number
  playersPerHour?: number
  tenantsPerHour?: number
  createsPerHour?: number
  reflectFetch?: typeof fetch
  clock?: () => number
  sweepMs?: number
  trustProxy?: boolean
}) {
  const db = openDb(options.dataFile)
  const catalogue = loadCatalogue(options.contentDir)
  const hub = new Hub()
  const limits: Partial<Limits> = {}
  for (const key of ['answersPer10s', 'joinsPerMinute', 'reflectsPerDay', 'playersPerHour', 'tenantsPerHour', 'createsPerHour'] as const) {
    if (options[key] !== undefined) limits[key] = options[key]
  }
  const bible = new BibleServer(db, catalogue, hub, { limits, reflectFetch: options.reflectFetch, clock: options.clock })
  const retention = new Retention(db, options.contentDir, bible.clock)
  const sweepMs = options.sweepMs ?? 1000
  if (sweepMs > 0) {
    setInterval(() => {
      try {
        bible.sweepRounds()
      } catch (error) {
        console.error(error)
      }
    }, sweepMs).unref()
  }
  const app = new Hono<{ Variables: { requestId: string; player: { id: string; displayName: string } } }>()
  const sockets = createNodeWebSocket({ app })
  app.use('*', async (c, next) => {
    c.set('requestId', c.req.header('x-request-id') ?? `req_${randomBytes(6).toString('hex')}`)
    await next()
  })
  app.onError((error, c) => {
    const requestId = c.get('requestId')
    if (error instanceof ApiError) {
      return new Response(JSON.stringify(errorBody(error, requestId)), {
        status: error.status,
        headers: { 'content-type': 'application/json' },
      })
    }
    console.error(error)
    return c.json({ code: 'internal', message: 'Something went wrong.', requestId, retryable: true }, 500)
  })
  mount(app, bible, retention, hub, sockets.upgradeWebSocket as never, options.trustProxy ?? false)
  return { app, injectWebSocket: sockets.injectWebSocket, bible, retention }
}
