import {
  answerIsCorrect,
  dealItems,
  displayOptions,
  type CatalogueGame,
  type EvidenceRef,
  type Kind,
  type LiveGame,
  loadCatalogue,
} from './catalogue.js'
import type { Db } from './db.js'
import { ApiError } from './errors.js'
import type { Hub } from './hub.js'
import { hashToken, id, newToken, now, roomCode } from './ids.js'
import { reflectOnWords } from './reflect.js'
import { cleanName, cleanRequestId, cleanSlug } from './names.js'

const pointsForCorrect = 100
const defaultCap = 8
const maxCap = 20

interface Player {
  id: string
  displayName: string
}

interface TenantRow {
  id: string
  slug: string
  name: string
  kind: string
  invite_code: string | null
}

interface RoomRow {
  id: string
  tenant_id: string
  code: string
  host_player_id: string
  game_id: string
  title: string
  kind: Kind
  pack_id: string
  pack_revision: number
  status: string
  seed: number
  cap: number
  cursor_index: number
  revealed: number
  sequence: number
}

interface ItemRow {
  position: number
  item_id: string
  prompt: string
  options_json: string
  answer: string
  aliases_json: string
  note: string
  evidence_json: string
}

interface AnswerRow {
  item_id: string
  request_id: string
  answer_json: string
  correct: number
  points: number
  player_id: string
}

interface MemberRow {
  player_id: string
  display_name: string
  state: string
  ready: number
  connected: number
}

export class BibleServer {
  private hits = new Map<string, number[]>()

  constructor(
    readonly db: Db,
    readonly catalogue: ReturnType<typeof loadCatalogue>,
    readonly hub: Hub,
    readonly limits = { answersPer10s: 30, joinsPerMinute: 20 },
  ) {}

  catalogueView() {
    return {
      games: this.catalogue.listed,
      practiceOnThePhone: true,
      verseTextOnServer: false,
    }
  }

  createPlayer(displayName: unknown) {
    const name = cleanName(displayName)
    const token = newToken()
    const playerId = id('ply')
    const createdAt = now()
    this.db.transact(() => {
      this.db.run(
        'INSERT INTO players (id, display_name, token_hash, created_at) VALUES (?, ?, ?, ?)',
        playerId,
        name,
        hashToken(token),
        createdAt,
      )
      this.db.run(
        `INSERT INTO memberships (tenant_id, player_id, role, created_at)
         VALUES ('ten_global', ?, 'member', ?)`,
        playerId,
        createdAt,
      )
    })
    return { playerId, displayName: name, token, tenants: this.tenantsFor(playerId) }
  }

  playerFromToken(token: string): Player {
    const row = this.db.get<{ id: string; display_name: string }>(
      'SELECT id, display_name FROM players WHERE token_hash = ?',
      hashToken(token),
    )
    if (!row) throw new ApiError(401, 'unauthorized', 'Sign in again.')
    return { id: row.id, displayName: row.display_name }
  }

  me(player: Player) {
    return {
      playerId: player.id,
      displayName: player.displayName,
      tenants: this.tenantsFor(player.id),
      rooms: this.db.all<{ id: string; code: string; status: string; slug: string; title: string }>(
        `SELECT rooms.id, rooms.code, rooms.status, tenants.slug, rooms.title
         FROM room_members
         JOIN rooms ON rooms.id = room_members.room_id
         JOIN tenants ON tenants.id = rooms.tenant_id
         WHERE room_members.player_id = ? AND room_members.state = 'joined'
         ORDER BY rooms.created_at`,
        player.id,
      ),
    }
  }

  createTenant(player: Player, input: { name?: unknown; slug?: unknown }) {
    const slug = cleanSlug(input.slug)
    const name = cleanName(input.name)
    const existing = this.db.get('SELECT id FROM tenants WHERE slug = ?', slug)
    if (existing) throw new ApiError(409, 'slug_taken', 'That address is already in use.')
    const tenantId = id('ten')
    const invite = roomCode()
    const createdAt = now()
    this.db.transact(() => {
      this.db.run(
        'INSERT INTO tenants (id, slug, name, kind, invite_code, created_at) VALUES (?, ?, ?, ?, ?, ?)',
        tenantId,
        slug,
        name,
        'organization',
        invite,
        createdAt,
      )
      this.db.run(
        'INSERT INTO memberships (tenant_id, player_id, role, created_at) VALUES (?, ?, ?, ?)',
        tenantId,
        player.id,
        'admin',
        createdAt,
      )
    })
    return { tenantId, slug, name, kind: 'organization', role: 'admin', inviteCode: invite }
  }

  tenant(player: Player, slug: string) {
    const row = this.requireTenant(slug)
    const role = this.role(row.id, player.id)
    if (!role) throw new ApiError(404, 'tenant_not_found', 'That group was not found.')
    return {
      slug: row.slug,
      name: row.name,
      kind: row.kind,
      role,
      inviteCode: role === 'admin' ? row.invite_code : null,
    }
  }

  joinTenant(player: Player, slug: string, code: unknown) {
    const row = this.requireTenant(slug)
    if (row.kind === 'global') return this.tenant(player, slug)
    if (typeof code !== 'string' || code !== row.invite_code) {
      throw new ApiError(404, 'invite_not_found', 'That invite was not found.')
    }
    this.db.run(
      `INSERT OR IGNORE INTO memberships (tenant_id, player_id, role, created_at) VALUES (?, ?, 'member', ?)`,
      row.id,
      player.id,
      now(),
    )
    return this.tenant(player, slug)
  }

