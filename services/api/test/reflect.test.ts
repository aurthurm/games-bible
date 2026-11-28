import assert from 'node:assert/strict'
import { test } from 'node:test'

import { reflectOnWords, safeComment } from '../src/reflect.ts'

const supplied = [
  {
    verseId: 'kjv-pce-source-v1:JON.1.17',
    reference: 'Jonah 1:17',
    text: 'Now the LORD had prepared a great fish to swallow up Jonah.',
  },
]

test('a missing key does not pretend to grade', async () => {
  const result = await reflectOnWords({ apiKey: undefined, model: 'gpt-4.1-mini', words: 'Jonah was swallowed', supplied })
  assert.equal(result.available, false)
  assert.equal(result.graded, false)
  assert.equal(result.xp, 0)
  assert.match(result.comment, /not graded/)
})

test('an invented verse id is dropped and a fake sentence is not kept', async () => {
  const fetchImpl: typeof fetch = async () =>
    new Response(
      JSON.stringify({
        choices: [
          {
            message: {
              content: JSON.stringify({
                coveredVerseIds: ['kjv-pce-source-v1:JON.1.17', 'kjv-pce-source-v1:MADE.1.1'],
                comment: 'Thou shalt invent a verse. The words cover the supplied point.',
              }),
            },
          },
        ],
      }),
      { status: 200, headers: { 'content-type': 'application/json' } },
    )
  const result = await reflectOnWords({
    apiKey: 'test-key',
    model: 'gpt-4.1-mini',
    words: 'A fish swallowed the person in the story I retold.',
    supplied,
    fetchImpl,
  })
  assert.deepEqual(result.coveredVerseIds, ['kjv-pce-source-v1:JON.1.17'])
  assert.equal(result.references[0], 'Jonah 1:17')
  assert.equal(result.comment.includes('Thou shalt invent'), false)
  assert.equal(result.graded, true)
  assert.equal(result.xp, 100)
})

test('a suspect sentence that is not supplied is removed', () => {
  const comment = safeComment('Thou shalt invent a verse. The note is ordinary.', [supplied[0]!.text])
  assert.equal(comment.includes('Thou shalt'), false)
  assert.match(comment, /ordinary/)
})

test('a slow model call is abandoned and not graded', async () => {
  let aborted = false
  const fetchImpl: typeof fetch = (_input, init) =>
    new Promise((_resolve, reject) => {
      init?.signal?.addEventListener('abort', () => {
        aborted = true
        reject(init.signal?.reason)
      })
    })
  const result = await reflectOnWords({
    apiKey: 'test-key',
    model: 'gpt-4.1-mini',
    words: 'A fish swallowed the person in the story I retold.',
    supplied,
    fetchImpl,
    timeoutMs: 20,
  })
  assert.equal(aborted, true)
  assert.equal(result.graded, false)
  assert.equal(result.xp, 0)
})

test('repeating one word is not enough to be graded', async () => {
  let asked = false
  const fetchImpl: typeof fetch = async () => {
    asked = true
    return new Response('{}')
  }
  const result = await reflectOnWords({
    apiKey: 'test-key',
    model: 'gpt-4.1-mini',
    words: 'fish fish fish fish fish fish',
    supplied,
    fetchImpl,
  })
  assert.equal(asked, false)
  assert.equal(result.graded, false)
  assert.equal(result.xp, 0)
})
