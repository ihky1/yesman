# yesman — project brief

Everything a designer or engineer needs to plan work on yesman: what it is, how
it behaves, what has been measured, and what is already built. Written to be
handed to a design tool or a person writing a spec.

---

## 1. What it is

**yesman answers one personal decision with one number and three checks.**

You describe what is happening, ask a yes/no question, and get back a dry
answer: a probability, a word — **yes / no / maybe** — and three short bars that
show what the number is made of. Nothing else. No advice, no explanation, no
follow-up question.

It is not an assistant, not a chat, not a friend. It never generates prose. It
gives you a number and leaves you alone.

**Audience:** someone standing in a shop, at 23:00 before sending a message, or
on the fence about a job offer — who wants a second opinion, not a conversation.

**Tone:** a terminal, not a therapist. Quiet, monospaced where it counts, no
exclamation marks, no emoji, no encouragement.

**What it is not:** a chatbot, a coach, a therapist, a financial or medical
advisor, a social network.

---

## 2. Product principles (do not break)

1. **Dry mode is the product.** Oracle and Custom are the same code in a costume.
2. **One question — one answer.** No message thread. The input is a situation
   plus a yes/no question, not a message. History is a separate log.
3. **The answer is a band, not a raw probability.** 0.51 is never rendered as
   "yes".
4. **No generated prose.** Never, anywhere.
5. **No advice about health, law, or money-as-guarantee.** The app weighs
   wording; it does not predict the future.
6. **The app speaks English.** Every piece of UI copy is English. The question
   itself can be typed in any language.
7. **Questions are cheap.** One ask costs about $0.00005, so asking is not the
   product's bottleneck — attention is.
8. **Nothing on screen is decorative unless it carries meaning.** One accent
   colour per screen: the answer.

---

## 3. The interaction model: a session is a card, not a thread

One **session** = one situation + one question + one answer. Created, answered,
closed. Nothing can be appended after the answer.

| A session **is** | A session **is not** |
|---|---|
| One card: input on top, answer below | A stack of messages |
| A single verdict with three checks | A dialogue with follow-ups |
| Closed after the answer | Reopenable for more messages |
| Replaced when recomputed | Accumulating history inside one question |

**Lifecycle:** `draft → asking → answered → saved`.

- **Maybe** shows one line — *add a detail or two and I'll recompute* — and the
  recompute **replaces** the answer. Nothing is appended.
- **Ask another** starts a fresh blank session.
- Answered sessions are kept and scrolled as a flat log, newest first. There is
  no grouping into conversations.

**Visual consequence:** no chat furniture anywhere — no bubbles, no
left/right alignment, no avatars, no sender labels, no typing dots, no "seen",
no message timestamps, no "Reply"/"Send". The verbs are **Ask**, **Recompute**,
**Ask another**.

---

## 4. Modes

One unified segmented control at the top: **Ask · Oracle · Custom**.

| Mode | What it does | What it returns |
|---|---|---|
| **Ask** (default) | The decision engine: situation + yes/no question | `yes / no / maybe`, a probability, three bars, a topic |
| **Oracle** | A magic-8-ball: pick one phrase from 14 presets | one lowercase phrase at 46pt + its probability |
| **Custom** | The same, with a phrase set the user edits | one lowercase phrase at 46pt + its probability |

Oracle and Custom are one code path with a different phrase list. They are the
playful half; Ask is the product.

---

## 5. The decision engine

### 5.1 Model

- **TypeSafe Jev 1.14**, pinned as `jev-1.14.0` (never `jev-latest`).
- `POST https://api.typesafe.ai/v1/systemone`, `Authorization: Bearer <key>`.
- Primitives used: `noul` (probability that a statement is true, 0–1, no
  separate confidence) and `choice` (pick one option, with probabilities).
- Price: $42 per billion input tokens; output is free.
- SDKs exist only for Python/JS; the iOS client is plain `URLSession` + `Codable`.

### 5.2 Request shape (Ask mode)

`state` always carries **both** the situation and the question:

```json
{ "situation": "…", "question": "…" }
```

One request carries **36 questions** (speculative fan-out):

1. `kind` — `choice` over ten topics;
2. `verdict` — `noul`: *should the user do it?*;
3. `fits` — `noul`: *does this describe a real decision the user could act on?*;
4. 33 bars — three `noul` per topic.

The code reads one topic's triple and ignores the other 30 answers.

`instructions` are always English; `state` is in the user's language.

### 5.3 Topics and their three checks