  createRoom(player: Player, slug: string, input: { gameId?: unknown; cap?: unknown; questionCount?: unknown }) {
    this.limit(`join:${player.id}`, this.limits.joinsPerMinute, 60_000)
    const tenant = this.requireMember(player, slug)
    const game = this.requireLiveGame(input.gameId)
    const cap = clampInt(input.cap, defaultCap, 2, maxCap)
    const seed = Math.floor(Math.random() * 1_000_000_000) + 1
    const dealt = dealItems(game, seed, clampInt(input.questionCount, 5, 1, 10))
    const roomId = id('room')
    const code = this.freshCode(tenant.id)
    const createdAt = now()
    this.db.transact(() => {
      this.db.run(
        `INSERT INTO rooms (
          id, tenant_id, code, host_player_id, game_id, title, kind, pack_id, pack_revision,
          status, seed, cap, cursor_index, revealed, sequence, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'lobby', ?, ?, -1, 0, 0, ?)`,
        roomId,
        tenant.id,
        code,
        player.id,
        game.id,
        game.title,
        game.kind,
        game.packId,
        game.packRevision,
        seed,
        cap,
        createdAt,
      )
      this.insertItems('room_items', 'room_id', roomId, dealt)
      this.db.run(
        `INSERT INTO room_members (room_id, player_id, state, ready, connected, joined_at)
         VALUES (?, ?, 'joined', 0, 0, ?)`,
        roomId,
        player.id,
        createdAt,
      )
    })
    this.emit(roomId, 'player_joined', { playerId: player.id, displayName: player.displayName })
    return { roomId, code, tenantSlug: tenant.slug, gameId: game.id, status: 'lobby' }
  }

  joinRoom(player: Player, input: { tenantSlug?: unknown; code?: unknown }) {
    this.limit(`join:${player.id}`, this.limits.joinsPerMinute, 60_000)
    if (typeof input.tenantSlug !== 'string' || typeof input.code !== 'string') {
      throw new ApiError(400, 'invalid_room', 'Send the group and the room code.')
    }
    const tenant = this.requireMember(player, input.tenantSlug)
    const room = this.db.get<RoomRow>(
      'SELECT * FROM rooms WHERE tenant_id = ? AND code = ?',
      tenant.id,
      input.code.trim().toUpperCase(),
    )
    if (!room) throw new ApiError(404, 'room_not_found', 'That room was not found.')
    const member = this.member(room.id, player.id)
    if (member?.state === 'removed') throw new ApiError(403, 'removed', 'The host removed you from this room.')
    if (!member || member.state !== 'joined') {
      if (room.status !== 'lobby') throw new ApiError(409, 'room_closed', 'This room is no longer taking players.')
      const count = this.joinedCount(room.id)
      if (count >= room.cap) throw new ApiError(409, 'room_full', 'This room is full.')
      this.db.run(
        `INSERT INTO room_members (room_id, player_id, state, ready, connected, joined_at)
         VALUES (?, ?, 'joined', 0, 0, ?)
         ON CONFLICT(room_id, player_id) DO UPDATE SET state = 'joined'`,
        room.id,
        player.id,
        now(),
      )
      this.emit(room.id, 'player_joined', { playerId: player.id, displayName: player.displayName })
    }
    return this.snapshot(player, room.id)
  }

  snapshot(player: Player, roomId: string) {
    const room = this.requireRoomMember(player, roomId)
    return this.snapshotOf(player, room)
  }

  ready(player: Player, roomId: string) {
    const room = this.requireRoomMember(player, roomId)
    this.db.run(`UPDATE room_members SET ready = 1 WHERE room_id = ? AND player_id = ? AND state = 'joined'`, room.id, player.id)
    this.emit(room.id, 'player_ready', { playerId: player.id })
    return this.snapshotOf(player, this.room(room.id))
  }

  lock(player: Player, roomId: string) {
    const room = this.requireHost(player, roomId)
    if (room.status === 'lobby') {
      this.db.run(`UPDATE rooms SET status = 'locked' WHERE id = ?`, room.id)
      this.emit(room.id, 'room_locked', {})
    }
    return this.snapshotOf(player, this.room(room.id))
  }

  start(player: Player, roomId: string) {
    const room = this.requireHost(player, roomId)
    if (room.status === 'playing' || room.status === 'finished') return this.snapshotOf(player, room)
    if (room.status !== 'lobby' && room.status !== 'locked') {
      throw new ApiError(409, 'room_closed', 'This room cannot be started.')
    }
    this.db.run(`UPDATE rooms SET status = 'playing', cursor_index = 0, revealed = 0 WHERE id = ?`, room.id)
    this.emit(room.id, 'room_locked', {})
    this.emit(room.id, 'round_opened', this.publicQuestion(this.room(room.id))!)
    return this.snapshotOf(player, this.room(room.id))
  }

