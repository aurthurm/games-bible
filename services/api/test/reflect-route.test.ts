import assert from 'node:assert/strict'
import { readdirSync, readFileSync } from 'node:fs'
import { after, before, test } from 'node:test'
import { fileURLToPath } from 'node:url'

import { createApp } from '../src/app.ts'

const contentDir = fileURLToPath(new URL('../../../apps/mobile/assets/packs/', import.meta.url))
const words = 'A great fish swallowed the man who ran from his calling.'

function findReflectItem() {
  for (const file of readdirSync(contentDir).filter((name) => name.endsWith('.json'))) {
    const pack = JSON.parse(readFileSync(`${contentDir}${file}`, 'utf8')) as {
      games?: { id: string; items: { id: string; reflect?: boolean; withdrawn?: boolean; evidence: { verseId: string }[] }[] }[]
    }
    for (const game of pack.games ?? []) {
      const item = game.items.find((entry) => entry.reflect && !entry.withdrawn)
      if (item) return { gameId: game.id, itemId: item.id, verseId: item.evidence[0]!.verseId }
    }
  }
  throw new Error('No reflection item in the packs')
}

const target = findReflectItem()
const previousKey = process.env.OPENAI_API_KEY
let calls = 0

before(() => {
  process.env.OPENAI_API_KEY = 'test-key'
})

after(() => {
  if (previousKey === undefined) delete process.env.OPENAI_API_KEY
  else process.env.OPENAI_API_KEY = previousKey
})

const model: typeof fetch = async () => {
  calls += 1
  return new Response(
    JSON.stringify({
      choices: [{ message: { content: JSON.stringify({ coveredVerseIds: [target.verseId], comment: 'This covers the supplied point.' }) } }],
    }),
    { status: 200, headers: { 'content-type': 'application/json' } },
  )
}

function boot(options: { reflectsPerDay?: number } = {}) {
  return createApp({ dataFile: ':memory:', contentDir, reflectFetch: model, ...options })
}

async function signIn(app: ReturnType<typeof boot>['app'], name: string) {
  const response = await app.request('/v1/players', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ displayName: name }),
  })
  return ((await response.json()) as { token: string }).token
}

async function reflect(app: ReturnType<typeof boot>['app'], token: string | undefined, body: string | Record<string, unknown>) {
  const headers = new Headers({ 'content-type': 'application/json' })
  if (token) headers.set('authorization', `Bearer ${token}`)
  const response = await app.request('/v1/reflect', {
    method: 'POST',
    headers,
    body: typeof body === 'string' ? body : JSON.stringify(body),
  })
  const text = await response.text()
  return { status: response.status, body: text ? (JSON.parse(text) as Record<string, unknown>) : {} }
}

const valid = { gameId: target.gameId, itemId: target.itemId, words }

test('reflect needs a signed-in player', async () => {
  const { app } = boot()
  assert.equal((await reflect(app, undefined, valid)).status, 401)
  assert.equal((await reflect(app, 'not-a-token', valid)).status, 401)
})

test('malformed JSON is a 400, not a 500', async () => {
  const { app } = boot()
  const token = await signIn(app, 'Ruth')
  const result = await reflect(app, token, '{"gameId":')
  assert.equal(result.status, 400)
  assert.equal(result.body.code, 'invalid_body')
  assert.equal((await reflect(app, token, '[]')).status, 400)
})

test('long words and large bodies are refused before the model is asked', async () => {
  const { app } = boot()
  const token = await signIn(app, 'Ruth')
  const asked = calls
  const long = await reflect(app, token, { ...valid, words: 'word '.repeat(300) })
  assert.equal(long.status, 400)
  assert.equal(long.body.code, 'reflection_too_long')
  const huge = await reflect(app, token, { ...valid, words: 'x'.repeat(20_000) })
  assert.equal(huge.status, 413)
  assert.equal(calls, asked)
})

test('xp is paid once per player and item', async () => {
  const { app } = boot()
  const ruth = await signIn(app, 'Ruth')
  const naomi = await signIn(app, 'Naomi')
  const first = await reflect(app, ruth, valid)
  assert.equal(first.status, 200)
  assert.equal(first.body.graded, true)
  assert.equal(first.body.xp, 100)
  const again = await reflect(app, ruth, valid)
  assert.equal(again.status, 200)
  assert.equal(again.body.graded, true)
  assert.equal(again.body.xp, 0)
  assert.equal((await reflect(app, naomi, valid)).body.xp, 100)
})

test('each player has a daily quota of word checks', async () => {
  const { app } = boot({ reflectsPerDay: 2 })
  const ruth = await signIn(app, 'Ruth')
  const naomi = await signIn(app, 'Naomi')
  assert.equal((await reflect(app, ruth, valid)).status, 200)
  assert.equal((await reflect(app, ruth, valid)).status, 200)
  const third = await reflect(app, ruth, valid)
  assert.equal(third.status, 429)
  assert.equal(third.body.code, 'reflect_quota')
  assert.equal((await reflect(app, naomi, valid)).status, 200)
})

test('an unknown item is not found', async () => {
  const { app } = boot()
  const token = await signIn(app, 'Ruth')
  assert.equal((await reflect(app, token, { ...valid, itemId: 'nope' })).status, 404)
})
