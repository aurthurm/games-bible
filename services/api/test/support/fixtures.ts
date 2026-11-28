import { mkdirSync, mkdtempSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

export const verseText = 'Intreat me not to leave thee'
export const genesisText = 'In the beginning God created the heaven and the earth.'

function evidence(reference: string, text: string) {
  return [{ reference, verseId: `fixture:${reference.replace(/\W+/g, '.')}`, text }]
}

function choice(id: string, answer: string, wrong: string[]) {
  return { id, prompt: `Question ${id}`, options: [answer, ...wrong], answer, aliases: [], note: `Note ${id}`, evidence: evidence('Ruth 1:16', verseText) }
}

const rooms = {
  packId: 'fixture-rooms',
  revision: 1,
  translationId: 'fixture',
  games: [
    {
      id: 'bible-crossword',
      title: 'Crossword',
      kind: 'type',
      items: [{ id: 'cross-ruth', prompt: 'Four letters, she followed Naomi.', answer: 'Ruth', aliases: [], note: 'Ruth 1:16', evidence: evidence('Ruth 1:16', verseText) }],
    },
    { id: 'theme-trail', title: 'Theme trail', kind: 'choose', items: [choice('trail-one', 'Genesis 1:1', ['John 11:35', 'Psalm 23:1'])] },
    { id: 'reviewed-riddle', title: 'Riddle', kind: 'choose', items: [choice('riddle-one', 'Noah', ['Moses', 'Joshua'])] },
    {
      id: 'quiz-trail',
      title: 'Quiz trail',
      kind: 'choose',
      items: ['one', 'two', 'three', 'four'].map((name) => choice(`quiz-${name}`, 'Right', ['Wrong A', 'Wrong B'])),
    },
    {
      id: 'passage-jigsaw',
      title: 'Jigsaw',
      kind: 'order',
      items: [
        {
          id: 'jigsaw-one',
          prompt: 'Put these in order.',
          options: [genesisText, 'And the earth was without form, and void.', 'And God said, Let there be light.'],
          answer: [genesisText, 'And the earth was without form, and void.', 'And God said, Let there be light.'],
          aliases: [],
          note: 'Genesis 1',
          evidence: evidence('Genesis 1:1', genesisText),
        },
      ],
    },
    { id: 'charades', title: 'Charades', kind: 'act', items: [{ id: 'act-one', prompt: 'Act it out.' }] },
    { id: 'bible-taboo', title: 'Taboo', kind: 'act', items: [{ id: 'act-two', prompt: 'Do not say it.' }] },
  ],
}

function single(gameId: string, engine: string, ids: string[]) {
  return {
    packId: `fixture-${gameId}`,
    revision: 1,
    gameId,
    engine,
    translationId: 'fixture',
    items: ids.map((id) => ({ id, prompt: `Prompt ${id}`, answer: 'x' })),
  }
}

function board(id: string, words: string[][], extra: Record<string, unknown> = {}) {
  return {
    id,
    title: `Board ${id}`,
    groups: words.map((group, index) => ({ id: `${id}-${index}`, label: `${id} group ${index}`, words: group })),
    ...extra,
  }
}

const connections = {
  packId: 'fixture-connections',
  revision: 1,
  gameId: 'g18-bible-connections',
  engine: 'grouping',
  translationId: 'fixture',
  items: [
    board('alpha', [
      ['Pison', 'Gihon', 'Hiddekel', 'Euphrates'],
      ['man', 'lion', 'ox', 'eagle'],
      ['Saul', 'David', 'Solomon', 'Rehoboam'],
      ['gold', 'frankincense', 'myrrh', 'star'],
    ]),
    board('bravo', [
      ['Peter', 'Andrew', 'James', 'John'],
      ['Cain', 'Abel', 'Seth', 'Enoch'],
      ['Dan', 'Gad', 'Asher', 'Levi'],
      ['faith', 'hope', 'love', 'grace'],
    ]),
    board('charlie', [
      ['Matthew', 'Mark', 'Luke', 'Acts'],
      ['Ruth', 'Esther', 'Job', 'Jonah'],
      ['red', 'blue', 'green', 'purple'],
      ['salt', 'light', 'vine', 'bread'],
    ]),
    board('withdrawn', [['a1', 'a2', 'a3', 'a4'], ['b1', 'b2', 'b3', 'b4'], ['c1', 'c2', 'c3', 'c4'], ['d1', 'd2', 'd3', 'd4']], { withdrawn: true }),
    board('duplicate-words', [['same', 'a2', 'a3', 'a4'], ['same', 'b2', 'b3', 'b4'], ['c1', 'c2', 'c3', 'c4'], ['d1', 'd2', 'd3', 'd4']]),
  ],
}

export const boards = connections.items.filter((item) => item.id === 'alpha' || item.id === 'bravo' || item.id === 'charlie')

export function fixturePacks(options: { empty?: boolean } = {}) {
  const dir = mkdtempSync(join(tmpdir(), 'bible-packs-'))
  mkdirSync(dir, { recursive: true })
  const files: [string, unknown][] = [
    ['rooms.json', rooms],
    ['g01.json', single('g01-finish-the-verse', 'answer', ['fv-1', 'fv-2', 'fv-3'])],
    ['g03.json', single('g03-who-am-i', 'clues', ['who-1', 'who-2', 'who-3'])],
    ['g11.json', single('g11-verse-scramble', 'ordering', ['vs-1', 'vs-2'])],
    ['g28.json', single('g28-find-the-evidence', 'evidence', ['fe-1', 'fe-2'])],
    ['connections.json', connections],
  ]
  for (const [name, body] of files) {
    if (options.empty && name !== 'rooms.json') continue
    writeFileSync(join(dir, name), JSON.stringify(body))
  }
  return dir
}

export function makeClock(start = Date.parse('2026-11-25T10:00:00Z')) {
  let current = start
  const clock = () => current
  return Object.assign(clock, {
    advance(ms: number) {
      current += ms
    },
    set(ms: number) {
      current = ms
    },
  })
}
