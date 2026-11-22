# UI screens and complete journeys

## Screen inventory

The route paths are proposed internal navigation paths. Sensitive destinations are capability-gated, not merely hidden in the UI.

| ID | Screen / route | Main content and actions | Required states |
|---|---|---|---|
| U01 | Welcome `/welcome` | Promise, sample challenge, Play now, parent/account entry | Fresh install, returning guest |
| U02 | Profile choice `/profiles` | Adult self profile, parent-managed family profile | Parent authentication, existing profile |
| U03 | Setup `/setup` | Age band, language, experience, interests; skip where possible | Local-only guest, online account |
| U04 | Home `/home` | Daily Five, resume, suggested modes, private invites | Loading, offline, first use, completed daily |
| U05 | Play library `/play` | Search, category chips, favourites, released games | No results, unavailable pack, downloaded |
| U06 | Game detail `/play/:game` | Preview, how-to, pack selection, difficulty, start | Free starter, premium pack, download required |
| U07 | Session setup `/sessions/new` | Translation, timer, hint policy, difficulty | Safe child defaults, live rules fixed |
| U08 | Gameplay `/sessions/:id` | Game-specific board, progress, pause/hint | Correct, incorrect, timeout, interrupted |
| U09 | Evidence sheet | Exact passage, highlighted span, explanation, save/report | Multiple sources, long passage, revised item |
| U10 | Results `/sessions/:id/results` | Accuracy, learned passages, review, next game | Practice/live distinctions, provisional result |
| U11 | Journey `/journey` | Book/story map, case nodes, resume/download | Locked pack, completed, offline route |
| U12 | Case detail `/cases/:id` | Synopsis, age note, duration, download/start | Incomplete download, revised case |
| U13 | Investigation `/cases/:id/play` | Scene, hotspot list, notebook, evidence, deduction | Inventory, clue found, hint, solved |
| U14 | Bible reader `/bible/:book/:chapter` | Read/search, evidence-linked passage, save verse | Offline, translation unavailable |
| U15 | Together `/together` | Family circle, private challenges, join/host room | No circle, restricted child, expired invite |
| U16 | Create challenge `/challenges/new` | Released mode/pack, rules, expiry, invite | Recipient permission, invite limit |
| U17 | Challenge detail `/challenges/:id` | Start, status, private results/rematch | Pending, submitted, expired, withdrawn |
| U18 | Join room `/rooms/join` | PIN entry, nickname/profile, room rules | Invalid/full/closed/blocked room |
| U19 | Lobby `/rooms/:id/lobby` | Roster, ready state, accessibility rules | Reconnect, host absent, capacity reached |
| U20 | Live round `/rooms/:id/play` | Prompt, server timer, answer controls | Waiting/locked/reveal/disconnected |
| U21 | Host controls `/host/:room` | Admit/remove, start/pause, rules, pack | Host transfer, appeals, end session |
| U22 | Family dashboard `/family` | Profiles, goals, private play, controls | Parent gate, consent, child switching |
| U23 | Me `/me` | Mastery, saved verses, achievements, settings | Guest save prompt, no activity |
| U24 | Downloads `/downloads` | Size, revision, progress, delete/update | Paused, low space, corrupt pack |
| U25 | Settings `/settings` | Audio, motion, text, privacy, notifications | Permission denied, OS settings link |
| U26 | Premium `/premium` | Benefits, local prices, duration, terms, restore | Loading prices, unavailable store, owned plan |
| U27 | Billing `/billing` | Plan status, renewal, manage/restore | Pending, grace, expired, refund |
| U28 | Safety/report sheet | Reason, item/room reference, submit/block | Offline queued report, receipt ID |
| U29 | Creator Studio `/creator` | Drafts, evidence, preview, review queue | Adult/contract access, rejected/revision |
| U30 | Creator statement `/creator/earnings` | Pending/available USD, statements, deductions | Not launched, country unavailable, hold |
| U31 | Diamond purchase `/gifts/diamonds` | Local-priced packs, balance, terms | Adult approved market only; pending purchase |
| U32 | Gift sheet | Eligible creator, gift, exact diamond cost, confirm | Insufficient balance, daily cap, failure |
| U33 | Payout `/creator/payouts` | Verified method, available USD, net estimate | KYC needed, threshold, queued, paid/failed |
| U34 | Account/privacy `/account` | Sessions, export, delete, support | Reauthentication, deletion grace, legal retention |
| U35 | Notifications `/notifications` | Private invites, new pack, moderation updates | Opt-in preferences, empty state |
| U36 | Group admin `/groups/:id` | Roles, members, content, billing, assignments | Invite expiry, membership scope |

U29–U33 are later destinations. They are absent from launch navigation until operationally ready. All fifty games map to U06–U10 or U12–U13 with engine-specific boards, not fifty separate navigation shells.

## Journey A — new adult guest to first successful game

1. Welcome offers one-tap Play now; no payment or account wall.
2. Choose an adult local profile and optionally interests/experience. Do not collect unnecessary birth dates.
3. Start a downloaded sample Who Am I? session; one contextual instruction explains clue reveal.
4. Submit a guess; incorrect answer offers another clue without shaming language.
5. On completion open Evidence. The source verse is distinct from the explanation.
6. Results show a learned fact and two next actions: another short game or Home.
7. Offer account creation only to save cross-device progress or join private play. Guest can decline.

