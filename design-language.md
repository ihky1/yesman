# yesman — Design Language System

The single source of truth for yesman's visuals, motion, and screen layout.
Product rules and the decision engine live in [BRIEF.md](BRIEF.md); do not
duplicate this file there.

---

## 1. Core Philosophy

- **Absolute Darkness:** The canvas is pure black. There is no "dark mode" or
  "light mode"; the app lives in a lightless void.
- **Form Follows Data:** If a pixel emits light, it carries meaning: a
  probability, a semantic state, or a user input. The gold liquid is the only
  ornament, and it always reflects the current state.
- **Silent Authority:** The tone is terminal-like but visually organic.
  Typography and light carry certainty; no emojis, avatars, or chat bubbles.
- **Glass, Not Plastic:** Elements are transparent, refractive glass layers
  illuminated by the state light, never coloured blocks.

---

## 2. The Centerpiece: The Liquid Glass Bulb

The bulb is rendered as gold light, not as an illustration: five slow, blurred
radial blobs plus a field of drifting particles on the black canvas. Together
they read as a thick glass bulb full of liquid light.

- **Idle:** deep saffron and harvest orange, breathing slowly.
- **Asking:** the gold brightens and moves faster, heating toward sunbeam
  yellow; a thin gold arc loops around the submit button.
- **Answer:** the liquid floods with the verdict colour and blooms outward:
  green `#30D158` (yes), red `#FF453A` (no), gold `#FFDD00` (maybe).
- **Oracle:** the light turns pink (`#FF6FB0` → `#FF3D92`, edge `#FFC4E4`).
- **Sub-screens:** the liquid is hidden; the canvas goes pure black and every
  surface is neutral white glass.
- **Focus:** particles drop to 45% opacity while a field is focused and to 70%
  behind an answer.

---

## 3. Color Palette

Colour indicates a state or an answer; the surfaces themselves are monochrome
white glass.

| Role | Value | Usage |
| :--- | :--- | :--- |
| **Canvas** | `#000000` | Every background, no exceptions. |
| **Text Primary** | white 92% | Questions, titles, input text, active rows. |
| **Text Secondary** | white 55% | Situation text, hints, inactive states. |
| **Text Tertiary** | white 32% | Captions, timestamps. |
| **Glass Divider** | white 8% | Row separators, empty bar tracks. |
| **Yes** | `#30D158` | Verdict word, positive bars, light bloom. |
| **No** | `#FF453A` | Verdict word, negative bars, light bloom. |
| **Maybe** | `#FFDD00` | Verdict word, neutral bars, light bloom. |
| **Idle gold** | `#FF7B00` → `#FFEA00` | Bulb light, glass tint, glow (22–65%). |
| **Oracle pink** | `#FF6FB0` / `#FF3D92` | Oracle bulb light and glass tint. |
| **Neutral glass** | white 2.5–18% | Sub-screens and neutral surfaces. |

The gold ramp, in code: harvest orange `#FF7B00`, dark orange `#FF8800`, deep
saffron `#FF9500`, amber glow `#FFA200`, orange `#FFAA00`, amber flame
`#FFB700`, school-bus yellow `#FFC300`, bright amber `#FFD000`, bright gold
`#FFDD00`, sunbeam yellow `#FFEA00`.

---

## 4. The Glass Recipe

UI components (cards, text fields, buttons) do not use flat background colours.
They are built with low-opacity white fills and sharp, high-contrast borders
that simulate edge-lit glass.

| Component State | Fill (White) | Top Highlight | Top Stroke | Bottom Stroke |
| :--- | :--- | :--- | :--- | :--- |
| **Quiet / Background** | 3.0% | 8.0% | 16.0% | 5.0% |
| **Surface / Card** | 4.5% | 12.0% | 22.0% | 6.0% |
| **Button (Default)** | 6.5% | 18.0% | 28.0% | 8.0% |
| **Focused Field** | 7.0% | 16.0% | 28.0% | 8.0% |
| **Active Pill / Tab** | 12.0% | 18.0% | 32.0% | 10.0% |

*Rules for Glass:*

- A radial tint of the current state bleeds from the top edge of the surface.
- Gradients are white-to-clear only; never coloured fills or coloured gradients.
- No drop shadows except the soft state-coloured glow (`orbGlow`) on focused
  fields and primary buttons.

---

## 5. Typography

A tension between airy humanism (SF Pro) and cold, calculated machine logic
(SF Mono).

| Element | Font | Size | Weight | Tracking | Opacity |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Answer Word** | SF Pro | 92pt | Regular | -2 | 100% (colour); maybe 55% |
| **Oracle Phrase** | SF Pro | 46pt | Medium | 0 | 92% White |
| **Situation / Question** | SF Pro | 17pt | Regular | 0 | 92% White |
| **Screen Title** | SF Pro | 28pt | Regular | -0.5 | 92% White |
| **Rows / Menu / Buttons** | SF Pro | 14–15pt | Regular–Medium | 0 | 55–92% White |
| **Probability** | **SF Mono** | 13pt | Regular | 0 | 40% White |
| **Mode Pill** | SF Pro | 13pt | Medium | 0 | 92% / 55% White |
| **Captions, Time, Quota** | SF Mono | 11–13pt | Regular | 0 | 32% White |

