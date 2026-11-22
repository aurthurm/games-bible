---
name: Sanctuary Editorial & Play
colors:
  surface: '#fdf8ff'
  surface-dim: '#ddd6f1'
  surface-bright: '#fdf8ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f7f1ff'
  surface-container: '#f1ebff'
  surface-container-high: '#ebe5ff'
  surface-container-highest: '#e6dffa'
  on-surface: '#1c192c'
  on-surface-variant: '#3f4946'
  inverse-surface: '#312e42'
  inverse-on-surface: '#f4eeff'
  outline: '#6f7976'
  outline-variant: '#bfc9c5'
  surface-tint: '#22695f'
  primary: '#00453d'
  on-primary: '#ffffff'
  primary-container: '#135e54'
  on-primary-container: '#91d5c8'
  inverse-primary: '#90d3c6'
  secondary: '#7f5700'
  on-secondary: '#ffffff'
  secondary-container: '#fdba45'
  on-secondary-container: '#6f4b00'
  tertiary: '#00462b'
  on-tertiary: '#ffffff'
  tertiary-container: '#00603c'
  on-tertiary-container: '#85d9aa'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#abf0e2'
  primary-fixed-dim: '#90d3c6'
  on-primary-fixed: '#00201c'
  on-primary-fixed-variant: '#005047'
  secondary-fixed: '#ffdeae'
  secondary-fixed-dim: '#fdba45'
  on-secondary-fixed: '#281900'
  on-secondary-fixed-variant: '#604100'
  tertiary-fixed: '#a0f4c3'
  tertiary-fixed-dim: '#84d8a9'
  on-tertiary-fixed: '#002112'
  on-tertiary-fixed-variant: '#005233'
  background: '#fdf8ff'
  on-background: '#1c192c'
  surface-variant: '#e6dffa'
typography:
  display-lg:
    fontFamily: Newsreader
    fontSize: 40px
    fontWeight: '500'
    lineHeight: 48px
    letterSpacing: -0.02em
  display-lg-mobile:
    fontFamily: Newsreader
    fontSize: 32px
    fontWeight: '500'
    lineHeight: 38px
    letterSpacing: -0.015em
  headline-lg:
    fontFamily: Newsreader
    fontSize: 28px
    fontWeight: '500'
    lineHeight: 36px
    letterSpacing: -0.01em
  headline-md:
    fontFamily: Newsreader
    fontSize: 22px
    fontWeight: '500'
    lineHeight: 30px
    letterSpacing: 0em
  scripture-quote:
    fontFamily: Newsreader
    fontSize: 20px
    fontWeight: '400'
    lineHeight: 32px
    letterSpacing: 0.01em
  scripture-quote-mobile:
    fontFamily: Newsreader
    fontSize: 18px
    fontWeight: '400'
    lineHeight: 28px
    letterSpacing: 0.01em
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 26px
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 22px
  body-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 18px
  label-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 15px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: 0.01em
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 13px
    fontWeight: '600'
    lineHeight: 18px
    letterSpacing: 0.02em
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 11px
    fontWeight: '700'
    lineHeight: 14px
    letterSpacing: 0.06em
  tile-text:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '700'
    lineHeight: 20px
    letterSpacing: 0.01em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-tablet: 1.5rem
  margin: 1.25rem
  margin-tablet: 2rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2.25rem
---

## Brand & Style

This design system establishes a refined literary atmosphere fused with delightful, tactile gameplay. It bridges the intellectual gravity of an illuminated ancient manuscript with the responsive feedback of modern premium mobile interfaces. Tailored for both discerning adult scripture scholars and inquisitive multigenerational families, the aesthetic balances quiet reverence with the curiosity of archival investigation.

The interface draws from an **Editorial Tactile** aesthetic:
- **Manuscript Warmth:** Rejects cold tech whites in favor of papyrus and vellum cream surfaces that reduce eye strain during prolonged reading.
- **Literary Restraint:** Pairs dignified serif proportions with crisp, structural UI microcopy to present sacred texts as enduring, living literature rather than mere gamified trivia.
- **Subtle Physicality:** Employs soft dimensional layering, subtle borders, and intentional tap compressions that feel like interacting with archival cards, linen tokens, and gilded bookmarks.

