# Mobile architecture — Flutter

## Choice and boundaries

Use Flutter/Dart for Android and iOS. Use ordinary Flutter widgets for cards, quizzes, ordering, grouping and simple illustrated hotspots. Add Flame only for continuous-motion 2D scenes that justify a game loop. The same app shell hosts both types. Flutter's casual games resources and Flame's embedded GameWidget support this approach [S01, S02].

Use Riverpod for dependency/state management, go_router for navigation, Drift/SQLite for local persistence, Dio for HTTP and secure platform storage for refresh credentials. Select pinned compatible versions at implementation; this plan does not assume a specific current package release. Platform purchase handling can use RevenueCat's Flutter SDK [S06] while financial authority stays on the backend.

## Proposed repository tree

```text
apps/mobile/
  lib/
    app/                 # bootstrap, router, theme, capability gates
    core/
      network/           # API client, websocket transport, errors
      storage/           # SQLite, secure credentials, pack files
      sync/              # outbox, merge policies, retry
      accessibility/     # focus helpers, alternate puzzle controls
      telemetry/         # minimised event adapter
    design_system/       # shared tokens/components
    features/
      onboarding/
      profiles/
      home/
      game_library/
      scripture/         # reader, search, evidence sheet
      gameplay/
        domain/          # session, rules, answer, score types
        application/     # start/pause/resume/submit/evidence
        data/            # pack/session repositories
        presentation/    # common shell + engine registry
        engines/
          answer/
          clues/
          ordering/
          grouping/
          evidence/
          playlist/
          grid/
          word/
          scene/
          journey/
          conversation/
          party/
          drawing/
          map/
          authoring/
          live_rounds/
      progress/
      downloads/
      together/
      rooms/
      family/
      billing/
      safety/
      creator/           # later; role-gated
      gifting/           # later; market-gated
    generated/           # API/schema generated types
  assets/                # starter packs, licensed fonts, base illustrations
  test/                  # state/reducer/content checks
  integration_test/      # important device journeys
  android/
  ios/
packages/
  content_schema/        # JSON Schema + fixtures used across app/backend
  game_rules/            # language-neutral rule specification and vectors
apps/admin/              # web content/operations console, separate access
services/api/
services/worker/
infra/
docs/
```

Inside each substantial feature use domain/application/data/presentation. Small features may combine files until complexity justifies the hierarchy. Business rules cannot import widget code. Feature repositories expose explicit data contracts; avoid one huge global mutable GameState.

## Runtime interfaces

GameDefinition describes supported mechanics, age settings, player count, offline capability and renderer version. GamePack carries validated data. SessionController coordinates progress and evidence. EngineAdapter converts game-specific events into typed answers and local practice feedback. A live room uses server responses as authority.

A proposed Dart contract:

```dart
abstract interface class GameEngineAdapter {
  String get mechanic;
  GameState initialState(GamePack pack, SessionRules rules);
  GameState reduce(GameState state, GameAction action);
  AnswerPayload? buildSubmission(GameState state);
}
```

The catalogue uses names such as `live-rounds`; map these stable keys explicitly to Dart class names. A playlist references other released engines, never recursively loads arbitrary game code. Shared rules have versioned golden vectors so client practice feedback and backend scoring agree.

## State lifetimes

Application state: selected profile, capabilities, network status and navigation. Feature state: game filters, room roster, downloads. Session state: pack revision, current round, entered answer, timer snapshot, clues/inventory. Persist solo session checkpoints on meaningful actions and app lifecycle transitions, not every animation frame.

A room's countdown derives from server deadline plus measured clock offset. UI frames never determine competitive elapsed time. App backgrounding cannot create extra time; missed rounds follow room rules. On restart, reconcile active server session before allowing another submission.

## Offline-first storage

SQLite tables store canonical verses, downloaded pack manifests, session checkpoints, practice answers, progress summaries and an outbox. Large art/audio live in versioned files with hash-verified manifests. Starter content is bundled; premium offline packs have a signed bounded entitlement grant.

Practice answer event includes UUID, profile/device ID, local sequence, pack revision and occurred-at time. Sync uses event IDs for idempotency; client clocks do not control payouts/ranked scores. Preserve attempts as events, derive mastery from the merged event set and prevent duplicated XP. Favourites use explicit timestamped add/remove operations; settings resolve per-field with server revision or deliberate last-write policy.

Offline practice is not a secure ranked environment: answer keys can be inspected. Label local achievements accordingly. Live competitive packs withhold answer keys until reveal. Async duels receive questions online and server-verify answers; repeated exposure still permits lookup, so these are friendly challenges rather than anti-cheat-certified exams.

## Download and update protocol

Fetch manifest → verify signature/revision/minimum renderer version → download to temp path → verify size/hash → import content transactionally → switch active revision → clean obsolete bytes later. Interrupted downloads resume when supported. Keep an in-progress case on its original revision unless withdrawn for safety/accuracy; migrate only via an explicit graph migration.

Download screen shows Wi-Fi preference, storage size and delete controls. Media packs may contain lower-resolution variants for low-end devices. No runtime code execution, arbitrary URLs, dynamic Dart snippets or unreviewed creator scripts.

## Identity and purchases

Guest UUID can migrate to an adult account with explicit merge rules. Parent/child profiles do not share server authorization scopes merely because they use one phone. RevenueCat app user IDs map to stable account identities; handle login/logout and restore carefully to avoid assigning one purchaser's entitlement to the next family on a shared device.

Credentials and entitlement snapshots are separate. UI unlocks cannot authorise payouts. Purchases show local store prices. Provider secrets never enter the app. Optional notifications use the minimal profile linkage needed and never embed child answers or earnings details on lock screens.

## Performance targets to test

Design targets, not established measurements: starter session ready in under 2 seconds on representative mid-range devices; responsive 60fps simple boards; graceful lower frame rates in heavier scenes; compact starter install with optional media downloads. Measure cold start, memory, frame drops and download size on actual devices before setting marketing claims.

## Build approach

Start with answer/clues/ordering/evidence/playlist engines and a shared evidence reader. Add grouping and private challenges at P1. Build reusable UI and scene graph tools before producing many detective cases. Generate API clients from OpenAPI, with compatibility tests for existing published packs. Store schema versions in both manifests and submissions.
