import { serve } from '@hono/node-server'
import { fileURLToPath } from 'node:url'

import { createApp } from './app.js'

const port = Number(process.env.PORT ?? 3000)
const dataFile = process.env.DATA_FILE ?? fileURLToPath(new URL('../data/bible-games.sqlite', import.meta.url))
const contentDir = process.env.CONTENT_DIR ?? fileURLToPath(new URL('../../../apps/mobile/assets/packs/', import.meta.url))
const { app, injectWebSocket, bible } = createApp({ dataFile, contentDir, trustProxy: process.env.TRUST_PROXY === '1' })

const server = serve({ fetch: app.fetch, port, hostname: '0.0.0.0' }, (info) => {
  console.log(`Bible Games rooms on http://localhost:${info.port} (${bible.catalogue.live.size} live games)`)
})
injectWebSocket(server)
