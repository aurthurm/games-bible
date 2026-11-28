import { readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'

import { ApiError } from './errors.js'

export const maxMistakes = 4
export const pointsPerStep = 100
export const pointsPerGroup = 100

const lineup = [
  { gameId: 'g01-finish-the-verse', title: 'Finish the Verse' },
  { gameId: 'g03-who-am-i', title: 'Who Am I?' },
  { gameId: 'g11-verse-scramble', title: 'Verse Scramble' },
  { gameId: 'g28-find-the-evidence', title: 'Find the Evidence' },
  { gameId: 'g03-who-am-i', title: 'Who Am I?' },
]

const colours = ['🟨', '🟩', '🟦', '🟪']

export interface DailyStep {
  position: number
  gameId: string
  itemId: string
  title: string
  engine: string
}

export interface DailyGroup {
  label: string
  words: string[]
}

export interface DailyPuzzle {
  day: string
  five: DailyStep[]
  connections: { id: string; title: string; groups: DailyGroup[]; board: string[] }
}

interface Pool {
  gameId: string
  engine: string
  itemIds: string[]
}

interface Board {
  id: string
  title: string
  groups: DailyGroup[]
}

export interface Pools {
  games: Pool[]
  boards: Board[]
}

export function loadPools(directory: string): Pools {
  const games: Pool[] = []
  const boards: Board[] = []
  for (const name of readdirSync(directory).filter((entry) => entry.endsWith('.json')).sort()) {
    const root: unknown = JSON.parse(readFileSync(join(directory, name), 'utf8'))
    if (!root || typeof root !== 'object') continue
    const pack = root as Record<string, unknown>
    if (typeof pack.gameId !== 'string' || !Array.isArray(pack.items) || pack.hidden === true) continue
    const live = pack.items.filter((item): item is Record<string, unknown> => !!item && typeof item === 'object' && (item as Record<string, unknown>).withdrawn !== true)
    const found = live.flatMap((item) => (typeof item.id === 'string' ? [item] : []))
    if (pack.engine === 'grouping') {
      for (const item of found) {
        const board = readBoard(item)
        if (board) boards.push(board)
      }
      continue
    }
    const itemIds = found.map((item) => item.id as string).sort()
    if (itemIds.length > 0) games.push({ gameId: pack.gameId, engine: typeof pack.engine === 'string' ? pack.engine : 'answer', itemIds })
  }
  boards.sort((a, b) => a.id.localeCompare(b.id))
  return { games, boards }
}

function readBoard(item: Record<string, unknown>): Board | null {
  if (!Array.isArray(item.groups) || item.groups.length !== 4) return null
  const groups: DailyGroup[] = []
  for (const raw of item.groups) {
    if (!raw || typeof raw !== 'object') return null
    const group = raw as Record<string, unknown>
    if (typeof group.label !== 'string' || !Array.isArray(group.words) || group.words.length !== 4) return null
    if (group.words.some((word) => typeof word !== 'string' || word.trim() === '')) return null
    groups.push({ label: group.label, words: group.words as string[] })
  }
  const seen = new Set(groups.flatMap((group) => group.words.map((word) => word.toLowerCase())))
  if (seen.size !== 16) return null
  return { id: item.id as string, title: typeof item.title === 'string' ? item.title : 'Connections', groups }
}

export function daySeed(day: string) {
  let hash = 0
  for (const code of day) hash = (hash * 33 + code.charCodeAt(0)) & 0x7fffffff
  return hash
}

function random(seed: number) {
  let state = seed >>> 0
  return () => {
    state = (state + 0x6d2b79f5) >>> 0
    let value = state
    value = Math.imul(value ^ (value >>> 15), value | 1)
    value ^= value + Math.imul(value ^ (value >>> 7), value | 61)
    return ((value ^ (value >>> 14)) >>> 0) / 4294967296
  }
}

function shuffled<T>(items: T[], next: () => number) {
  const copy = [...items]
  for (let index = copy.length - 1; index > 0; index -= 1) {
    const swap = Math.floor(next() * (index + 1))
    const held = copy[index]!
    copy[index] = copy[swap]!
    copy[swap] = held
  }
  return copy
}

export function buildPuzzle(day: string, pools: Pools): DailyPuzzle {
  if (pools.games.length === 0 || pools.boards.length === 0) {
    throw new ApiError(503, 'daily_unavailable', 'Today\'s puzzle is not ready.', true)
  }
  const next = random(daySeed(day))
  const used = new Set<string>()
  const five = lineup.map((slot, position): DailyStep => {
    const pool = pools.games.find((entry) => entry.gameId === slot.gameId) ?? pools.games[position % pools.games.length]!
    const open = pool.itemIds.filter((itemId) => !used.has(`${pool.gameId}:${itemId}`))
    const choices = open.length > 0 ? open : pool.itemIds
    const itemId = choices[Math.floor(next() * choices.length)]!
    used.add(`${pool.gameId}:${itemId}`)
    return { position, gameId: pool.gameId, itemId, title: slot.title, engine: pool.engine }
  })
  const chosen = pools.boards[Math.floor(next() * pools.boards.length)]!
  const words = shuffled(chosen.groups.flatMap((group) => group.words), next)
  return { day, five, connections: { id: chosen.id, title: chosen.title, groups: chosen.groups, board: words } }
}

export function publicPuzzle(puzzle: DailyPuzzle) {
  return {
    date: puzzle.day,
    five: { steps: puzzle.five },
    connections: {
      id: puzzle.connections.id,
      title: puzzle.connections.title,
      words: puzzle.connections.board,
      groupCount: puzzle.connections.groups.length,
      groupSize: 4,
      maxMistakes,
    },
  }
}

export interface Replay {
  solved: number[]
  rows: number[][]
  mistakes: number
  oneAway: boolean[]
  completed: boolean
  failed: boolean
}

export function replayGuesses(puzzle: DailyPuzzle, guesses: unknown): Replay {
  if (!Array.isArray(guesses) || guesses.length > 24) throw invalidGuesses()
  const owner = new Map<string, number>()
  puzzle.connections.groups.forEach((group, index) => group.words.forEach((word) => owner.set(word.toLowerCase(), index)))
  const replay: Replay = { solved: [], rows: [], mistakes: 0, oneAway: [], completed: false, failed: false }
  const tried = new Set<string>()
  for (const guess of guesses) {
    if (replay.completed || replay.failed) throw invalidGuesses()
    if (!Array.isArray(guess) || guess.length !== 4 || guess.some((word) => typeof word !== 'string')) throw invalidGuesses()
    const words = (guess as string[]).map((word) => word.trim().toLowerCase())
    const indexes = words.map((word) => owner.get(word))
    const key = [...words].sort().join('|')
    if (new Set(words).size !== 4 || indexes.some((group) => group === undefined) || tried.has(key)) throw invalidGuesses()
    tried.add(key)
    const groups = indexes as number[]
    if (groups.some((group) => replay.solved.includes(group))) throw invalidGuesses()
    replay.rows.push(groups)
    const counts = new Map<number, number>()
    for (const group of groups) counts.set(group, (counts.get(group) ?? 0) + 1)
    const best = Math.max(...counts.values())
    if (best === 4) {
      replay.solved.push(groups[0]!)
      replay.oneAway.push(false)
      if (replay.solved.length === puzzle.connections.groups.length) replay.completed = true
    } else {
      replay.mistakes += 1
      replay.oneAway.push(best === 3)
      if (replay.mistakes >= maxMistakes) replay.failed = true
    }
  }
  return replay
}

function invalidGuesses() {
  return new ApiError(400, 'invalid_guesses', 'Send each guess as four words from the board, with no repeats.')
}

export function scoreOf(correctSteps: number, solvedGroups: number) {
  return correctSteps * pointsPerStep + solvedGroups * pointsPerGroup
}

export function shareGrid(day: string, five: boolean[], replay: Replay) {
  const steps = five.map((correct) => (correct ? '🟩' : '🟥')).join('')
  const rows = replay.rows.map((row) => row.map((group) => colours[group] ?? '⬜').join(''))
  const tally = `${five.filter(Boolean).length}/${five.length}`
  return [`Bible Games Daily ${day}`, `Five ${steps} ${tally}`, `Connections ${replay.solved.length}/4`, ...rows].join('\n')
}
