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

`OPENAI_API_KEY` is read from the environment when a player asks for a check of their own words. Do not put that key in the repository. `OPENAI_MODEL` defaults to `gpt-4.1-mini`. The check may only mark verse ids the pack already stored. If the key is missing, the reply says the words are not graded.

## What a room is

One process serves every tenant.

- **Global** is the shared tenant. Every new player joins it. A global room is still private: someone needs the code. There is no public matchmaking and no hidden bot.
- An **organization** (a church or a group) has its own invite code, members, and rooms. A player who is not a member cannot see that organization's rooms, even with a room id from another group. The same room code can exist in two organizations.
- The host picks a live game, a cap from 2 to 20, and up to 10 questions. Everyone in the room gets the same questions in the same order. The answer key stays on the server.
- A player submits with a request id. The same id and the same answer return the original result. The same id with a different answer is rejected. A second guess on the same question does not change the score.
- Other players learn that someone answered. They do not learn whether it was correct until every joined player has answered, or the host reveals. The reveal sends the reference and the verse id. It does not send the verse text. The phone already has the text.
- A correct answer is 100 room points. A miss is 0. These points are not practice XP and they are not a prize.
- Reconnect with the same player token. `GET /v1/rooms/:id/events?after=` replays the durable log from the last sequence you saw. The WebSocket at `/v1/live?roomId=&token=` also sends a snapshot.
- Reactions are the prepared words `amen`, `thinking`, and `well-done`. There is no free-text chat.
- The host can lock the room, remove a player, and hand the host role to someone who is still in the room.

Party games that a person in the room has to judge (charades, taboo, draw and guess) stay off this server. The server does not listen.

An async challenge is two players, the same questions, and a private score until both finish or the deadline passes.

## What stays off

Payments, subscriptions, diamonds, gifts, payouts, child profiles, generated scripture, and a public scripture download. Finish the Verse, Who Am I?, Verse Scramble, Find the Evidence, and Daily Bible Five still run on the phone. This server scores the local-round games whose prompts are questions rather than the verse itself.

A second API process would need a shared database and a shared fan-out bus. This build keeps the durable event log in SQLite and fans out to sockets on this process only.
