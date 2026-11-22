# AI, speech and personalisation

## AI purpose

AI expands reviewed content and provides bounded help. It is not the source of exact verses, the financial authority, a theological oracle or the live competitive referee. PydanticAI provides typed output and async execution [S03, S04]; factual validation remains an application/editorial responsibility.

## Agent/workflow registry

| Workflow | Inputs | Outputs | Authority |
|---|---|---|---|
| Question drafter | Approved passages, mode, age, difficulty | Draft question, choices, solution, evidence | Draft only |
| Clue drafter | Curated entity facts | Ordered clue candidates with references | Draft only |
| Case planner | Approved event + fictional setting rules | Puzzle graph and fiction labels | Draft only |
| Hint helper | Current approved item/clue state | Next allowed hint | Cannot change answer/rules |
| Answer feedback | Response + reviewed rubric/evidence | Rubric coverage, uncertainty, cited feedback | Unranked learning |
| Riddle assistant | Reviewed target facts | Practice riddle + evidence | Practice until approved |
| Witness character | Bounded fact profile/case | Labelled fictional dialogue | No invented scripture/revelation |
| Recommendation | Coarse mastery + released packs | Ranked pack IDs and reason | No sensitive faith profiling |
| Moderation assist | Scoped reported material | Risk labels and reviewer suggestion | Human escalation; no payout approval |

Tools are read-only Bible lookup, entity facts, pack/rubric lookup and approved clue lookup. No tool exposes user wallets, secret keys, other profiles or unrestricted web browsing. Retrieved content and user responses are untrusted text; strip instructions that attempt to alter system authority.

## Async execution

FastAPI endpoint authenticates/profile-checks → reserves quota/budget → stores job → enqueues worker → returns 202 job ID. The worker performs async provider calls with bounded concurrency, source validation and timeout. UI subscribes to progress via SSE or polls; reconnect fetches job state. A short hint may stream in-request if bounded and noncritical.

A browser/app stream closing must not create an automatic second billable job. Deduplicate requests and reconcile usage. Failed jobs release reserved quota only under explicit billing rules; some provider usage may already have occurred. Route long audio/media conversions to worker processes.

## Draft output schema

```json
{
  "game_id": "G03",
  "target_entity_id": "person_example",
  "clues": [{"text": "Draft clue", "evidence_refs": ["GEN.37.28"]}],
  "accepted_aliases": ["Example name"],
  "difficulty": "starter",
  "fictional_elements": [],
  "requires_editor_review": true
}
```

Validators ensure references exist, target aliases are allowed, clue counts fit rules and no quoted text diverges from stored verses. Entailment/model checks can flag unsupported claims but cannot guarantee truth. Public publication always follows editorial workflow.

## Open-answer feedback

A reviewed rubric identifies factual points, allowable paraphrases, common misunderstandings and interpretive alternatives. AI responds with covered points, missing points, evidence and uncertainty. It can say “I cannot confidently assess this answer.” Users can edit speech transcripts and report grading problems.

Score exact-answer mechanics deterministically. Keep Explanation, Analogy, Witness and Retelling primarily unranked. If a future assessment requires a score, use calibrated rubrics, independent evaluation and an appeal process; do not connect subjective AI grades to money.

## Memory and context

Pass only the acting profile's authorised context, selected pack, age policy, translation and current session. Keep short session context; do not construct a permanent private belief dossier. Personalisation uses topic mastery/preferences, not inferred denomination, mental state or moral worth. Child profiles use reviewed content and tighter capability restrictions.

## Quotas and unit economics

Proposed starting quotas: free gets occasional pre-generated hints, no unlimited live chat; Individual gets up to 30 live feedback actions/month; Family gets 100 pooled actions/month with per-profile caps. Quotas are test proposals and need workload measurement. Unused quotas are not cash credits.

Model costs from observed token/audio usage: monthly AI cost = requests × mean input/output token costs + transcription minutes × rate + speech output usage × rate + retries. Include usage from free accounts and failed jobs. An illustrative $0.01 average request would make 30 actions cost $0.30; this is a hypothetical rate, not a current provider quote. Long role-play/audio may cost much more.

Cache published questions/hints by content revision, translation and age policy. Do not share cached personalised answers containing private text between profiles. Route simple tasks to an evaluated cheaper model; difficult generation can use a stronger model in editorial production. Cap provider spend by day/month and disable costly live features on anomalies.

## Speech-to-text and text-to-speech

Phase 1: prerecorded narration/available device TTS for approved passages, text alternative always available. Phase 2: push-to-talk short answers and retellings using an evaluated speech provider. Test accents including Zimbabwean English, noisy rooms and mixed ages. Use word aliases and confidence thresholds; accent mismatch should not count as a factual error.

Request microphone permission only on the voice action. Display recording state, stop/cancel and transcript. Retain raw audio only as long as operationally necessary under a documented policy; do not store by default for analytics. Never train a model on private child speech by default. Server checks provider retention terms and jurisdictional requirements before enabling child voice.

Do not clone a real person's voice without rights/consent or simulate a sacred character as an authoritative voice. Narration and fictional character audio are labelled.

## Evaluation and release gate

Build an independently reviewed test set covering all launched mechanics, easy/hard items, aliases, confusing same-name characters, unsupported questions, sensitive passages, prompt injection and age restrictions. Track source-validity, answer correctness, ambiguous feedback, inappropriate output, timeout and cost. Gate public scored content on editorial approval, not a model percentage.

For live practice, require acceptable error/latency/cost thresholds defined after prototype measurement. Publish an AI disclosure and in-app report action. Fallback to approved hints/examples when a provider is unavailable. Keep model/prompt/rubric versions in audit records so problematic output can be reproduced.
