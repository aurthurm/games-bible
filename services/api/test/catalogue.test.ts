import assert from 'node:assert/strict'
import { mkdtempSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { test } from 'node:test'

import { loadCatalogue } from '../src/catalogue.ts'

function item(id: string) {
  return {
    id,
    prompt: `Question ${id}`,
    options: ['a', 'b'],
    answer: 'a',
    note: '',
    evidence: [{ reference: 'Genesis 1:1', verseId: 'v1', text: 'In the beginning' }],
    difficulty: 2,
    withdrawn: false,
  }
}

function pack(games: { id: string; mechanic?: string }[]) {
  const dir = mkdtempSync(join(tmpdir(), 'catalogue-'))
  const body = {
    packId: 'test',
    revision: 1,
    translationId: 'kjv',
    games: games.map((game) => ({ id: game.id, title: game.id, kind: 'choose', roundSize: 3, mechanic: game.mechanic, items: [item(`${game.id}-1`), item(`${game.id}-2`)] })),
  }
  writeFileSync(join(dir, 'test.json'), JSON.stringify(body))
  return dir
}

test('modes that need the phone are listed but not dealt in a room', () => {
  const catalogue = loadCatalogue(
    pack([
      { id: 'plain' },
      { id: 'duel', mechanic: 'duel' },
      { id: 'riddle', mechanic: 'riddle' },
      { id: 'detective', mechanic: 'scene' },
      { id: 'twenty', mechanic: 'ask' },
      { id: 'witness', mechanic: 'interview' },
      { id: 'relay', mechanic: 'relay' },
    ]),
  )
  const byId = new Map(catalogue.listed.map((game) => [game.id, game]))
  for (const id of ['plain', 'duel', 'riddle']) {
    assert.equal(byId.get(id)?.live, true, id)
    assert.ok(catalogue.live.has(id), id)
  }
  for (const id of ['detective', 'twenty', 'witness', 'relay']) {
    assert.equal(byId.get(id)?.live, false, id)
    assert.equal(byId.get(id)?.unavailableReason, 'This mode is played on the phone.', id)
    assert.equal(catalogue.live.has(id), false, id)
  }
})
