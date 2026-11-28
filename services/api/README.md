# Bible Games rooms

Private rooms for the games a server can score. This is the official Hono Node scaffold (`npm create hono@latest -- --template nodejs`) with the room rules added on top. The phone app does not call this process. Practice on the phone stays the authority for practice XP.

## Run

From this directory, with Node 24:

```bash
npm install
npm test
npm run dev
```

The server listens on `0.0.0.0:3000`. `GET /health/live` and `GET /health/ready` report process health. The ready check also counts the live games loaded from `apps/mobile/assets/packs`.

`DATA_FILE` chooses the SQLite file. The default is `data/bible-games.sqlite`. Tests use a private memory database. `CONTENT_DIR` chooses the pack directory. `PORT` chooses the port.

`TRUST_PROXY=1` makes the per-IP limit on `POST /v1/players` read the last `X-Forwarded-For` value. Set it only behind a proxy that appends the client address. The database runs in WAL mode with a 5 second busy timeout, and older database files gain the new columns on boot.

`OPENAI_API_KEY` is read from the environment when a player asks for a check of their own words. Do not put that key in the repository. `OPENAI_MODEL` defaults to `gpt-4.1-mini`. The check may only mark verse ids the pack already stored. If the key is missing, the reply says the words are not graded.

## What a room is

One process serves every tenant.

- **Global** is the shared tenant. Every new player joins it. A global room is still private: someone needs the code. There is no public matchmaking and no hidden bot.
- An **organization** (a church or a group) has its own invite code, members, and rooms. A player who is not a member cannot see that organization's rooms, even with a room id from another group. The same room code can exist in two organizations.
- The host picks a live game, a cap from 2 to 20, up to 10 questions, and a round length of 5 to 120 seconds (default 20). Everyone in the room gets the same questions in the same order. The answer key stays on the server.
- A player submits with a request id. The same id and the same answer return the original result. The same id with a different answer is rejected. A second guess on the same question does not change the score.
- Other players learn that someone answered. They do not learn whether it was correct until every joined player has answered, or the host reveals. The reveal sends the reference and the verse id. It does not send the verse text. The phone already has the text.
- Scoring rule 2 (stored on the room as `score_rule`, shown in snapshots as `scoring.rule`): a correct answer is worth 1000 points when the round opens, falling linearly to 500 at the round deadline, by the server's receive time. A miss is 0. Rooms made before the rule existed keep rule 1 (flat 100, no deadline). Challenges stay at a flat 100. These points are not practice XP and they are not a prize.
- Each round has a deadline. When it passes the server reveals the round on its own (a background sweep, and lazily on the next request) and refuses later answers.
- Reconnect with the same player token. `GET /v1/rooms/:id/events?after=` replays the durable log from the last sequence you saw. The WebSocket at `/v1/live?roomId=&token=` also sends a snapshot.
- Reactions are the prepared words `amen`, `thinking`, and `well-done`. There is no free-text chat.
- The host can lock the room, remove a player, and hand the host role to someone who is still in the room. A player who leaves or is removed stops receiving live updates and their socket is closed. If the host leaves, the host role passes to a connected player, else the longest-joined one. A room with no players left is closed. A round reveals as soon as the players still in the room have all answered.

Party games that a person in the room has to judge (charades, taboo, draw and guess) stay off this server. The server does not listen.

A tournament roster is added to its room when the host starts it. The reply carries the room id and `roomCode`, and the room joins like any other. When the room finishes the tournament reports `standings`.

An async challenge is two players, the same questions, and a private score until both finish or the deadline passes.

## What stays off

Payments, subscriptions, diamonds, gifts, payouts, child profiles, generated scripture, and a public scripture download. Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence, and Daily Bible Five still run on the phone. This server scores the local-round games whose prompts are questions rather than the verse itself.

A second API process would need a shared database and a shared fan-out bus. This build keeps the durable event log in SQLite and fans out to sockets on this process only.

## Endpoints

Every `/v1` route except `GET /v1/catalogue` and `POST /v1/players` needs `Authorization: Bearer <token>`. Errors are `{ code, message, requestId, retryable }`.

**Players and groups**

- `POST /v1/players` `{ displayName }` returns `{ playerId, displayName, token, tenants }`. Limited per IP (60 an hour).
- `GET /v1/me`, `GET /v1/catalogue`, `POST /v1/reflect`.
- `POST /v1/tenants` `{ name, slug }` (5 an hour per player), `GET /v1/tenants/:slug`, `POST /v1/tenants/:slug/join` `{ code }`.

**Rooms, challenges, tournaments**

