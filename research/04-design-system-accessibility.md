# Design system, interaction and accessibility

## Visual direction

Warm, illustrated exploration with crisp readable scripture. Use a cream background, dark plum typography, teal primary actions and restrained amber highlights. Design for both adults and families; avoid making the whole app look like a preschool worksheet or a solemn document reader.

| Token | Value | Usage |
|---|---|---|
| background | #F7F4ED | App canvas |
| surface | #FFFFFF | Cards and sheets |
| ink | #29263D | Main text |
| muted | #625F73 | Secondary text |
| primary | #146B60 | Main actions |
| primary-soft | #E4F1EC | Selected options and supportive panels |
| accent | #E0A747 | Decorative highlights, never small body text on white |
| success | #176746 | Correct state, with icon/text |
| error | #B23A48 | Incorrect/error state, with icon/text |
| border | #DDD8E5 | Subtle card boundaries |

These are proposed tokens, not a contrast-certified final palette. Check every foreground/background pairing before implementation. Dark mode needs its own tested palette, not automatic inversion.

## Typography and layout

System sans for navigation; optional licensed serif for verse reading. Base body 16 logical pixels, scripture 18–22, headings 24–32, supporting labels at least 14. Respect device text scaling to 200% in major flows. Line height approximately 1.4–1.6 for passages; avoid justified text.

Spacing scale: 4, 8, 12, 16, 24, 32, 48. Mobile margins 20. Cards radius 18; button radius 14. Primary touch targets at least 48×48 logical pixels. Support 360-width phones and tablet split layouts; keep meaningful content reachable with one hand. Gameplay switches to landscape only when a board benefits, never without preserving state.

## Components

AppHeader; ProfileChip; OfflineBadge; GameCard; PackCard; ScriptureCard; ChoiceTile; WordTile; ClueCard; Timer; RoundProgress; EvidenceSheet; HintSheet; ResultSummary; MasteryBar; RoomPIN; PlayerTile; DownloadRow; PurchaseOption; ReportSheet; ParentGate; CreatorStatement.

Each interactive component specifies default, pressed, disabled, focused, loading and error states. Choice tiles distinguish selected from correct; premature green checks must not leak answers. Result cards show what happened and next action, never only a colour.

## Motion and sound

Use brief feedback and gentle transitions; respect reduced-motion settings. Correct-answer sounds and vibrations are optional. Never autoplay voice at an unexpectedly high volume. Longer celebrations occur after a session, not after every tap. Avoid flashing lights, slot-machine effects and escalating gift animations that obscure play.

## Game accessibility

- Drag/drop always has tap-select/tap-destination alternatives and screen-reader actions.
- Word-search has a selectable word list and an accessible alternative challenge for users unable to navigate a grid.
- Timed modes offer untimed practice. Competitive rooms announce timing rules before entry and can host untimed accessibility sessions.
- Spoken content has captions; voice answers can be typed. Speech recognition displays the transcript for correction in practice mode.
- Scene hotspots have named focusable objects and a scene description. Art never contains the sole answer cue without an equivalent text alternative.
- Matching and grouping use shape/text cues as well as colour.
- Hints and evidence remain accessible with large fonts; scrolling never makes Submit unreachable.
- RTL languages require explicit layout testing when introduced. Exact memorisation stays translation-specific.

## Parent and child visual differences

Same core app shell. Child profile removes purchase, gifting, open social discovery and creator earnings destinations; displays simple tasks, curated content and private family play. Parent gate uses an adult authentication method; a trivial arithmetic puzzle is not sufficient consent or account security.

## Practical art rules

Portraits are illustrative, not claims about a person's actual appearance. Use consistent culturally thoughtful depictions, avoid caricatures and review geography/clothing context. Map positions are approximate and labelled when scholarly evidence is uncertain. Visual storyboards distinguish biblical event facts from fictional investigative scenery.

## Deliverables included

The screen board is a concept sheet showing eleven representative screens. The HTML explorer adds clickable destinations and simulated gameplay/navigation; it is a design aid, not a connected Flutter build. File 03 specifies the additional screens and all operational states. All controls must receive actual implementation and usability testing.

## Usability sessions

Test first with 5–8 people across adults, parents, youth leaders and lower-end Android devices. Ask them to start a game, inspect evidence, download a pack, join a room and find cancellation/privacy controls. Measure completion and confusion; do not ask only whether they like the colours. Run separate child/parent sessions using appropriate consent.
