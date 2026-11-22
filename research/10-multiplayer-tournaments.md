# Multiplayer and tournaments

## Sequence the multiplayer types

| Type | First stage | Player count target to test | Main modes |
|---|---|---:|---|
| Pass-and-play | P1 | 2–8 on one device | Charades, Family, party prompts |
| Async private challenge | P1 | 2 initially | Who Am I?, Finish, Scramble, Connections |
| Private live quiz | P1 | Start with cap 20 | Quiz Battle, Chapter Quiz |
| Cooperative board/case | P2/P3 | 2–6 | Crosswords, Detective, Escape |
| Hosted group tournament | P2 | Capacity proven by tests | Team Relay, Church Tournament |
| Public matchmaking | Conditional later | Depends on concurrency | Reviewed exact-answer engines |

These are engineering test targets, not promised product capacities. Never fill a “human” public lobby with undisclosed bots. AI duel is a separate labelled mode.

## Async challenges

Server creates immutable challenge rules and pack revision. Invite tokens are short-lived, revocable and scoped. Both participants receive equivalent content and accepted-answer rules; order may be shuffled only when scoring equivalence is guaranteed. The challenge declares deadline and allowed attempts.

Online server scoring is authoritative. An async player may look up scripture on another device; position this as friendly competition, not secure examination. Time-based scoring cannot trust device clocks or pauses, so begin with accuracy and clue-use scoring. Result appears after both finish or expiry under disclosed rules. Cancelled/withdrawn items are treated symmetrically.

## Live protocol

Client authenticates → joins room → receives snapshot and sequence → sends ready/action events → server validates membership/rules/deadline → commits event → broadcasts. Each message includes event ID, room ID, server sequence, type and payload. Client actions have request IDs for deduplication.

```json
{
  "type": "round_opened",
  "room_id": "room_example",
  "sequence": 42,
  "payload": {
    "round_id": "round_example",
    "opens_at": "2026-10-08T19:00:00Z",
    "deadline_at": "2026-10-08T19:00:20Z",
    "item_revision": "item_example_r1"
  }
}
```

On reconnect send last acknowledged sequence. Server replays retained events or sends a complete snapshot containing roster, active round, deadlines and submitted-answer acknowledgement. Do not resend hidden solutions during an open round. Presence is transient; membership and submitted answers are durable.

## Scoring

Default family/group mode: 1,000 points for correct, zero incorrect, optional no public podium. Competitive mode may add a disclosed speed bonus up to 200 points, but begin with accuracy-only to reduce network disadvantage. Hints are either uniformly enabled with fixed penalties or uniformly disabled; payment cannot buy competitive hints.

Use server receive time and a documented room timing rule. Any grace window is small, consistent and server-applied, not a client-provided latency claim. Pause transitions are server events; a host cannot change a published rule mid-round. Score computation stores rule version and inputs for appeals.

## Lobby and host

Host picks reviewed pack, player cap, translation, age suitability, scoreboard policy and timer. Lobby displays rules before entry. Host can approve names, remove users, lock entry, pause between rounds and transfer host role to an eligible participant. Host cannot inspect a player's private learning history.

A projector view shows prompt and safe roster/score displays. Player mobile controls are large and simple. Do not assume the host has reliable video streaming equipment; ordinary question/event synchronisation is enough.

## Cooperative state

Scene/board state is versioned. Use server-validated actions such as inspect_hotspot, collect_clue, place_card and request_hint. When two players change the same object, server ordering resolves the result and clients update optimistically only when safe. Role-specific clue visibility is deliberate; an accessible summary prevents one participant becoming indispensable due to disconnect.

Chat starts as preset reactions/actions. Adult private typed chat, if introduced, requires report/block/moderation and scoped retention. Child rooms use constrained communication and an approved adult host; no random adult-child matching.

## Tournament governance

Organisation admins assign host/judge roles. Rules define round format, ties, late arrivals, disconnects, question appeals, disqualifications and cancellation. Ties may share rank or use a predeclared reviewed tie-breaker. Publish certificates and cosmetic rewards; do not silently introduce paid entry for real-value prizes.

Host records manual overrides with reason and audit. A withdrawn question adjusts all affected participants. Lock final standings after an appeal window; corrections become new versions. If a future sponsor wants physical/cash prizes, conduct a separate country/store review and publish rules before offering it.

## Abuse and fairness

Rate-limit joins, guesses and actions. Filter names and user-generated prompts. One active competitive profile session per room; suspicious duplicate-device play triggers review rather than automatic invasive device fingerprinting. Rotation reduces answer memorisation, but the offline Bible makes lookup unavoidable. Do not claim cheat-proof play.

Money is never attached to ranking or victory. Gift pressure, spend-based podiums and team donations during rounds are excluded. Report actions remain reachable without blocking the round.

## Operations and testing

Test 20-player room through multiple API instances, host loss, app backgrounding, duplicate answer sends, event gaps, DB failure and Redis restart. Monitor room creation/join failures, reconnects, late submissions, scoring disputes and fan-out latency. Start public matchmaking only when moderation coverage and measured concurrency support short honest waits; otherwise retain private rooms.
