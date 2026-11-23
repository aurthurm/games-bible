import { mkdirSync } from 'node:fs'
import { dirname } from 'node:path'
import { DatabaseSync } from 'node:sqlite'

import { now } from './ids.js'

type Sql = string | number | null

export class Db {
  private depth = 0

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
    this.depth += 1
    this.raw.exec('BEGIN IMMEDIATE')
    try {
      const value = fn()
      this.raw.exec('COMMIT')
      return value
    } catch (error) {
      this.raw.exec('ROLLBACK')
      throw error
    } finally {
      this.depth -= 1
    }
  }
}

const schema = `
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
`

export function openDb(path: string) {
  if (path !== ':memory:') mkdirSync(dirname(path), { recursive: true })
  const raw = new DatabaseSync(path)
  const db = new Db(raw)
  db.exec('PRAGMA foreign_keys = ON')
  db.exec(schema)
  db.run(
    `INSERT OR IGNORE INTO tenants (id, slug, name, kind, invite_code, created_at)
     VALUES ('ten_global', 'global', 'Global', 'global', NULL, ?)`,
    now(),
  )
  return db
}