If the network fails, the sample still works. Guests retain local progress until deleting app data; explain that limitation before promising cloud recovery.

## Journey B — parent and child

Adult creates/authenticates parent account → receives appropriate notice/consent flow → creates child nickname and age band → selects curated content and private sharing → child plays locally → parent sees coarse learning summaries. Each child session uses the child profile; parent purchases never change child ranked difficulty. Exit child mode requires parent authentication. Children cannot see Diamond purchases, earnings or adult public discovery.

Switching profiles preserves active sessions separately. Export/deletion covers each child profile. Organisation membership does not silently grant a teacher access to family data.

## Journey C — game selection and play

Play → category/search → game detail → pack → settings → download if needed → start. A one-screen how-to shows a real interaction. Difficulty, translation and timer are displayed before Start. A disabled mode says why, without showing an unusable Start button.

Pause works in solo modes and stores the current pack revision. In live rounds it opens an unobtrusive settings sheet without pausing the room clock. Leave confirmation explains whether the session can resume. Untimed practice should not show threatening countdowns.

Correct/incorrect states wait for a user action before moving on in learning mode. Evidence can be read at any pace. Competitive rounds reveal evidence only after the room locks answers.

## Journey D — investigation

Journey → case detail → download art/audio → scene → inspect hotspot → notebook clue → passage → evidence board → conclusion. Fictional scenery has an unobtrusive label. The final explanation separates source-backed event facts from invented puzzle devices. Accessible object-list mode provides equivalent clues without requiring spatial tapping.

A stuck player gets progressive hints: inspect a relevant object; narrow the passage; explain the inference. Paid hints never affect competitive cases; launch cases are solo. Resume restores inventory and graph position from the same case revision.

## Journey E — asynchronous friend challenge

Together → choose released pack → set shared rules → create expiring invite → share through OS share sheet → recipient confirms profile/room privacy → both play → server verifies results → private comparison → rematch. A child shares only through a parent-approved circle.

Invites expose no email/phone number and have scoped tokens. One challenge revision is immutable. If a question is withdrawn, both scores are adjusted consistently or the challenge is cancelled with an explanation. Expired invites offer a fresh challenge rather than a broken screen.

## Journey F — hosted live quiz

Host selects approved pack/capacity/rules → creates lobby → shares PIN → players join and accept rules → host admits/starts → server opens rounds → players submit → server locks → answer/evidence reveal → next round → summary/appeals → host closes room.

Player nicknames are filtered; host can remove a disruptive participant. Child-family rooms use preset reactions and private standings. The host display may be a web dashboard on a projector, while players use the same mobile app. A web player client is a later accessibility/distribution option, not an MVP dependency.

## Journey G — premium purchase and cancellation

A user discovers a premium pack after trying free content → benefit sheet → local store offerings → explicit plan selection → store confirmation → verified entitlement → continue game. Include Restore, terms and privacy. Show the actual annual total, not only an attractive monthly equivalent.

Cancelled auto-renewal retains access until expiry. Pending purchase shows waiting state without retry charges. Refund/revocation updates online access; offline licence policy is disclosed and bounded. Billing screen gives the relevant store management action. Marketing consent is not required to cancel.

## Journey H — creator authoring and earnings

Eligible adult opens Studio → accepts creator contract → draft target/game → add evidence → AI-assisted checks → preview → submit → editorial review → revise/approve → publish version → view attribution and statements. Only released native mechanics are allowed.

Earnings separates estimated pending, held, available and paid USD. A payout displays gross amount, fee/FX estimate, destination and net amount before confirmation. Failed payouts remain traceable and cannot be duplicated by repeated taps.

## Journey I — conditional gifting

Adult eligible user opens a creator's approved pack/profile → Support creator → sees gift and diamond cost → if needed purchases a store-priced pack → backend verifies credit → confirm gift → server debits once → creator pending earnings entry → receipt. No gift can buy an answer, improve score, create access to a child, or activate a private unmoderated conversation.

A child profile never enters this journey. A creator cannot gift themselves. If settlement is unavailable in a country, the gift action is disabled before purchase, not after the user has loaded currency.

## Error and recovery principles

| Condition | User experience | Recovery |
|---|---|---|
| No network | Downloaded games stay visible; live/AI states explain connectivity | Resume when connected; typed/offline alternative |
| Pack missing/corrupt | “This pack needs to download again” | Checksum repair; never half-render questions |
| AI timeout | “Feedback is taking longer” | Reviewed fallback or later feedback; no lost answer |
| Room reconnect | “Reconnecting—your submitted answer is saved” | Snapshot + event replay; rules determine missed round |
| Purchase pending | “Waiting for the store to confirm” | Refresh receipt; do not duplicate purchase |
| Content correction | Explain adjusted question/result | Versioned replacement and symmetric score adjustment |
| Low storage | Show exact download size and selected deletions | Keep starter pack; resume download |
| Account conflict | Explain which profile owns subscription/progress | Explicit merge/support, never silent overwrite |
| Report sent offline | Local receipt says queued, not delivered | Submit after reconnect; local cancel option |

## Screen acceptance

Every screen supports empty/loading/error/offline/restricted states as applicable. Back navigation preserves work. Screen-reader traversal follows visible order. Purchases cannot be triggered from an accidental game tap. Long names, large text and small screens do not overlap controls. UI concepts show the visual direction; these acceptance conditions define completion.