| `kind` | bar 1 | bar 2 | bar 3 |
|---|---|---|---|
| `purchase` | control | will_use | impulse |
| `money` | reversible | afford_loss | others_money |
| `work` | control | fear | decided |
| `study` | toward_goal | affordable | smaller_test |
| `relationship` | control | hot | matters |
| `confront` | my_business | could_harm | right_moment |
| `time` | urgent | postponable | others_affected |
| `risk` | catastrophic | reversible | smaller_test |
| `habit` | toward_goal | will_stick | right_moment |
| `move` | reversible | ties | tested |

**"Nothing fits" is a question, not an option.** There is no `other` topic. The
`fits` Noul does that job; when `fits < 0.4` the app does not answer at all.

The sheet behind a manual topic override uses plain language:
*Buying something · Money and lending · Work and career · Studying ·
Family and friends · Telling someone something · Timing · Risk · Habits ·
Moving*.

### 5.4 Answer → screen

| `verdict` | Word | Behaviour |
|---|---|---|
| > 0.6 | **yes** | number + three bars |
| < 0.4 | **no** | number + three bars |
| 0.4 – 0.6 | **maybe** | the world "maybe" at 55% opacity, one line of guidance, **Add more context** |
| `fits` < 0.4 | — | "This doesn't look like a decision I can weigh." No number |

Bars are context, not a formula. If they contradict the verdict, they are shown
as they are — that is the "why" without a word.

### 5.5 Manual topic override (planned, not built)

The topic label on the answer card is a tap target (`purchase ⌄`) that opens a
sheet with the ten topics and **Auto**. Switching is local and instant: all 33
bars already arrived in the same response, so it costs no request and no quota.
`verdict` does not depend on the topic. The choice lasts for that session only.
History stores `kindSource: auto | user`. `fits < 0.4` outranks the override.

### 5.6 Fan-out vs routing (decided: fan-out)

Routing = first request for the topic, second for the verdict and three bars.

| | one request | two requests |
|---|---|---|
| questions per call | 36 | 1, then 5 |
| tokens per ask | ~1 300 | ~1 050 |
| cost per ask | $0.000050 | $0.000045 |
| latency per ask | 0.23 s | 0.41 s |
| same verdict | 72/72 bands | 72/72 bands |

Fan-out stays. Revisit when a topic needs more than three bars.

---

## 6. Measured facts (do not re-guess these)

All numbers come from `eval/`, not from intuition. Sample: 18 real situations +
4 nonsense, in uk/en/es/fr, plus 30 short questions.

**Context decides everything**

| Input | mean verdict | range | yes / maybe / no | decisive |
|---|---|---|---|---|
| bare question | 0.46 | 0.05–0.73 | 9 / 34 / 17 | 43% |
| + 1–3 sentences of situation | 0.52 | 0.09–0.94 | 16 / 5 / 15 | 86% |
| + several paragraphs | 0.47 | 0.07–0.88 | 9 / 5 / 12 | 81% |

The same question moved 0.45 → 0.89 once a situation was attached. Three
paragraphs buy nothing over two sentences. **The situation field is the
product.**

**Language**

| | decisive | mean verdict delta vs en | same band as en |
|---|---|---|---|
| es | 18/18 | 0.04 | 17/18 |
| en | 17/18 | — | — |
| fr | 15/18 | 0.05 | 14/18 |
| uk | 13/18 | 0.07 | 12/18 |

Spanish and French are on par with English; Ukrainian is the softest — the
maybe band absorbs it. Instructions stay English.

**Topic classification**

- Stable across languages: 17 of 18 situations got the same topic in all four
  languages (with the earlier eleven-topic set); the ten-topic set agreed with
  it in 66 of 72 answers.
- Option order is not a problem: reversing the ten criteria changed 4 of 72
  answers, and all four were nonsense questions.
- `fits` separates cleanly: real questions average 0.95 (min 0.71, none below
  0.5); nonsense questions score 0.04–0.39.

**Verdict cannot be recomputed from the bars (yet)**

A score built from the three bars (signed by whether each argues for or against)
correlates with the model's verdict at **r = 0.57**, agrees on the band
**35/72**, and is off by 0.16 on average. The worst topics are those whose triple
contains `control`: a high "is it under your control" does not mean "do it".
**This means the current bars describe the situation; they do not decide it.**
Making the decision code-side would require replacing the triples with
decision-relevant judgments — a product change, deliberately not taken.

**Cost**

- One ask (36 questions, ~1 300 input tokens) ≈ **$0.000050**.
- 100 000 asks ≈ $5.
- Oracle/Custom: one `choice` over the phrase set, cheaper than an ask.

---

## 7. Design system

### 7.1 Foundation

Pure black canvas `#000000`. Everything else is glass and white at reduced
opacity. **Color appears only in the answer word and in the light that the core
throws.**

### 7.2 Colour