Answer words are lowercase. Inputs keep whatever the user types, in any
language.

---

## 6. Space and Geometry

The layout is built on an **8pt grid**. Shapes are highly rounded, mimicking
the surface tension of a liquid drop.

- **Outer Margins:** 24pt
- **Inner Padding (Cards/Fields):** 20pt
- **Gap between Fields:** 12pt
- **Field Heights:** 92pt situation, 60pt question
- **Corner Radii:**
  - `14pt`: Pill segments (Ask / Oracle)
  - `18pt`: Pill container
  - `20pt`: Standard rows
  - `22pt`: Small buttons, top-left menu button
  - `24pt`: Primary buttons, glass popovers
  - `28pt`: Input fields, merged answer card

---

## 7. Motion and Interaction

Animation is strictly functional. yesman gives cold, calculated answers, so the
UI must feel precise. No playful physics, no bouncing.

- **Answer Reveal:** the word fades in and scales from `0.98` to `1.0` over
  `300ms` (ease out). The bulb floods with colour instantly, then breathes.
- **Asking:** the situation and question fields merge into one card; a gold arc
  loops around the submit button every `900ms`. No spinner.
- **Button Press:** rigid scale down to `0.97` over `120ms`. No spring.
- **Mode Switching:** the pill indicator glides over `280ms`.
- **Menu:** the popover scales in from its corner over `200ms`.
- **Bulb:** continuous and very slow, drawn at 30fps with `TimelineView`.
- **Haptics:** light impact on focus and press; selection on mode switch;
  rigid impact when the answer lands.
- **Reduce Motion:** the bulb freezes (the colour flood on an answer still
  happens), the loading arc becomes static, and the mode switch cross-fades
  instead of moving.

---

## 8. Iconography

Only standard Apple **SF Symbols**, rendered with standard weights, no custom
vectors.

- `clock.arrow.circlepath` — History
- `bag` — Store
- `gearshape` — Settings
- `info.circle` — About
- `arrow.up` — Submit
- `plus` — Add more context (Maybe state)
- `arrow.turn.up.left` — Ask another
- `arrow.clockwise` — Restore purchase
- `hand.tap` — Haptics
- `number.circle` — Questions left
- *Menu button:* custom drawn. Three `14×1.5pt` white lines that snap into an
  `X` on tap, inside a 44×44pt glass circle.

---

## 9. The WHY block

Every Ask answer carries the three checks as labeled rows between the number
and the actions. The verdict word stays the hero; the block is the evidence.

- Divider: 1pt white 8% between the probability and the block.
- Header: topic label (13pt, white 55%) on the left, `WHY` (11pt mono, uppercase,
  tracking 1, white 32%) on the right.
- Rows in taxonomy order, never sorted:
  - label: SF Pro 13pt, white 55%, up to 2 lines;
  - bar: full card width, 4pt high, white 8% track, white 40% fill;
  - value: SF Mono 11pt, white 32%, two decimals, right-aligned.
- Bars are neutral. The band colour stays on the word and the bulb bloom.
- VoiceOver reads each row as one element: *Will you still use it in a month?
  0.48*. The bar itself is not focusable.
- No animation is required; with Reduce Motion the final state renders
  immediately.
- The block must fit an iPhone SE without clipping.

---

## 10. Screens

1. **Ask — empty.** Menu button (top left), Ask/Oracle pill (top centre), two
   neutral glass fields: *What's up?* (92pt, multi-line) and *Ask me* (60pt,
   single line) with a circular submit button inside. No other chrome.
2. **Ask — focused.** The focused field lifts (7% fill, stronger stroke, soft
   glow); the other drops to 3%; the pill dims to 60%; particles dim to 45%.
3. **Asking.** The two fields merge into one card; the submit button shows the
   looping gold arc. No spinner, no laser line.
4. **Answered.** Word (92pt) in the band colour, probability under it, the
   labeled WHY block, **Ask another**. The situation and question stay on a
   merged card at the bottom; tapping it resets.
5. **Maybe.** The same, word at 55% opacity, one line of guidance — *add a
   detail or two and I'll recompute* — and **Add more context**.
6. **Oracle.** Pink-tinted bulb; one lowercase phrase at 46pt in 92% white, its
   probability under it, no bars, **Ask another**. The situation field reads
   *The dilemma in play…*.
7. **Not a decision.** One line of error text at 13pt in 55% white, no number;
   the fields stay editable (`fits < 0.4`).
8. **Menu.** A 220pt smoked-glass popover under the menu button: History ·
   Store · Settings · About, each with an SF Symbol. The popover keeps the
   focused glass edge but adds an opaque black backing so white text stays
   readable over an answer. A black 55% full-screen scrim sits behind it,
   catches outside taps, animates with the menu, and is hidden from VoiceOver.
9. **History.** Flat list, newest first. Question (two lines), relative time,
   the word in its band colour, the probability. Tap opens the session; Clear
   empties the log.
10. **Store.** *10,000 questions · €4.99*, Purchase, Restore purchase, and the
    footer *Single unlock. No subscription, no advertising, no analytics.*
11. **Settings.** Haptics toggle, questions left.
12. **About.** Logo mark + wordmark, one paragraph, version.