- `POST /v1/tenants/:slug/rooms` `{ gameId, cap?, questionCount?, roundSeconds? }`, `POST /v1/rooms/join` `{ tenantSlug, code }`, `GET /v1/rooms/:id`, `POST /v1/rooms/:id/{ready,lock,start,answers,reveal,next,leave,remove,transfer}`, `GET /v1/rooms/:id/events?after=`, WebSocket `/v1/live?roomId=&token=`.
  A room snapshot adds `scoring { rule, maxPoints }`, `roundSeconds`, `deadlineAt` (null once revealed), and `serverTime`. The `round_opened` event carries `roundSeconds` and `deadlineAt`. New events: `room_closed`.
- `POST /v1/tenants/:slug/challenges`, `POST /v1/challenges/join`, `GET /v1/challenges/:id`, `POST /v1/challenges/:id/{answers,finish}`.
- `POST /v1/tenants/:slug/tournaments` `{ name, gameId }`, `POST /v1/tournaments/join`, `GET /v1/tournaments/:id`, `POST /v1/tournaments/:id/start`. The view has `roomId`, `roomCode`, `tenantSlug`, and `standings` (`[{ rank, playerId, displayName, points }]`, null until finished). Creating challenges and tournaments is limited to 30 an hour per player. Joining a group, room, challenge or tournament shares the 20 a minute join limit.

**Daily puzzle**

- `GET /v1/daily?date=YYYY-MM-DD&tz=IANA&tzOffsetMinutes=` (all optional; `date` defaults to today in `tz`, `tz` to UTC). `tzOffsetMinutes` (whole minutes from UTC, -840 to 840) is an alternative to `tz` for clients that only know their offset; `tz` wins if both are sent, and the reply's `tz` reads like `UTC+02:00` when the offset was used. The same date gives everyone the same puzzle, dealt once and stored. It needs `date` no later than today in `tz` and no more than 30 days ago.
  Returns `{ date, tz, today, five: { steps: [{ position, gameId, itemId, title, engine }] }, connections: { id, title, words (16, shuffled), groupCount, groupSize, maxMistakes }, yours }`. The five steps are Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence and a second Who Am I?, taken from the single-game packs by item id (the phone resolves the item from its own packs). The board has no groups or labels. `yours` is the caller's stored result or null.
- `POST /v1/daily/:date/result?tz=&tzOffsetMinutes=` `{ five: boolean[5], connections: { guesses: string[][] } }`. `five` is what the phone scored per step. `guesses` are the four-word guesses in order, replayed on the server against the stored board (4 mistakes end it; groups are 🟨 🟩 🟦 🟪 in the pack's group order, easiest first).
  Returns `{ date, score, maxScore, five { correct, total, steps }, connections { solved, mistakes, maxMistakes, completed, failed, groups }, grid, duplicate }`. Score is 100 per correct step plus 100 per solved group (max 900). `grid` is a share string of colours only:
  `Bible Games Daily 2026-11-25` / `Five 🟩🟩🟥🟩🟩 4/5` / `Connections 4/4` / one row of four squares per guess. One attempt per player: a repeat returns the stored result with `duplicate: true`.

**Progress, memory and leagues**

- `POST /v1/sync/events` `{ events: [...] }` (1 to 100 events, 60 requests a minute). Each event has a unique `eventId` (8 to 80 letters, digits, `-`, `_`) and an optional `at` (ISO UTC, at most 30 days old and 5 minutes ahead):
  - `{ type: 'xp', amount }` whole number 1 to 500. At most 2000 XP count per UTC day.
  - `{ type: 'play', gameId, itemId?, correct? }`.
  - `{ type: 'streak_day', day: 'YYYY-MM-DD' }`.
  - `{ type: 'memory_review', verseId, rating }` with rating 1 again, 2 hard, 3 good, 4 easy. It updates that player's FSRS state for the verse.
  Returns `{ applied, duplicates, stale, invalid, results: [{ eventId, status, code?, message?, xp? }] }`. A repeated `eventId` is `duplicate` and changes nothing. A bad event is `invalid` and does not stop the others. A review older than the verse's last review is `stale`.
- `GET /v1/me/progress?tz=&tzOffsetMinutes=&limit=` returns `{ week, xp { total, week }, streak { current, best, lastDay }, plays { total, byGame }, memory { tracked, dueCount, due: [{ verseId, dueAt, lastReviewAt, retrievability, stability, difficulty, reps, lapses }] } }`. A streak is alive if the last day is today or yesterday in `tz`, or at `tzOffsetMinutes` from UTC (-840 to 840) when `tz` is not sent. `week` and `xp.week` follow the UTC ISO week, like the leagues, so every member shares one week. `due` is the verses whose due time has passed, oldest first (default 50, max 200).
- `GET /v1/tenants/:slug/league?week=YYYY-Www` ranks the group's members by XP earned in that ISO week (UTC, Monday to Sunday; default the current week). Returns `{ slug, name, week, startsAt, endsAt, entries: [{ rank, playerId, displayName, xp, you }] (top 50, ties share a rank), you: { rank, xp } }`. Members only.

Memory scheduling is FSRS-4.5 with the published default weights, in `src/fsrs.ts` (formulas are in its header comment).