  answer(player: Player, roomId: string, input: { itemId?: unknown; answer?: unknown; requestId?: unknown }) {
    this.limit(`answer:${player.id}`, this.limits.answersPer10s, 10_000)
    const room = this.requireRoomMember(player, roomId)
    if (room.status !== 'playing') throw new ApiError(409, 'round_closed', 'The host has not opened a question.')
    const requestId = cleanRequestId(input.requestId)
    const item = this.currentItem(room)
    if (typeof input.itemId !== 'string' || input.itemId !== item.item_id) {
      throw new ApiError(409, 'wrong_item', 'That question is not open.')
    }
    const submitted = parseAnswer(room.kind, input.answer)
    const existing = this.findAnswer('answers', 'room_id', room.id, player.id, requestId, item.item_id, submitted)
    if (existing) return this.privateResult(existing, item, true)
    if (room.revealed) throw new ApiError(409, 'round_closed', 'That question is already revealed.')
    const correct = answerIsCorrect(room.kind, storedItem(item), submitted)
    const points = correct ? pointsForCorrect : 0
    const createdAt = now()
    this.db.run(
      `INSERT INTO answers (room_id, player_id, item_id, request_id, answer_json, correct, points, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      room.id,
      player.id,
      item.item_id,
      requestId,
      JSON.stringify(submitted),
      correct ? 1 : 0,
      points,
      createdAt,
    )
    this.emit(room.id, 'answer_received', { playerId: player.id, itemId: item.item_id })
    if (this.everyoneAnswered(room.id, item.item_id)) this.revealCurrent(room.id)
    return {
      correct,
      points,
      duplicate: false,
      evidence: evidenceOf(item),
      note: item.note,
    }
  }

  reveal(player: Player, roomId: string) {
    const room = this.requireHost(player, roomId)
    if (room.status !== 'playing') throw new ApiError(409, 'round_closed', 'There is no open question.')
    return this.revealCurrent(room.id)
  }

  next(player: Player, roomId: string) {
    const room = this.requireHost(player, roomId)
    if (room.status !== 'playing' || !room.revealed) {
      throw new ApiError(409, 'round_open', 'Reveal this question before the next one.')
    }
    const count = this.itemCount('room_items', 'room_id', room.id)
    const nextIndex = room.cursor_index + 1
    if (nextIndex >= count) {
      this.db.run(`UPDATE rooms SET status = 'finished', cursor_index = ? WHERE id = ?`, nextIndex, room.id)
      this.emit(room.id, 'room_finished', { totals: this.totals(room.id, true) })
      return this.snapshotOf(player, this.room(room.id))
    }
    this.db.run(`UPDATE rooms SET cursor_index = ?, revealed = 0 WHERE id = ?`, nextIndex, room.id)
    const opened = this.room(room.id)
    this.emit(room.id, 'round_opened', this.publicQuestion(opened)!)
    return this.snapshotOf(player, opened)
  }

  leave(player: Player, roomId: string) {
    const room = this.requireRoomMember(player, roomId)
    this.db.run(`UPDATE room_members SET state = 'left', connected = 0, ready = 0 WHERE room_id = ? AND player_id = ?`, room.id, player.id)
    this.emit(room.id, 'player_left', { playerId: player.id })
    return { left: true }
  }

  remove(player: Player, roomId: string, targetId: unknown) {
    const room = this.requireHost(player, roomId)
    if (typeof targetId !== 'string' || targetId === room.host_player_id) {
      throw new ApiError(400, 'invalid_player', 'Choose another player in the room.')
    }
    const target = this.member(room.id, targetId)
    if (!target || target.state === 'removed') throw new ApiError(404, 'player_not_found', 'That player is not in the room.')
    this.db.run(`UPDATE room_members SET state = 'removed', connected = 0 WHERE room_id = ? AND player_id = ?`, room.id, targetId)
    this.emit(room.id, 'player_removed', { playerId: targetId })
    return this.snapshotOf(player, this.room(room.id))
  }

  transfer(player: Player, roomId: string, targetId: unknown) {
    const room = this.requireHost(player, roomId)
    if (typeof targetId !== 'string') throw new ApiError(400, 'invalid_player', 'Choose a player in the room.')
    const target = this.member(room.id, targetId)
    if (!target || target.state !== 'joined') throw new ApiError(404, 'player_not_found', 'That player is not in the room.')
    this.db.run('UPDATE rooms SET host_player_id = ? WHERE id = ?', targetId, room.id)
    this.emit(room.id, 'host_changed', { playerId: targetId })
    return this.snapshotOf(player, this.room(room.id))
  }

  events(player: Player, roomId: string, after: number) {
    this.requireRoomMember(player, roomId)
    return this.db.all<{ sequence: number; type: string; payload: string }>(
      'SELECT sequence, type, payload FROM events WHERE room_id = ? AND sequence > ? ORDER BY sequence',
      roomId,
      after,
    ).map((row) => ({
      type: row.type,
      roomId,
      sequence: row.sequence,
      payload: JSON.parse(row.payload) as Record<string, unknown>,
    }))
  }

  connect(player: Player, roomId: string) {
    const room = this.requireRoomMember(player, roomId)
    this.db.run(`UPDATE room_members SET connected = 1 WHERE room_id = ? AND player_id = ? AND state = 'joined'`, room.id, player.id)
    this.emit(room.id, 'presence', { playerId: player.id, connected: true })
    return this.snapshotOf(player, this.room(room.id))
  }

  disconnect(playerId: string, roomId: string) {
    if (this.hub.connected(roomId, playerId)) return
    const member = this.member(roomId, playerId)
    if (!member || member.state !== 'joined') return
    this.db.run('UPDATE room_members SET connected = 0 WHERE room_id = ? AND player_id = ?', roomId, playerId)
    this.emit(roomId, 'presence', { playerId, connected: false })
  }

  react(player: Player, roomId: string, reaction: unknown) {
    const room = this.requireRoomMember(player, roomId)
    if (reaction !== 'amen' && reaction !== 'thinking' && reaction !== 'well-done') {
      throw new ApiError(400, 'invalid_reaction', 'Choose one of the prepared reactions.')
    }
    this.emit(room.id, 'reaction', { playerId: player.id, reaction })
    return { reaction }
  }

  createChallenge(player: Player, slug: string, input: { gameId?: unknown; questionCount?: unknown; deadlineAt?: unknown }) {
    const tenant = this.requireMember(player, slug)
    const game = this.requireLiveGame(input.gameId)
    const deadline = optionalTime(input.deadlineAt)
    const seed = Math.floor(Math.random() * 1_000_000_000) + 1
    const dealt = dealItems(game, seed, clampInt(input.questionCount, 5, 1, 10))
    const challengeId = id('ch')
    const code = this.freshChallengeCode(tenant.id)
    const createdAt = now()
    this.db.transact(() => {
      this.db.run(
        `INSERT INTO challenges (id, tenant_id, code, host_player_id, game_id, title, deadline_at, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        challengeId,
        tenant.id,
        code,
        player.id,
        game.id,
        game.title,
        deadline,
        createdAt,
      )
      this.insertItems('challenge_items', 'challenge_id', challengeId, dealt)
      this.db.run(
        'INSERT INTO challenge_members (challenge_id, player_id, finished_at) VALUES (?, ?, NULL)',
        challengeId,
        player.id,
      )
    })
    return { challengeId, code, tenantSlug: tenant.slug, gameId: game.id }
  }

  joinChallenge(player: Player, input: { tenantSlug?: unknown; code?: unknown }) {
    if (typeof input.tenantSlug !== 'string' || typeof input.code !== 'string') {
      throw new ApiError(400, 'invalid_challenge', 'Send the group and the challenge code.')
    }
    const tenant = this.requireMember(player, input.tenantSlug)
    const challenge = this.challengeByCode(tenant.id, input.code.trim().toUpperCase())
    const members = this.challengeMembers(challenge.id)
    if (!members.some((member) => member.player_id === player.id)) {
      if (members.length >= 2) throw new ApiError(409, 'challenge_full', 'This challenge already has two players.')
      this.db.run(
        'INSERT INTO challenge_members (challenge_id, player_id, finished_at) VALUES (?, ?, NULL)',
        challenge.id,
        player.id,
      )
    }
    return this.challengeView(player, challenge.id)
  }

  challenge(player: Player, challengeId: string) {
    this.requireChallengeMember(player, challengeId)
    return this.challengeView(player, challengeId)
  }

  answerChallenge(player: Player, challengeId: string, input: { itemId?: unknown; answer?: unknown; requestId?: unknown }) {
    this.limit(`answer:${player.id}`, this.limits.answersPer10s, 10_000)
    const challenge = this.requireChallengeMember(player, challengeId)
    if (this.challengeClosed(challenge.id)) throw new ApiError(409, 'challenge_closed', 'This challenge is already complete.')
    const requestId = cleanRequestId(input.requestId)
    if (typeof input.itemId !== 'string') throw new ApiError(400, 'invalid_answer', 'Choose a question.')
    const item = this.db.get<ItemRow>(
      'SELECT * FROM challenge_items WHERE challenge_id = ? AND item_id = ?',
      challenge.id,
      input.itemId,
    )
    if (!item) throw new ApiError(404, 'item_not_found', 'That question is not in this challenge.')
    const game = this.catalogue.live.get(challenge.game_id)
    if (!game) throw new ApiError(409, 'game_unavailable', 'That game is not available.')
    const submitted = parseAnswer(game.kind, input.answer)
    const existing = this.findAnswer('challenge_answers', 'challenge_id', challenge.id, player.id, requestId, item.item_id, submitted)
    if (existing) return this.privateResult(existing, item, true)
    const correct = answerIsCorrect(game.kind, storedItem(item), submitted)
    this.db.run(
      `INSERT INTO challenge_answers (
        challenge_id, player_id, item_id, request_id, answer_json, correct, points, created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      challenge.id,
      player.id,
      item.item_id,
      requestId,
      JSON.stringify(submitted),
      correct ? 1 : 0,
      correct ? pointsForCorrect : 0,
      now(),
    )
    const total = this.itemCount('challenge_items', 'challenge_id', challenge.id)
    const mine = this.db.get<{ count: number }>(
      'SELECT COUNT(*) AS count FROM challenge_answers WHERE challenge_id = ? AND player_id = ?',
      challenge.id,
      player.id,
    )
    if ((mine?.count ?? 0) >= total) this.finishChallenge(player, challenge.id)
    return this.privateResult(
      { correct: correct ? 1 : 0, points: correct ? pointsForCorrect : 0, answer_json: JSON.stringify(submitted), item_id: item.item_id, request_id: requestId, player_id: player.id },
      item,
      false,
    )
  }

  async reflect(input: { gameId?: unknown; itemId?: unknown; words?: unknown }) {
    if (typeof input.gameId !== 'string' || typeof input.itemId !== 'string' || typeof input.words !== 'string') {
      throw new ApiError(400, 'invalid_reflection', 'Send the game, the question, and your words.')
    }
    const game = this.catalogue.live.get(input.gameId)
    const item = game?.items.find((entry) => entry.id === input.itemId)
    if (!game || !item || !item.reflect) throw new ApiError(404, 'item_not_found', 'That reflection is not available.')
    return reflectOnWords({
      apiKey: process.env.OPENAI_API_KEY,
      model: process.env.OPENAI_MODEL || 'gpt-4.1-mini',
      words: input.words,
      supplied: item.sourceText,
    })
  }

  createTournament(player: Player, slug: string, input: { name?: unknown; gameId?: unknown }) {
    const tenant = this.requireMember(player, slug)
    const game = this.requireLiveGame(input.gameId)
    const name = cleanName(input.name)
    const tournamentId = id('trn')
    const code = this.freshTournamentCode(tenant.id)
    const createdAt = now()
    this.db.transact(() => {
      this.db.run(
        `INSERT INTO tournaments (id, tenant_id, code, name, host_player_id, game_id, status, room_id, created_at)
         VALUES (?, ?, ?, ?, ?, ?, 'open', NULL, ?)`,
        tournamentId,
        tenant.id,
        code,
        name,
        player.id,
        game.id,
        createdAt,
      )
      this.db.run(
        'INSERT INTO tournament_members (tournament_id, player_id) VALUES (?, ?)',
        tournamentId,
        player.id,
      )
    })
    return this.tournamentView(tournamentId)
  }

  joinTournament(player: Player, input: { tenantSlug?: unknown; code?: unknown }) {
    if (typeof input.tenantSlug !== 'string' || typeof input.code !== 'string') {
      throw new ApiError(400, 'invalid_tournament', 'Send the group and the tournament code.')
    }
    const tenant = this.requireMember(player, input.tenantSlug)
    const row = this.db.get<{ id: string; status: string }>(
      'SELECT id, status FROM tournaments WHERE tenant_id = ? AND code = ?',
      tenant.id,
      input.code.trim().toUpperCase(),
    )
    if (!row) throw new ApiError(404, 'tournament_not_found', 'That tournament was not found.')
    if (row.status !== 'open') throw new ApiError(409, 'tournament_closed', 'This tournament is no longer taking players.')
    this.db.run(
      'INSERT OR IGNORE INTO tournament_members (tournament_id, player_id) VALUES (?, ?)',
      row.id,
      player.id,
    )
    return this.tournamentView(row.id)
  }

  startTournament(player: Player, tournamentId: string) {
    const row = this.tournamentRow(tournamentId)
    if (row.host_player_id !== player.id) throw new ApiError(403, 'not_host', 'Only the host can start.')
    if (row.room_id) return this.tournamentView(tournamentId)
    const tenant = this.db.get<{ slug: string }>('SELECT slug FROM tenants WHERE id = ?', row.tenant_id)
    if (!tenant) throw new ApiError(404, 'tenant_not_found', 'That group was not found.')
    const room = this.createRoom(player, tenant.slug, { gameId: row.game_id, cap: 8, questionCount: 3 })
    this.db.run(`UPDATE tournaments SET status = 'playing', room_id = ? WHERE id = ?`, room.roomId as string, tournamentId)
    return this.tournamentView(tournamentId)
  }

  tournament(player: Player, tournamentId: string) {
    const row = this.tournamentRow(tournamentId)
    const member = this.db.get(
      'SELECT player_id FROM tournament_members WHERE tournament_id = ? AND player_id = ?',
      tournamentId,
      player.id,
    )
    if (!member) throw new ApiError(404, 'tournament_not_found', 'That tournament was not found.')
    return this.tournamentView(row.id)
  }

  finishChallenge(player: Player, challengeId: string) {
    this.requireChallengeMember(player, challengeId)
    this.db.run(
      `UPDATE challenge_members SET finished_at = COALESCE(finished_at, ?) WHERE challenge_id = ? AND player_id = ?`,
      now(),
      challengeId,
      player.id,
    )
    return this.challengeView(player, challengeId)
  }

  private challengeView(player: Player, challengeId: string) {
    const challenge = this.challengeRow(challengeId)
    const closed = this.challengeClosed(challengeId)
    const items = this.db.all<ItemRow>('SELECT * FROM challenge_items WHERE challenge_id = ? ORDER BY position', challengeId)
    const answers = this.db.all<AnswerRow>('SELECT * FROM challenge_answers WHERE challenge_id = ?', challengeId)
    const members = this.challengeMembers(challengeId)
    const game = this.catalogue.live.get(challenge.game_id)
    return {
      challengeId,
      gameId: challenge.game_id,
      title: challenge.title,
      closed,
      deadlineAt: challenge.deadline_at,
      questions: items.map((item) => questionView(item, game?.kind ?? 'choose', challenge.created_at.length + item.position)),
      yours: answers
        .filter((row) => row.player_id === player.id)
        .map((row) => ({
          itemId: row.item_id,
          correct: row.correct === 1,
          points: row.points,
          evidence: evidenceOf(items.find((item) => item.item_id === row.item_id)!),
        })),
      players: members.map((member) => ({
        playerId: member.player_id,
        finished: member.finished_at !== null,
        points: closed ? answers.filter((row) => row.player_id === member.player_id).reduce((sum, row) => sum + row.points, 0) : null,
      })),
    }
  }

  private snapshotOf(player: Player, room: RoomRow) {
    const members = this.roster(room.id)
    const item = room.status === 'playing' && room.cursor_index >= 0 ? this.itemAt('room_items', 'room_id', room.id, room.cursor_index) : undefined
    const answers = item
      ? this.db.all<AnswerRow>('SELECT * FROM answers WHERE room_id = ? AND item_id = ?', room.id, item.item_id)
      : []
    const mine = answers.find((row) => row.player_id === player.id)
    const show = room.revealed === 1 || room.status === 'finished'
    return {
      roomId: room.id,
      sequence: room.sequence,
      tenantSlug: this.tenantSlug(room.tenant_id),
      code: room.code,
      gameId: room.game_id,
      title: room.title,
      status: room.status,
      cap: room.cap,
      hostPlayerId: room.host_player_id,
      youAreHost: room.host_player_id === player.id,
      kind: room.kind,
      question: item ? questionView(item, room.kind, room.seed + item.position) : null,
      answeredPlayerIds: answers.map((row) => row.player_id),
      revealed: show,
      yourAnswer: mine ? { correct: mine.correct === 1, points: mine.points, evidence: evidenceOf(item!), note: item!.note } : null,
      reveal: show && item
        ? {
            itemId: item.item_id,
            note: item.note,
            evidence: evidenceOf(item),
            scores: answers.map((row) => ({ playerId: row.player_id, correct: row.correct === 1, points: row.points })),
          }
        : null,
      totals: show ? this.totals(room.id, true) : null,
      roster: members.map((member) => ({
        playerId: member.player_id,
        displayName: member.display_name,
        state: member.state,
        ready: member.ready === 1,
        connected: member.connected === 1,
        host: member.player_id === room.host_player_id,
      })),
    }
  }

  private revealCurrent(roomId: string) {
    const room = this.room(roomId)
    const item = this.currentItem(room)
    if (!room.revealed) {
      this.db.run('UPDATE rooms SET revealed = 1 WHERE id = ?', roomId)
      const answers = this.db.all<AnswerRow>('SELECT * FROM answers WHERE room_id = ? AND item_id = ?', roomId, item.item_id)
      this.emit(roomId, 'round_revealed', {
        itemId: item.item_id,
        note: item.note,
        evidence: evidenceOf(item),
        scores: answers.map((row) => ({ playerId: row.player_id, correct: row.correct === 1, points: row.points })),
      })
    }
    return {
      itemId: item.item_id,
      evidence: evidenceOf(item),
      note: item.note,
    }
  }

  private everyoneAnswered(roomId: string, itemId: string) {
    const members = this.db.all<{ player_id: string }>(
      `SELECT player_id FROM room_members WHERE room_id = ? AND state = 'joined'`,
      roomId,
    )
    if (members.length === 0) return false
    const answers = this.db.all<{ player_id: string }>('SELECT player_id FROM answers WHERE room_id = ? AND item_id = ?', roomId, itemId)
    const done = new Set(answers.map((row) => row.player_id))
    return members.every((member) => done.has(member.player_id))
  }

  private emit(roomId: string, type: string, payload: Record<string, unknown>) {
    const sequence = this.db.transact(() => {
      const row = this.db.get<{ sequence: number }>('UPDATE rooms SET sequence = sequence + 1 WHERE id = ? RETURNING sequence', roomId)
      if (!row) throw new ApiError(404, 'room_not_found', 'That room was not found.')
      this.db.run(
        'INSERT INTO events (room_id, sequence, type, payload, created_at) VALUES (?, ?, ?, ?, ?)',
        roomId,
        row.sequence,
        type,
        JSON.stringify(payload),
        now(),
      )
      return row.sequence
    })
    this.hub.publish({ type, roomId, sequence, payload })
    return sequence
  }

  private totals(roomId: string, revealedOnly: boolean) {
    const room = this.room(roomId)
    const answers = this.db.all<{ player_id: string; points: number; position: number }>(
      `SELECT answers.player_id, answers.points, room_items.position
       FROM answers JOIN room_items ON room_items.room_id = answers.room_id AND room_items.item_id = answers.item_id
       WHERE answers.room_id = ?`,
      roomId,
    )
    const members = this.roster(roomId).filter((member) => member.state !== 'removed')
    return members.map((member) => ({
      playerId: member.player_id,
      points: answers
        .filter((row) => row.player_id === member.player_id)
        .filter((row) => !revealedOnly || row.position < room.cursor_index || (row.position === room.cursor_index && room.revealed === 1) || room.status === 'finished')
        .reduce((sum, row) => sum + row.points, 0),
    }))
  }

  private publicQuestion(room: RoomRow) {
    const item = this.currentItem(room)
    return questionView(item, room.kind, room.seed + item.position)
  }

  private insertItems(table: 'room_items' | 'challenge_items', column: 'room_id' | 'challenge_id', ownerId: string, items: ReturnType<typeof dealItems>) {
    items.forEach((item, position) => {
      this.db.run(
        `INSERT INTO ${table} (
          ${column}, position, item_id, prompt, options_json, answer, aliases_json, note, evidence_json
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        ownerId,
        position,
        item.id,
        item.prompt,
        JSON.stringify(item.options),
        item.answer,
        JSON.stringify(item.aliases),
        item.note,
        JSON.stringify(item.evidence),
      )
    })
  }

  private findAnswer(table: 'answers' | 'challenge_answers', column: 'room_id' | 'challenge_id', ownerId: string, playerId: string, requestId: string, itemId: string, submitted: string | string[]) {
    const byRequest = this.db.get<AnswerRow>(
      `SELECT * FROM ${table} WHERE ${column} = ? AND player_id = ? AND request_id = ?`,
      ownerId,
      playerId,
      requestId,
    )
    if (byRequest) {
      if (byRequest.item_id !== itemId || byRequest.answer_json !== JSON.stringify(submitted)) {
        throw new ApiError(409, 'idempotency_conflict', 'That request id was already used for a different answer.')
      }
      return byRequest
    }
    return this.db.get<AnswerRow>(
      `SELECT * FROM ${table} WHERE ${column} = ? AND player_id = ? AND item_id = ?`,
      ownerId,
      playerId,
      itemId,
    )
  }

  private privateResult(row: AnswerRow, item: ItemRow, duplicate: boolean) {
    return {
      correct: row.correct === 1,
      points: row.points,
      duplicate,
      evidence: evidenceOf(item),
      note: item.note,
    }
  }

  private freshCode(tenantId: string) {
    for (let attempt = 0; attempt < 8; attempt += 1) {
      const code = roomCode()
      const taken = this.db.get('SELECT id FROM rooms WHERE tenant_id = ? AND code = ?', tenantId, code)
      if (!taken) return code
    }
    throw new ApiError(503, 'code_unavailable', 'Try creating the room again.', true)
  }

  private freshTournamentCode(tenantId: string) {
    for (let attempt = 0; attempt < 8; attempt += 1) {
      const code = roomCode()
      const taken = this.db.get('SELECT id FROM tournaments WHERE tenant_id = ? AND code = ?', tenantId, code)
      if (!taken) return code
    }
    throw new ApiError(503, 'code_unavailable', 'Try creating the tournament again.', true)
  }

  private tournamentRow(tournamentId: string) {
    const row = this.db.get<{ id: string; host_player_id: string; game_id: string; tenant_id: string; room_id: string | null; name: string; code: string; status: string }>(
      'SELECT id, host_player_id, game_id, tenant_id, room_id, name, code, status FROM tournaments WHERE id = ?',
      tournamentId,
    )
    if (!row) throw new ApiError(404, 'tournament_not_found', 'That tournament was not found.')
    return row
  }

  private tournamentView(tournamentId: string) {
    const row = this.tournamentRow(tournamentId)
    const members = this.db.all<{ player_id: string; display_name: string }>(
      `SELECT tournament_members.player_id, players.display_name
       FROM tournament_members JOIN players ON players.id = tournament_members.player_id
       WHERE tournament_members.tournament_id = ?`,
      tournamentId,
    )
    return {
      tournamentId,
      name: row.name,
      code: row.code,
      gameId: row.game_id,
      status: row.status,
      roomId: row.room_id,
      prizes: false,
      note: 'No prizes.',
      roster: members.map((member) => ({ playerId: member.player_id, displayName: member.display_name })),
    }
  }

  private freshChallengeCode(tenantId: string) {
    for (let attempt = 0; attempt < 8; attempt += 1) {
      const code = roomCode()
      const taken = this.db.get('SELECT id FROM challenges WHERE tenant_id = ? AND code = ?', tenantId, code)
      if (!taken) return code
    }
    throw new ApiError(503, 'code_unavailable', 'Try creating the challenge again.', true)
  }

  private requireLiveGame(gameId: unknown) {
    if (typeof gameId !== 'string') throw new ApiError(400, 'invalid_game', 'Choose a game.')
    const listed = this.catalogue.listed.find((game) => game.id === gameId)
    const live = this.catalogue.live.get(gameId)
    if (!listed) throw new ApiError(404, 'game_not_found', 'That game was not found.')
    if (!live || !listed.live) throw new ApiError(409, 'game_not_live', listed.unavailableReason ?? 'That game cannot be played in a room.')
    return live
  }

  private requireTenant(slug: string) {
    const row = this.db.get<TenantRow>('SELECT * FROM tenants WHERE slug = ?', slug)
    if (!row) throw new ApiError(404, 'tenant_not_found', 'That group was not found.')
    return row
  }

  private requireMember(player: Player, slug: string) {
    const tenant = this.requireTenant(slug)
    if (!this.role(tenant.id, player.id)) throw new ApiError(403, 'not_a_member', 'Join this group before opening a room.')
    return tenant
  }

  private role(tenantId: string, playerId: string) {
    return this.db.get<{ role: string }>('SELECT role FROM memberships WHERE tenant_id = ? AND player_id = ?', tenantId, playerId)?.role
  }

  private tenantsFor(playerId: string) {
    return this.db.all<{ slug: string; name: string; kind: string; role: string }>(
      `SELECT tenants.slug, tenants.name, tenants.kind, memberships.role
       FROM memberships JOIN tenants ON tenants.id = memberships.tenant_id
       WHERE memberships.player_id = ?
       ORDER BY tenants.kind, tenants.name`,
      playerId,
    )
  }

  private requireRoomMember(player: Player, roomId: string) {
    const room = this.db.get<RoomRow>('SELECT * FROM rooms WHERE id = ?', roomId)
    const member = room ? this.member(room.id, player.id) : undefined
    if (!room || !member || member.state === 'removed' || member.state === 'left') {
      throw new ApiError(404, 'room_not_found', 'That room was not found.')
    }
    return room
  }

  private requireHost(player: Player, roomId: string) {
    const room = this.requireRoomMember(player, roomId)
    if (room.host_player_id !== player.id) throw new ApiError(403, 'not_host', 'Only the host can do that.')
    return room
  }

  private room(roomId: string) {
    const room = this.db.get<RoomRow>('SELECT * FROM rooms WHERE id = ?', roomId)
    if (!room) throw new ApiError(404, 'room_not_found', 'That room was not found.')
    return room
  }

  private member(roomId: string, playerId: string) {
    return this.db.get<{ state: string }>('SELECT state FROM room_members WHERE room_id = ? AND player_id = ?', roomId, playerId)
  }

  private roster(roomId: string) {
    return this.db.all<MemberRow>(
      `SELECT room_members.player_id, players.display_name, room_members.state, room_members.ready, room_members.connected
       FROM room_members JOIN players ON players.id = room_members.player_id
       WHERE room_members.room_id = ?
       ORDER BY room_members.joined_at`,
      roomId,
    )
  }

  private joinedCount(roomId: string) {
    return this.db.get<{ count: number }>(
      `SELECT COUNT(*) AS count FROM room_members WHERE room_id = ? AND state = 'joined'`,
      roomId,
    )?.count ?? 0
  }

  private currentItem(room: RoomRow) {
    const item = this.itemAt('room_items', 'room_id', room.id, room.cursor_index)
    if (!item) throw new ApiError(409, 'round_closed', 'There is no open question.')
    return item
  }

  private itemAt(table: 'room_items' | 'challenge_items', column: 'room_id' | 'challenge_id', ownerId: string, position: number) {
    return this.db.get<ItemRow>(`SELECT * FROM ${table} WHERE ${column} = ? AND position = ?`, ownerId, position)
  }

  private itemCount(table: 'room_items' | 'challenge_items', column: 'room_id' | 'challenge_id', ownerId: string) {
    return this.db.get<{ count: number }>(`SELECT COUNT(*) AS count FROM ${table} WHERE ${column} = ?`, ownerId)?.count ?? 0
  }

  private tenantSlug(tenantId: string) {
    return this.db.get<{ slug: string }>('SELECT slug FROM tenants WHERE id = ?', tenantId)?.slug ?? ''
  }

  private challengeByCode(tenantId: string, code: string) {
    const row = this.db.get<{ id: string }>('SELECT id FROM challenges WHERE tenant_id = ? AND code = ?', tenantId, code)
    if (!row) throw new ApiError(404, 'challenge_not_found', 'That challenge was not found.')
    return this.challengeRow(row.id)
  }

  private challengeRow(challengeId: string) {
    const row = this.db.get<{ id: string; game_id: string; title: string; deadline_at: string | null; created_at: string }>(
      'SELECT id, game_id, title, deadline_at, created_at FROM challenges WHERE id = ?',
      challengeId,
    )
    if (!row) throw new ApiError(404, 'challenge_not_found', 'That challenge was not found.')
    return row
  }

  private requireChallengeMember(player: Player, challengeId: string) {
    const challenge = this.challengeRow(challengeId)
    const member = this.db.get('SELECT player_id FROM challenge_members WHERE challenge_id = ? AND player_id = ?', challengeId, player.id)
    if (!member) throw new ApiError(404, 'challenge_not_found', 'That challenge was not found.')
    return challenge
  }

  private challengeMembers(challengeId: string) {
    return this.db.all<{ player_id: string; finished_at: string | null }>(
      'SELECT player_id, finished_at FROM challenge_members WHERE challenge_id = ?',
      challengeId,
    )
  }

  private challengeClosed(challengeId: string) {
    const challenge = this.challengeRow(challengeId)
    if (challenge.deadline_at && Date.parse(challenge.deadline_at) <= Date.now()) return true
    const members = this.challengeMembers(challengeId)
    return members.length >= 2 && members.every((member) => member.finished_at)
  }

  private limit(key: string, max: number, windowMs: number) {
    const current = Date.now()
    const recent = (this.hits.get(key) ?? []).filter((stamp) => current - stamp < windowMs)
    if (recent.length >= max) throw new ApiError(429, 'rate_limited', 'Wait a moment and try again.', true)
    recent.push(current)
    this.hits.set(key, recent)
  }
}

