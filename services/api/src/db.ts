import { mkdirSync } from 'node:fs'
import { dirname } from 'node:path'
import { DatabaseSync } from 'node:sqlite'

import { now } from './ids.js'

type Sql = string | number | null

export class Db {
  private depth = 0
  private pending: (() => void)[] = []

  constructor(readonly raw: DatabaseSync) {}

  exec(sql: string) {
    this.raw.exec(sql)
  }

  get<T>(sql: string, ...params: Sql[]): T | undefined {
    return this.raw.prepare(sql).get(...params) as T | undefined
  }

  all<T>(sql: string, ...params: Sql[]): T[] {
    return this.raw.prepare(sql).all(...params) as T[]
  }

  run(sql: string, ...params: Sql[]) {
    this.raw.prepare(sql).run(...params)
  }

  transact<T>(fn: () => T): T {
    if (this.depth > 0) return fn()
    this.raw.exec('BEGIN IMMEDIATE')
    this.depth += 1
    let value: T
    try {
      value = fn()
      this.raw.exec('COMMIT')
    } catch (error) {
      this.pending = []
      this.raw.exec('ROLLBACK')
      throw error
    } finally {
      this.depth -= 1
    }
    const callbacks = this.pending
    this.pending = []
    for (const callback of callbacks) callback()
    return value
  }

  afterCommit(callback: () => void) {
    if (this.depth === 0) callback()
    else this.pending.push(callback)
  }
}

const tables = `
CREATE TABLE IF NOT EXISTS tenants (
  id TEXT PRIMARY KEY,
  slug TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('global', 'organization')),
  invite_code TEXT,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS players (
  id TEXT PRIMARY KEY,
  display_name TEXT NOT NULL,
  token_hash TEXT NOT NULL UNIQUE,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS memberships (
  tenant_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('member', 'admin')),
  created_at TEXT NOT NULL,
  PRIMARY KEY (tenant_id, player_id)
);
CREATE TABLE IF NOT EXISTS rooms (
  id TEXT PRIMARY KEY,
  tenant_id TEXT NOT NULL,
  code TEXT NOT NULL,
  host_player_id TEXT NOT NULL,
  game_id TEXT NOT NULL,
  title TEXT NOT NULL,
  kind TEXT NOT NULL,
  pack_id TEXT NOT NULL,
  pack_revision INTEGER NOT NULL,
  status TEXT NOT NULL,
  seed INTEGER NOT NULL,
  cap INTEGER NOT NULL,
  cursor_index INTEGER NOT NULL,
  revealed INTEGER NOT NULL,
  sequence INTEGER NOT NULL,
  created_at TEXT NOT NULL,
  round_seconds INTEGER NOT NULL DEFAULT 0,
  score_rule INTEGER NOT NULL DEFAULT 1,
  round_opened_at INTEGER,
  UNIQUE (tenant_id, code)
);
CREATE TABLE IF NOT EXISTS room_members (
  room_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  state TEXT NOT NULL,
  ready INTEGER NOT NULL,
  connected INTEGER NOT NULL,
  joined_at TEXT NOT NULL,
  PRIMARY KEY (room_id, player_id)
);
CREATE TABLE IF NOT EXISTS room_items (
  room_id TEXT NOT NULL,
  position INTEGER NOT NULL,
  item_id TEXT NOT NULL,
  prompt TEXT NOT NULL,
  options_json TEXT NOT NULL,
  answer TEXT NOT NULL,
  aliases_json TEXT NOT NULL,
  note TEXT NOT NULL,
  evidence_json TEXT NOT NULL,
  PRIMARY KEY (room_id, position)
);
CREATE TABLE IF NOT EXISTS answers (
  room_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  item_id TEXT NOT NULL,
  request_id TEXT NOT NULL,
  answer_json TEXT NOT NULL,
  correct INTEGER NOT NULL,
  points INTEGER NOT NULL,
  created_at TEXT NOT NULL,
  elapsed_ms INTEGER,
  PRIMARY KEY (room_id, player_id, item_id),
  UNIQUE (room_id, player_id, request_id)
);
CREATE TABLE IF NOT EXISTS events (
  room_id TEXT NOT NULL,
  sequence INTEGER NOT NULL,
  type TEXT NOT NULL,
  payload TEXT NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (room_id, sequence)
);
CREATE TABLE IF NOT EXISTS challenges (
  id TEXT PRIMARY KEY,
  tenant_id TEXT NOT NULL,
  code TEXT NOT NULL,
  host_player_id TEXT NOT NULL,
  game_id TEXT NOT NULL,
  title TEXT NOT NULL,
  deadline_at TEXT,
  created_at TEXT NOT NULL,
  UNIQUE (tenant_id, code)
);
CREATE TABLE IF NOT EXISTS challenge_members (
  challenge_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  finished_at TEXT,
  PRIMARY KEY (challenge_id, player_id)
);
CREATE TABLE IF NOT EXISTS challenge_items (
  challenge_id TEXT NOT NULL,
  position INTEGER NOT NULL,
  item_id TEXT NOT NULL,
  prompt TEXT NOT NULL,
  options_json TEXT NOT NULL,
  answer TEXT NOT NULL,
  aliases_json TEXT NOT NULL,
  note TEXT NOT NULL,
  evidence_json TEXT NOT NULL,
  PRIMARY KEY (challenge_id, position)
);
CREATE TABLE IF NOT EXISTS challenge_answers (
  challenge_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  item_id TEXT NOT NULL,
  request_id TEXT NOT NULL,
  answer_json TEXT NOT NULL,
  correct INTEGER NOT NULL,
  points INTEGER NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (challenge_id, player_id, item_id),
  UNIQUE (challenge_id, player_id, request_id)
);
CREATE TABLE IF NOT EXISTS tournaments (
  id TEXT PRIMARY KEY,
  tenant_id TEXT NOT NULL,
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  host_player_id TEXT NOT NULL,
  game_id TEXT NOT NULL,
  status TEXT NOT NULL,
  room_id TEXT,
  created_at TEXT NOT NULL,
  UNIQUE (tenant_id, code)
);
CREATE TABLE IF NOT EXISTS tournament_members (
  tournament_id TEXT NOT NULL,
  player_id TEXT NOT NULL,
  PRIMARY KEY (tournament_id, player_id)
);
CREATE TABLE IF NOT EXISTS reflect_usage (
  player_id TEXT NOT NULL,
  day TEXT NOT NULL,
  count INTEGER NOT NULL,
  PRIMARY KEY (player_id, day)
);
CREATE TABLE IF NOT EXISTS reflect_awards (
  player_id TEXT NOT NULL,
  game_id TEXT NOT NULL,
  item_id TEXT NOT NULL,
  xp INTEGER NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (player_id, game_id, item_id)
);
CREATE TABLE IF NOT EXISTS daily_puzzles (
  day TEXT PRIMARY KEY,
  puzzle_json TEXT NOT NULL,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS daily_results (
  player_id TEXT NOT NULL,
  day TEXT NOT NULL,
  score INTEGER NOT NULL,
  result_json TEXT NOT NULL,
  grid TEXT NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (player_id, day)
);
CREATE TABLE IF NOT EXISTS sync_events (
  player_id TEXT NOT NULL,
  event_id TEXT NOT NULL,
  type TEXT NOT NULL,
  at INTEGER NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (player_id, event_id)
);
CREATE TABLE IF NOT EXISTS xp_ledger (
  player_id TEXT NOT NULL,
  event_id TEXT NOT NULL,
  at INTEGER NOT NULL,
  amount INTEGER NOT NULL,
  PRIMARY KEY (player_id, event_id)
);
CREATE TABLE IF NOT EXISTS play_log (
  player_id TEXT NOT NULL,
  event_id TEXT NOT NULL,
  game_id TEXT NOT NULL,
  item_id TEXT,
  correct INTEGER,
  at INTEGER NOT NULL,
  PRIMARY KEY (player_id, event_id)
);
CREATE TABLE IF NOT EXISTS streak_days (
  player_id TEXT NOT NULL,
  day TEXT NOT NULL,
  PRIMARY KEY (player_id, day)
);
CREATE TABLE IF NOT EXISTS memory_state (
  player_id TEXT NOT NULL,
  verse_id TEXT NOT NULL,
  stability REAL NOT NULL,
  difficulty REAL NOT NULL,
  reps INTEGER NOT NULL,
  lapses INTEGER NOT NULL,
  last_review INTEGER NOT NULL,
  due INTEGER NOT NULL,
  PRIMARY KEY (player_id, verse_id)
);
`