## Colors

The palette grounds the product in historical ink, parchment, and natural dyes:

- **Surface & Canvas:**
  - Base Canvas: `#F8F5EE` (Warm Papyrus)
  - Elevated Surface: `#FFFFFF` (Pristine Card Stock)
  - Recessed/Secondary Surface: `#FAF7F0` (Milled Parchment)
  - Hairline Rule & Stroke: `#E2DDD4` (Weathered Linen)
- **Ink & Typography:**
  - Deep Ink: `#1E1B2E` (Midnight Plum Slate) for primary headers, scripture quotes, and high-emphasis body text.
  - Scribe Muted: `#5C5870` (Dusted Slate) for verse metadata, context notes, and unselected states.
- **Accents:**
  - Primary Sanctuary Spruce: `#135E54` provides an authoritative, grounding tone for primary actions, current progression paths, and focal landmarks. Toned states include `#0D453E` (pressed) and `#E4F1EC` (container highlight).
  - Sunlight Amber: `#D99B26` and vibrant `#E5A93B` represent discovery, hints, XP gems, and illuminated capitals. Paired with soft `#FDF5E6` for badges.
- **Feedback Semantics:**
  - Laurel Emerald: `#1A734C` (fill: `#E7F6EE`) indicates verified verses, matched root words, and puzzle completion.
  - Terracotta Pomegranate: `#B83D48` (fill: `#FCECEE`) signals mismatched clues, challenge timers, and critical reminders without clinical harshness.

## Typography

The typography leverages an intentional dual-voice hierarchy:
- **Literary Voice (Newsreader):** Used for scripture passages, contemplative quotes, historical reflections, chapter headers, and modal proclamations. Its variable optical sizing mimics letterpress ink-spread, delivering dignified rhythm and immersion.
- **Architectural UI Voice (Plus Jakarta Sans):** Used for mechanics, verse reference badges (e.g., `PSALMS 23:1-3`), game tiles, timers, clues, and bottom navigation. Provides immediate legibility on high-density displays and retains structural clarity at tiny badge sizes.
- **Italic Treatment:** Editorial citations and contextual Greek/Hebrew root translations rely on *Newsreader Italic* to echo academic footnotes.

## Layout & Spacing

The layout is built for hand-held, distraction-free reading and rapid thumb-driven game mechanics:

- **Mobile Viewport Foundation:** Fixed 4-column layout on standard phones with a consistent `1.25rem` screen margin. Tap targets maintain a strict minimum dimension of `48px × 48px` with clear thumb-reach zones in the bottom half of the canvas.
- **Reading Chamber Constraints:** Longform scripture narratives and study commentary clamp to a maximum content width of `640px` centered on larger devices or tablets, preventing unreadable line measures.
- **Rhythm & Cadence:**
  - Use `space-xs` (4px) and `space-sm` (8px) for tightly coupled metadata pairs (e.g., reference icon next to verse badge).
  - Use `space-md` (16px) for interior card padding, stack gaps between draggable puzzle tiles, and clue list separators.
  - Use `space-lg` (24px) for section breaks and transition zones between narrative card and puzzle matrix.
  - Use `space-xl` (36px) for major thematic transitions and screen-to-screen pagination anchors.

## Elevation & Depth

Visual depth combines warm tonal stratification with warm-tinted parchment cast shadows:

- **Border Hierarchy:** Every card and floating component is bounded by a hairline stroke (`1px solid #E2DDD4`), maintaining structural poise even against matching cream backgrounds.
- **Level 0 (Flat Surface):** Canvas background `#F8F5EE`, recessed clue wells `#FAF7F0` with a sunken `inset 0 1px 3px rgba(30, 27, 46, 0.05)`.
- **Level 1 (Scripture & Quest Cards):** Pure surface `#FFFFFF`, surrounded by `border: 1px solid #E2DDD4` and a diffused warm shadow: `0 3px 12px -2px rgba(30, 27, 46, 0.06), 0 1px 3px 0 rgba(30, 27, 46, 0.04)`.
- **Level 2 (Interactive Word Tiles & Popovers):** Active draggable tiles and clue hint popovers feature an amber-ink cast shadow: `0 8px 24px -4px rgba(30, 27, 46, 0.10), 0 2px 6px -1px rgba(19, 94, 84, 0.06)`.
- **Level 3 (Modal Drawers & Citations):** Sliding bottom sheets and evidence drawers utilize `0 20px 40px -8px rgba(30, 27, 46, 0.22)` backed by an ambient backdrop tint of `rgba(30, 27, 46, 0.45)` with a `4px` blur.