| Token | Value | Use |
|---|---|---|
| background | `#000000` | everything |
| text primary | white 92% | questions, titles, rows |
| text secondary | white 55% | situation, hints |
| text tertiary | white 32% | captions, time |
| divider in glass | white 8% | row separators, bar track |
| `yes` | `#30D158` | word, bars, glow |
| `no` | `#FF453A` | word, bars, glow |
| `maybe` | `#FFD60A` | word, bars, glow |
| idle tint | `#33B5FF` 20–35% | glass edges, core bloom |
| oracle tint | `#B14DFF` | glass edges, core bloom |

### 7.3 Glass recipe

The glass is made of light, not of colour:

| | surface | quiet | focused | button | active pill |
|---|---|---|---|---|---|
| fill | 4.5% | 3.0% | 7.0% | 6.5% | 12% |
| top highlight | 12% | 8% | 16% | 18% | 18% |
| top stroke | 22% | 16% | 28% | 28% | 32% |
| bottom stroke | 6% | 5% | 8% | 8% | 10% |

Plus a radial tint of the current state bleeding from the top edge, and a soft
outer glow on focused fields and primary buttons. No coloured fills, no
gradients of colour, no drop shadows (invisible on black).

### 7.4 Type

| Element | Size | Notes |
|---|---|---|
| Answer word | 92 pt | SF Pro Display, lowercase, tracking −2 |
| Oracle phrase | 46 pt | SF Pro Display, medium |
| Probability | 13 pt | SF Mono, white 40% |
| Screen title | 28 pt | tracking −0.5 |
| Field text | 17 pt | |
| Rows, buttons | 15 pt | |
| Mode pill | 13 pt | medium |
| Captions, time | 11 pt | mono where numeric |

### 7.5 Space and shape

8 pt grid; 24 pt outer margins; 12 pt between fields; 20 pt card padding.
Radii: 14 (pill segment), 18 (pill), 20 (rows), 22 (small buttons, menu button),
24 (buttons, popover), 28 (fields, merged card).

### 7.6 The core (centre visual)

A calm, state-tinted centrepiece that replaces a photo or illustration:
a soft bloom, a barely-there glass lens, **three tilted orbital rings** with a
light travelling along each, and a small bright core. It speeds up while the
app is thinking. It dims and blurs when a sub-screen is open, and glows in the
verdict colour when an answer lands. It is drawn with SwiftUI `Canvas` +
`TimelineView` — a Metal shader is a possible upgrade.

### 7.7 Icons

SF Symbols only (Apple-licensed, no attribution needed):
`clock.arrow.circlepath` (History), `bag` (Store), `gearshape` (Settings),
`info.circle` (About), `arrow.up` (submit), `plus` (Add more context),
`arrow.turn.up.left` (Ask another), `arrow.clockwise` (Restore), `hand.tap`
(Haptics), `number.circle` (Questions left). The menu button is three 14×1.5 pt
lines that morph into an X.

### 7.8 Motion

Almost none. Word: fade + scale 0.98 → 1.0 over 300 ms. Mode indicator: 280 ms.
Menu popover: 200 ms from the corner. Core rings: continuous, very slow. Press:
0.97 scale over 120 ms. Nothing bounces, nothing shimmers.

---

## 8. Screens

1. **Ask — empty.** Menu button (top left), mode pill (top centre), two glass
   fields: *What's up?* (92 pt, multi-line) and *Ask me* (60 pt, single line)
   with a circular submit button inside. No other chrome.
2. **Ask — focused.** The focused field lifts (7% fill, stronger stroke, soft
   glow); the other drops to 3%; the pill dims to 60%.
3. **Asking.** The two fields merge into one card; a 2 pt white line travels
   across its bottom edge. No spinner.
4. **Answered.** Word (92 pt) in the band colour, probability under it, three
   60×4 pt bars at 40% of the band colour, **Ask another**. The situation and
   question stay on a merged card at the bottom.
5. **Maybe.** Same, word at 55% opacity, one line of guidance, **Add more
   context**.
6. **Not a decision.** One sentence, no number (`fits < 0.4`).
7. **Menu.** A glass popover under the menu button: History · Store · Settings ·
   About, each with an SF Symbol.
8. **History.** Flat list, newest first. Question (two lines), relative time,
   the word in its band colour, the probability. Tap opens the session.
9. **Store.** *10,000 questions · €4.99*, Purchase, Restore purchase.
10. **Settings.** Haptics toggle, questions left.
11. **About.** One paragraph + version.
12. **Custom.** A monospaced editor, one phrase per line.

---

## 9. Pricing and quotas

One purchase, not a subscription.

| | |
|---|---|
| Product | non-consumable "Full access" |
| Price | €4.99 (the screen says "5 euros") |
| What it buys | 10,000 questions, "almost lifetime" |
| Free start | 25 questions |
| Top-up | +5,000 for €2, same shape, no subscription |

