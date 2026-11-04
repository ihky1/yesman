# yesman — Design Language System

This document outlines the visual foundation, components, and interaction models for **yesman**. The aesthetic is defined by extreme minimalism, absolute darkness, and **Liquid Glass**—interfaces made of refracted light rather than solid pixels.

---

## 1. Core Philosophy

- **Absolute Darkness:** The canvas is pure black. There is no "dark mode" or "light mode"; the app lives in a lightless void.
- **Form Follows Data:** No decorative elements. If a pixel emits light, it must carry meaning (a probability, a semantic state, or a user input).
- **Silent Authority:** The tone is terminal-like but visually organic. We use typography and light to convey certainty, avoiding humanizing elements like emojis, avatars, or chat bubbles.
- **Glass, Not Plastic:** Elements are not colored blocks. They are transparent, refractive glass layers illuminated by underlying glows.

---

## 2. The Centerpiece: The Liquid Glass Bulb

The visual anchor of the entire application is the **Liquid Glass Bulb**. It replaces traditional loading spinners or illustrations. It sits in the center of the screen, acting as the app's "brain."

- **Material:** Rendered to look like a thick, hollow piece of extruded glass (high specular highlights, dark inner shadows, transparent core).
- **Idle State:** A barely-there glass silhouette resting on the black canvas, emitting a faint, breathing tint (`#33B5FF` at 20%).
- **Thinking State (Asking):** Light begins to pool and swirl inside the glass bulb. The refraction intensifies as if fluid light is being pumped into it.
- **Answer State (Resolved):** The bulb violently floods with the verdict color, casting a radial bloom onto the surrounding glass fields.
  - **Yes:** Floods with absolute, piercing Green (`#30D158`).
  - **No:** Floods with stark, warning Red (`#FF453A`).
  - **Maybe:** Fills with a cautious, steady Yellow (`#FFD60A`).

---

## 3. Color Palette

Color is exclusively used to indicate a state or an answer. The UI itself is monochromatic.

| Role | Hex | Usage |
| :--- | :--- | :--- |
| **Canvas** | `#000000` | Pure Black background everywhere. No exceptions. |
| **Text Primary** | `FFFFFF` (92%) | Questions, titles, input text, active rows. |
| **Text Secondary** | `FFFFFF` (55%) | Situation text, hints, inactive states. |
| **Text Tertiary** | `FFFFFF` (32%) | Captions, timestamps. |
| **Glass Divider**| `FFFFFF` (8%) | Row separators, empty bar tracks. |
| **Yes** | `#30D158` | Verdict word, positive bars, bulb core bloom. |
| **No** | `#FF453A` | Verdict word, negative bars, bulb core bloom. |
| **Maybe** | `#FFD60A` | Verdict word, neutral bars, bulb core bloom. |
| **Idle Tint** | `#33B5FF` (20-35%) | Glass edge reflections, idle bulb core. |
| **Oracle Tint**| `#B14DFF` | Magic-ball mode glass edges and core. |

---

## 4. The Liquid Glass Recipe

UI components (cards, text fields, buttons) do not use flat background colors. They are constructed using a strict "Glass Recipe" relying on low-opacity white fills and sharp, high-contrast borders to simulate edge-lighting on glass.

| Component State | Fill (White) | Top Highlight | Top Stroke | Bottom Stroke |
| :--- | :--- | :--- | :--- | :--- |
| **Quiet / Background** | 3.0% | 8.0% | 16.0% | 5.0% |
| **Surface / Card** | 4.5% | 12.0% | 22.0% | 6.0% |
| **Button (Default)** | 6.5% | 18.0% | 28.0% | 8.0% |
| **Focused Field** | 7.0% | 16.0% | 28.0% | 8.0% |
| **Active Pill / Tab**| 12.0% | 18.0% | 32.0% | 10.0% |

*Rules for Glass:*
- A radial tint (borrowed from the Bulb's current state) softly bleeds from the top edge of focused fields.
- **Never** use colored fills, colored gradients, or drop shadows (they are invisible on black anyway).

---

## 5. Typography

A tension between beautiful, airy humanism (SF Pro) and cold, calculated machine logic (SF Mono).

| Element | Font | Size | Weight | Tracking | Opacity |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Answer Word** | SF Pro Display | 92pt | Bold | -2 | 100% (Colour) |
| **Ask Input** | SF Pro Display | 92pt | Medium | -2 | 92% White |
| **Situation Input**| SF Pro Display | 60pt | Regular| -1 | 92% White |
| **Oracle Phrase**| SF Pro Display | 46pt | Medium | 0 | 100% White |
| **Screen Title** | SF Pro Display | 28pt | Semibold| -0.5 | 92% White |
| **Field/Row Text** | SF Pro Text | 17pt | Regular| 0 | 92% White |
| **Buttons** | SF Pro Text | 15pt | Medium | 0 | 92% White |
| **Probability** | **SF Mono** | 13pt | Bold | 0 | 40% White |
| **Mode Pill** | SF Pro Text | 13pt | Medium | 0 | 92% White |
| **Captions** | SF Pro Text / Mono | 11pt | Regular| 0 | 32% White |

*Note: All answer words (yes, no, maybe) and inputs are styled strictly in lowercase.*

---

## 6. Space and Geometry

The layout is built on an **8pt grid** to ensure mathematical rhythm. Shapes are highly rounded, mimicking the surface tension of a liquid drop.

- **Outer Margins:** 24pt
- **Inner Padding (Cards/Fields):** 20pt
- **Gap between Fields:** 12pt
- **Corner Radii:**
  - `14pt`: Pill segments (Ask / Oracle / Custom)
  - `18pt`: Pill container
  - `20pt`: Standard rows
  - `22pt`: Small buttons, top-left Menu button
  - `24pt`: Primary buttons, Glass popovers
  - `28pt`: Input fields, merged Answer card

---

## 7. Motion & Interaction

Animation is strictly functional. Because yesman gives cold, calculated answers, the UI must feel incredibly precise. No playful physics, no bouncing.

- **Answer Reveal:** The word fades in and scales from `0.98` to `1.0` over `300ms` (Ease Out). The Liquid Glass Bulb floods with color instantly, then the color slowly pulses.
- **Button Press:** Immediate, rigid scale down to `0.97` over `120ms`. No spring effects.
- **Mode Switching:** The pill indicator glides over `280ms`.
- **Merging Fields (Asking State):** When submitted, the 'Situation' and 'Question' glass fields seamlessly merge into a single card at the bottom of the screen. A 2pt white laser line travels across the bottom edge to indicate network activity.
- **Haptics:** Crucial. A soft `impactLight` on typing/focus. A distinct, heavy `impactRigid` when the Answer lands, synchronizing exactly with the Bulb's color flood.

---

## 8. Iconography

Only standard Apple **SF Symbols**. They must be rendered cleanly with standard weights, no custom vectors.

- `clock.arrow.circlepath` — History
- `bag` — Store
- `gearshape` — Settings
- `info.circle` — About
- `arrow.up` — Submit Question
- `plus` — Add more context (Maybe state)
- `arrow.turn.up.left` — Ask another
- `number.circle` — Quota remaining
- *Menu Button:* Custom drawn. Three `14x1.5pt` lines that snap precisely into an `X` on tap.