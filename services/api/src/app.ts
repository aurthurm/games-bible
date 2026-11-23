import { randomBytes } from 'node:crypto'
import { createNodeWebSocket } from '@hono/node-ws'
import { Hono } from 'hono'

import { BibleServer } from './bible.js'
import { loadCatalogue } from './catalogue.js'
import { openDb } from './db.js'
import { ApiError, errorBody } from './errors.js'
import { Hub } from './hub.js'
import { mount } from './routes.js'

export function createApp(options: { dataFile: string; contentDir: string; answersPer10s?: number; joinsPerMinute?: number }) {
  const db = openDb(options.dataFile)
  const catalogue = loadCatalogue(options.contentDir)
  const hub = new Hub()
  const bible = new BibleServer(db, catalogue, hub, {
    answersPer10s: options.answersPer10s ?? 30,
    joinsPerMinute: options.joinsPerMinute ?? 20,
  })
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
  mount(app, bible, hub, sockets.upgradeWebSocket as never)
  return { app, injectWebSocket: sockets.injectWebSocket, bible }
}