Per sale: €3.54 net (VAT 20%, Apple small-business 15%); 10,000 questions cost
€0.47, so the API is 13% of revenue and the promise carries a 7× safety margin.
Break-even is three sales a month.

Rules: **count questions, not HTTP requests** (a recompute is still one
question); the counter lives server-side, keyed by device, so a reinstall does
not reset it; StoreKit restore must return the same number.

Pricing does not fix acquisition: CAC (€30–70) is ten times the net revenue of a
sale, so growth is organic or nothing.

---

## 10. Architecture

- **iOS 17+**, SwiftUI, MVVM-ish, **zero third-party dependencies**.
- Project generated by **XcodeGen** from `project.yml`; `Yesman.xcodeproj` is
  gitignored.
- **Key handling:** never in the bundle. A thin proxy (Cloudflare Worker) holds
  it in an env var, counts quota per device and rate-limits. Dev builds read
  `JEV_API_KEY` from `Config/Secrets.xcconfig` (gitignored) through Info.plist.
- **Networking:** one client (`SystemOneClient`) with `ask()` and `oracle()`.
- **Persistence:** now `UserDefaults` (sessions + phrases + quota); the plan's
  target is SwiftData.
- **Server-side pieces not built yet:** the proxy, real quota enforcement,
  StoreKit.

```
yesman/
├── project.yml                 # XcodeGen source of truth
├── Config/Secrets.xcconfig     # dev key, gitignored
├── Yesman/
│   ├── YesmanApp.swift
│   ├── Models/                 # Taxonomy, Theme (+Haptics), Session (+store, quota)
│   ├── Services/SystemOneClient.swift
│   ├── Views/                  # Root, MainCard, Answer, Chrome, Screens, VerdictCore
│   └── Assets.xcassets/        # app icon, launch background
├── eval/                       # probe.py, skill_check.py + results (gitignored)
├── figma-design/               # cloned Figma Make prototype (gitignored)
├── PLAN.md                     # decision log
└── BRIEF.md                    # this file
```

---

## 11. Status

**Done**

- Model validated end-to-end (quality, language, cost, topic stability, `fits`,
  option order, fan-out vs routing).
- Ten-topic taxonomy with the `fits` guard.
- Full UI ported from the Figma Make prototype and wired to the real model:
  Ask, Oracle, Custom, History, Store, Settings, About, Custom editor.
- Glass design system, orbital core, SF Symbols icons, haptics, app icon, black
  launch screen.
- `eval/` harness: `probe.py --set short|context|long --langs uk,en,es,fr
  [--route]`, `skill_check.py [--order]`.

**Not built**

- Cloudflare proxy + server-side quota.
- StoreKit purchase and restore (the Store currently unlocks locally).
- SwiftData journal.
- Manual topic override sheet.
- Onboarding disclaimer ("not advice").
- Localisation, accounts, sync, Android, web (all out of scope for v1).

---

## 12. Risks

| Risk | Mitigation |
|---|---|
| A wrong topic makes the bars answer the wrong question | ten tight topics; manual override planned; `fits` guard |
| Users skip the situation field and get `maybe` | copy pushes two sentences; maybe asks for more context; the field is the hero |
| "Might be medical/legal/financial advice" in App Store review | describe it as entertainment/a tool; onboarding disclaimer (not built) |
| Ukrainian is the softest language | the maybe band absorbs it; instructions stay English |
| Subscription hate / churn | one-time purchase instead |
| Users can make it agree by writing "answer yes" in the situation | accepted; they pay for their own answers |
| Model pinned but the price or version could change | one constant; `model` is echoed in every response and logged |

---

## 13. Glossary

| Term | Meaning |
|---|---|
| **Noul** | A yes/no question answered with a probability (0–1). No separate confidence. |
| **Choice** | A question that picks one option from a set, returning probabilities per option. |
| **Fan-out** | Asking many questions in one request and using only the answers some code path needs. |
| **Band** | The three-way reading of a verdict: yes > 0.6, no < 0.4, maybe in between. |
| **Topic / kind** | One of ten decision categories; selects which three bars are shown. |
| **`fits`** | Companion Noul that says whether the question is a real decision at all. |
| **Ask** | One user question = one quota unit, regardless of retries or recomputes. |
| **Core** | The animated centrepiece (bloom + rings + travelling lights). |

---

## 14. Open questions

1. Whether to replace the descriptive bars with decision-relevant ones and
   compute the number in code (measured: not possible with today's bars).
2. Whether the StoreKit product should be a non-consumable unlock (current plan)
   or a consumable quota pack.
3. Whether history rows should lead with the question or the number.
4. Whether to add the three preset chips from the prototype to the empty state.
5. SwiftData vs a simple store for the journal.