function questionView(item: ItemRow, kind: Kind, seed: number) {
  const options = JSON.parse(item.options_json) as string[]
  const shuffle = kind === 'order' || kind === 'choose'
  return {
    position: item.position,
    itemId: item.item_id,
    prompt: item.prompt,
    kind,
    options: shuffle ? displayOptions(options, seed) : options,
  }
}

function storedItem(item: ItemRow) {
  return {
    options: JSON.parse(item.options_json) as string[],
    answer: item.answer,
    aliases: JSON.parse(item.aliases_json) as string[],
  }
}

function evidenceOf(item: ItemRow): EvidenceRef[] {
  return JSON.parse(item.evidence_json) as EvidenceRef[]
}

function parseAnswer(kind: Kind, answer: unknown): string | string[] {
  if (kind === 'order') {
    if (!Array.isArray(answer) || answer.some((part) => typeof part !== 'string') || answer.length === 0) {
      throw new ApiError(400, 'invalid_answer', 'Send the lines in order.')
    }
    return answer as string[]
  }
  if (typeof answer !== 'string' || answer.trim() === '') throw new ApiError(400, 'invalid_answer', 'Send an answer.')
  return answer
}

function optionalTime(value: unknown) {
  if (value === undefined || value === null || value === '') return null
  if (typeof value !== 'string' || Number.isNaN(Date.parse(value))) {
    throw new ApiError(400, 'invalid_deadline', 'Send a deadline as a UTC timestamp.')
  }
  return new Date(value).toISOString()
}

function clampInt(value: unknown, fallback: number, min: number, max: number) {
  if (value === undefined || value === null || value === '') return fallback
  const parsed = typeof value === 'number' ? value : Number.NaN
  if (!Number.isInteger(parsed)) throw new ApiError(400, 'invalid_number', 'Send a whole number.')
  return Math.min(max, Math.max(min, parsed))
}

export type { CatalogueGame, LiveGame }