## Shapes

The geometric identity balances comfortable ergonomics with gentle curvature:

- **Cards & Primary Modules:** Uniform `1.125rem` (18px) corner radius, softening the presentation of ancient texts while maintaining structured alignment.
- **Interactive Word Tiles:** `0.625rem` (10px) radius, providing distinct corner clarity when assembled in horizontal crossword or verse-building arrays.
- **Tags, Pills, and Badges:** Fully rounded capsule/pill silhouettes (`9999px`) to create clear semantic contrast against rectangular cards.
- **Modal Drawers:** Top corners curved at `1.5rem` (24px) with a centered capsule pill drag handle (`36px × 4px`, color `#E2DDD4`).

## Components

### Buttons & Action Tiles
- **Primary CTA:** Spruce background (`#135E54`), crisp white text, `48px` minimum height, `12px` border radius. Active state deepens to `#0D453E` with a subtle scale transform (`transform: scale(0.98)`).
- **Secondary Discovery Action:** Honey Gold tinted background (`#FDF5E6`), deep amber label (`#D99B26`), `1px solid rgba(217, 155, 38, 0.3)`.
- **Ghost/Tertiary:** Pure parchment touch target with muted ink label (`#5C5870`) and no border, shifting to slate tint on tap.

### Scripture Presentation Cards
- Enclosed in an 18px rounded white card with `#E2DDD4` border.
- Features an illuminated verse header: reference pill badge (e.g., `HEBREWS 11:1`) in `#E4F1EC` container with Spruce `#135E54` caps typography.
- Body displays `scripture-quote` style in `#1E1B2E`. Key highlighted context terms carry a subtle parchment highlight (`background: #FDF5E6; border-bottom: 2px solid #D99B26`).

### Word Puzzle & Drag-and-Drop Tiles
- Sized for single-finger articulation (min `44px` height, flexible width with `14px` horizontal padding).
- Cream surface (`#FAF7F0`) with a solid `1px solid #E2DDD4` stroke and a crisp base extrusion shadow (`box-shadow: 0 3px 0 #D5CFC3`).
- **Tile Lift/Drag State:** Elevates to Level 2 elevation, turns `#FFFFFF` with primary border `#135E54`, slightly enlarged (`scale(1.04)`).
- **Correct Drop:** Flashes Laurel Emerald (`#E7F6EE`), border `#1A734C`, text `#1A734C`.
- **Incorrect Drop:** Terracotta vibration with soft red background (`#FCECEE`), border `#B83D48`.

### Clue Progression Accordion & Mystery Silhouettes
- Collapsed items feature subtle numbered indices (`01`, `02`) in muted slate with a mystery card silhouette (frosted parchment fill with dotted outline).
- Solved clues reveal the gold illuminated icon with a completed scripture citation link.

### Evidence Citation Drawers & Hotspot Overlays
- **Hotspot Markers:** Pulsing rings with a Sanctuary Spruce core (`#135E54`) and a concentric expanding sunlight halo (`rgba(229, 169, 59, 0.35)`).
- **Evidence Drawer:** Slips upward from bottom screen edge. Houses historical commentary, original language definitions, and archaeological notes set in Newsreader serif.

### Bottom Navigation
- Fixed frosted parchment bar (`background: rgba(248, 245, 238, 0.92); backdrop-filter: blur(12px)`) with top divider `#E2DDD4`.
- Navigation items use 24px editorial line icons with 11px uppercase geometric labels. Active state highlighted by a Sanctuary Spruce indicator pip and bold label.