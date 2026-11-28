import { readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'

export type Kind = 'choose' | 'order' | 'type' | 'spell' | 'grid'

export interface EvidenceRef {
  reference: string
  verseId: string
}

export interface DealItem {
  id: string
  prompt: string
  options: string[]
  answer: string
  aliases: string[]
  note: string
  evidence: EvidenceRef[]
  sourceText: SuppliedSource[]
  reflect: boolean
  /** 1 easy, 2 medium, 3 hard. Packs written before the field existed read as 2. */
  difficulty: 1 | 2 | 3
}

export interface SuppliedSource {
  verseId: string
  reference: string
  text: string
}

export interface LiveGame {
  id: string
  title: string
  kind: Kind
  packId: string
  packRevision: number
  translationId: string
  hidden: boolean
  mechanic: string
  items: DealItem[]
}

export interface CatalogueGame {
  id: string
  title: string
  kind: string
  packId: string
  packRevision: number
  translationId: string
  questionCount: number
  live: boolean
  /** The pack cuts this mode. It is still listed so a client can choose to hide it. */
  hidden: boolean
  unavailableReason: string | null
}

const kinds = new Set<Kind>(['choose', 'order', 'type', 'spell', 'grid'])

/** These play loops need the phone: a grid, a scene, a menu of questions, or a team relay. */
const phoneMechanics = new Set(['word-search', 'ask', 'interview', 'scene', 'journey', 'quest', 'artifact', 'relay'])

export function loadCatalogue(directory: string) {
  const live = new Map<string, LiveGame>()
  const listed: CatalogueGame[] = []
  for (const name of readdirSync(directory).filter((entry) => entry.endsWith('.json'))) {
    const parsed: unknown = JSON.parse(readFileSync(join(directory, name), 'utf8'))
    if (!parsed || typeof parsed !== 'object' || !('games' in parsed)) continue
    const root = parsed as Record<string, unknown>
    const games = root.games
    if (!Array.isArray(games)) continue
    for (const entry of games) {
      const game = readGame(root, entry)
      if (!game) continue
      if (live.has(game.id) || listed.some((item) => item.id === game.id)) {
        throw new Error(`Duplicate game id ${game.id}`)
      }
      const playable = game.items.filter((item) => !promptLeaks(game.kind, item))
      const phoneOnly = phoneMechanics.has(game.mechanic)
      const reason = phoneOnly
        ? 'This mode is played on the phone.'
        : playable.length === 0
          ? 'The prompt already contains the answer.'
          : null
      listed.push({
        id: game.id,
        title: game.title,
        kind: game.kind,
        packId: game.packId,
        packRevision: game.packRevision,
        translationId: game.translationId,
        questionCount: playable.length,
        live: playable.length > 0 && !phoneOnly,
        hidden: game.hidden,
        unavailableReason: reason,
      })
      if (playable.length > 0 && !phoneOnly) live.set(game.id, { ...game, items: playable })
    }
    recordActGames(root, listed)
  }
  listed.sort((a, b) => a.title.localeCompare(b.title))
  return { live, listed }
}

function recordActGames(root: Record<string, unknown>, listed: CatalogueGame[]) {
  const games = root.games
  if (!Array.isArray(games)) return
  for (const entry of games) {
    if (!entry || typeof entry !== 'object') continue
    const game = entry as Record<string, unknown>
    if (game.kind !== 'act' || typeof game.id !== 'string' || typeof game.title !== 'string') continue
    if (listed.some((item) => item.id === game.id)) continue
    listed.push({
      id: game.id,
      title: game.title,
      kind: 'act',
      packId: text(root.packId),
      packRevision: number(root.revision),
      translationId: text(root.translationId),
      questionCount: 0,
      live: false,
      hidden: game.hidden === true,
      unavailableReason: 'A person in the room judges this. The server does not listen.',
    })
  }
}

function readGame(root: Record<string, unknown>, entry: unknown): LiveGame | null {
  if (!entry || typeof entry !== 'object') return null
  const game = entry as Record<string, unknown>
  if (typeof game.id !== 'string' || typeof game.title !== 'string' || typeof game.kind !== 'string') return null
  if (!kinds.has(game.kind as Kind) || !Array.isArray(game.items)) return null
  const items: DealItem[] = []
  for (const raw of game.items) {
    const item = readItem(raw)
    if (item) items.push(item)
  }
  if (items.length === 0) return null
  return {
    id: game.id,
    title: game.title,
    kind: game.kind as Kind,
    packId: text(root.packId),
    packRevision: number(root.revision),
    translationId: text(root.translationId),
    hidden: game.hidden === true,
    mechanic: text(game.mechanic),
    items,
  }
}

function readItem(raw: unknown): DealItem | null {
  if (!raw || typeof raw !== 'object') return null
  const item = raw as Record<string, unknown>
  if (item.withdrawn === true) return null
  if (typeof item.id !== 'string' || typeof item.prompt !== 'string') return null
  const answer = typeof item.answer === 'string' ? item.answer : Array.isArray(item.answer) ? item.answer.join('\n') : null
  if (answer === null) return null
  const options = Array.isArray(item.options) ? item.options.filter((option) => typeof option === 'string') : []
  const aliases = Array.isArray(item.aliases) ? item.aliases.filter((alias) => typeof alias === 'string') : []
  const evidence: EvidenceRef[] = []
  const sourceText: SuppliedSource[] = []
  if (Array.isArray(item.evidence)) {
    for (const source of item.evidence) {
      if (!source || typeof source !== 'object') continue
      const row = source as Record<string, unknown>
      if (typeof row.reference === 'string' && typeof row.verseId === 'string') {
        evidence.push({ reference: row.reference, verseId: row.verseId })
        if (typeof row.text === 'string') {
          sourceText.push({ reference: row.reference, verseId: row.verseId, text: row.text })
        }
      }
    }
  }
  return {
    id: item.id,
    prompt: item.prompt,
    options,
    answer,
    aliases,
    note: typeof item.note === 'string' ? item.note : '',
    evidence,
    sourceText,
    reflect: item.reflect === true,
    difficulty: item.difficulty === 1 || item.difficulty === 3 ? item.difficulty : 2,
  }
}

export function normalizePractice(value: string) {
  return value
    .trim()
    .toLowerCase()
    .replaceAll('’', "'")
    .replaceAll('‘', "'")
    .replaceAll('-', ' ')
    .replace(/[^a-z0-9'\s]/g, '')
    .replace(/\s+/g, ' ')
    .trim()
}

function promptLeaks(kind: Kind, item: DealItem) {
  if (kind === 'order') return false
  const answer = normalizePractice(item.answer)
  if (!answer) return false
  const prompt = normalizePractice(item.prompt)
  return new RegExp(`(?:^| )${answer.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}(?: |$)`).test(prompt)
}

export function dealItems(game: LiveGame, seed: number, requested: number) {
  const count = Math.min(Math.max(requested, 1), Math.min(10, game.items.length))
  const start = Math.abs(seed) % game.items.length
  return Array.from({ length: count }, (_, offset) => game.items[(start + offset) % game.items.length]!)
}

export function displayOptions(options: string[], seed: number) {
  const copy = [...options]
  let state = seed >>> 0 || 1
  const next = () => {
    state = (Math.imul(state, 1664525) + 1013904223) >>> 0
    return state / 2 ** 32
  }
  for (let index = copy.length - 1; index > 0; index -= 1) {
    const swap = Math.floor(next() * (index + 1))
    const current = copy[index]!
    copy[index] = copy[swap]!
    copy[swap] = current
  }
  if (copy.join('\u0000') === options.join('\u0000') && copy.length > 1) {
    const first = copy.shift()
    if (first !== undefined) copy.push(first)
  }
  return copy
}

export function answerIsCorrect(kind: Kind, item: { options: string[]; answer: string; aliases: string[] }, answer: string | string[]) {
  if (kind === 'choose') return typeof answer === 'string' && answer === item.answer
  if (kind === 'order') {
    return Array.isArray(answer) && answer.length === item.options.length && answer.every((part, index) => part === item.options[index])
  }
  if (typeof answer !== 'string') return false
  const got = normalizePractice(answer)
  return got === normalizePractice(item.answer) || item.aliases.some((alias) => got === normalizePractice(alias))
}

function text(value: unknown) {
  return typeof value === 'string' ? value : ''
}

function number(value: unknown) {
  return typeof value === 'number' ? value : 0
}