const indexes = `
CREATE INDEX IF NOT EXISTS memberships_player ON memberships (player_id);
CREATE INDEX IF NOT EXISTS room_members_player ON room_members (player_id, state);
CREATE INDEX IF NOT EXISTS answers_item ON answers (room_id, item_id);
CREATE INDEX IF NOT EXISTS challenge_members_player ON challenge_members (player_id);
CREATE INDEX IF NOT EXISTS challenge_answers_player ON challenge_answers (challenge_id, player_id);
CREATE INDEX IF NOT EXISTS tournament_members_player ON tournament_members (player_id);
CREATE INDEX IF NOT EXISTS tournaments_room ON tournaments (room_id);
CREATE INDEX IF NOT EXISTS xp_ledger_at ON xp_ledger (at);
CREATE INDEX IF NOT EXISTS xp_ledger_player_at ON xp_ledger (player_id, at);
CREATE INDEX IF NOT EXISTS play_log_player ON play_log (player_id, game_id);
CREATE INDEX IF NOT EXISTS memory_state_due ON memory_state (player_id, due);
`

const upgrades = [
  ['rooms', 'round_seconds', 'INTEGER NOT NULL DEFAULT 0'],
  ['rooms', 'score_rule', 'INTEGER NOT NULL DEFAULT 1'],
  ['rooms', 'round_opened_at', 'INTEGER'],
  ['answers', 'elapsed_ms', 'INTEGER'],
] as const

export function openDb(path: string) {
  if (path !== ':memory:') mkdirSync(dirname(path), { recursive: true })
  const raw = new DatabaseSync(path)
  const db = new Db(raw)
  db.exec('PRAGMA busy_timeout = 5000')
  db.exec('PRAGMA foreign_keys = ON')
  if (path !== ':memory:') {
    db.exec('PRAGMA journal_mode = WAL')
    db.exec('PRAGMA synchronous = NORMAL')
  }
  db.exec(tables)
  for (const [table, column, definition] of upgrades) {
    const columns = db.all<{ name: string }>(`PRAGMA table_info(${table})`)
    if (!columns.some((row) => row.name === column)) db.exec(`ALTER TABLE ${table} ADD COLUMN ${column} ${definition}`)
  }
  db.exec(indexes)
  db.run(
    `INSERT OR IGNORE INTO tenants (id, slug, name, kind, invite_code, created_at)
     VALUES ('ten_global', 'global', 'Global', 'global', NULL, ?)`,
    now(),
  )
  return db
}
