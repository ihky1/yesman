# yesman — initial plan

An iOS app that answers any question with a dry **yes/no with a calibrated
probability** and shows what that probability is made of. No text generation,
no chat, no prose.

Model: **TypeSafe Jev 1.14**, primitives `noul` (probability of "yes") and
`choice` (pick one phrase from a set). Jev physically cannot generate text —
so the app cannot degrade into a chatbot even by accident.

---

## 1. Principles (never break these)

**Dry mode is the product.** The ball and custom sets are the same code wearing
a costume. Everything below is about the dry screen.

1. **One question — one answer.** No message thread. History is a separate
   log, not a conversation. The input is a situation plus a yes/no question,
   not a message.
2. **The number is the main element of the screen.** The word "yes" is a caption
   under the number, not the other way around.
3. **No generated prose.** Never, anywhere.
4. **No advice about health, law, or money-as-guarantee.** The app weighs
   wording, it does not predict the future.
5. **You can ask as much as you want.** One question ≈ $0.000050 measured
   (35-question fan-out, Jev 1.14 at $42/Btok). That is not marketing, it is
   arithmetic.
6. **The app speaks English.** Every piece of UI copy is English from v1. The
   question itself can be typed in any language; the interface stays English.

## 2. Three modes = two primitives

| Mode | Primitive | What the user sees |
|---|---|---|
| Dry (default) | `noul` | YES/NO + number + 3 bars |
| Magic ball | `choice` over 20 preset phrases | phrase + distribution over all 20 |
| Custom | `choice` over the user's phrases | phrase + distribution over their set |

Magic ball and custom are **the same code**. The ball is just a preset. So the
app has two primitives, not three modes.

## 3. Request in dry mode

`POST https://api.typesafe.ai/v1/systemone`, `model: "jev-1.14.0"` (we pin the
version, not `jev-latest`).

`instructions` are always in English (Jev is most accurate in English), `state`
is in the user's language. `state` always carries the situation and the
question: a bare question has nothing to weigh, and Jev answers it ~0.45 every
time (measured, see §4). A single request carries the topic classification +
24 sub-questions + the verdict. The code ignores the extra answers — this is
the *speculative fan-out* pattern.

```json
{
  "model": "jev-1.14.0",
  "state": {
    "situation": "мені 29, оренда 18 000, дохід 95 000, накопичень 60 000, зимова куртка порвалась",
    "question": "чи варто мені купити куртку за 4000"
  },
  "questions": {
    "kind": {
      "type": "choice",
      "instructions": "What kind of decision is `question`? Judge by what the user is weighing, not by where it happens.",
      "criteria": {
        "purchase": "Buying or paying for a thing or a service for the user themselves.",
        "money": "Money as an asset: lending, borrowing, investing, selling, a loan. Not a purchase.",
        "work": "The job itself: employer, team, task, workload, salary, staying or leaving.",
        "study": "Learning or retraining: a course, school, a new profession.",
        "relationship": "Personal ties: partner, family, friend. Closeness, feelings, contact, apologizing.",
        "confront": "Telling someone what they may not want to hear, or asking them to change.",
        "time": "When to do something the user has already decided to do. Not whether to do it.",
        "risk": "Trying something that could go wrong, where the danger is the question.",
        "habit": "A routine or a personal goal: starting, quitting, keeping something up.",
        "move": "Changing where the user lives: another city or country, relocation."
      }
    },
    "verdict": {
      "type": "noul",
      "instructions": "Should the user do it, based on `question`?"
    },
    "fits": {
      "type": "noul",
      "instructions": "Does `question` describe a real decision the user could act on?",
      "criteria": {
        "true": "A concrete choice about the user's own life that they could act on now.",
        "false": "Nonsense, a hypothetical with nothing to act on, or a question about facts the user cannot change."
      }
    },
    "purchase_control": {
      "type": "noul",
      "instructions": "Is the outcome under the user's control?"
    },
    "purchase_will_use": {
      "type": "noul",
      "instructions": "Will the user still use this in a month?"
    },
    "purchase_impulse": {
      "type": "noul",
      "instructions": "Is this driven by impulse rather than need?"
    }
    // ... 30 more: 3 per category, 11 categories in total
  }
}
```

### Topics and sub-questions

| kind | 1 | 2 | 3 |
|---|---|---|---|
| `purchase` | control | will_use | impulse |
| `money` | reversible | afford_loss | others_money |
| `work` | control | fear (not fact) | decided (already made) |
| `study` | toward_goal | affordable | smaller_test |
| `relationship` | control | hot (temporary emotion) | matters (in a month) |
| `confront` | my_business | could_harm | right_moment |
| `time` | urgent | postponable | others_affected |
| `risk` | catastrophic | reversible | smaller_test |
| `habit` | toward_goal | will_stick | right_moment |
| `move` | reversible | ties | tested |

Ten kinds, not eight: `social` was two different decisions wearing one label —
saying the hard thing (`confront`) and being close to someone (`relationship`) —
and money decisions (`money`) were leaking into `risk`. Measured across
uk/en/es/fr, only 1 of 18 situations gets a different kind in a different
language; with the old eight it was 4 of 18, and `work` swallowed a third of
everything.

**"Nothing fits" is a companion Noul, not an option.** `kind` has no `other`.
Instead every request also asks `fits` — *does `question` describe a real
decision the user could act on?* Measured on 18 situations × 4 languages:
real questions score 0.93 on average and none falls below 0.5; the four
nonsense ones score 0.08–0.49. An `other` option cannot do that — jargon gets
pushed into whichever category is closest (`time` was the first to absorb it
once `other` was gone, which is why its criterion now says *when, not whether*).

Option order is not a problem for us: reversing the ten criteria changed 4 of 72
answers, and all four were the nonsense questions. The docs warn that a `choice`
leans toward the option listed first; we do not see it here.

Splitting only pays off where the three sub-questions differ. `romance` vs `family`
would be a label change with an identical triple, so both stay in `relationship`.

### Fan-out or routing?

Two ways to get the kind and the bars: one request carrying everything
(speculative fan-out), or a first request for the kind and a second for the
verdict and the three bars of that kind. Measured on the same 18 situations in
uk/en/es/fr:

| | one request | two requests |
|---|---|---|
| questions per call | 35 | 1, then 5 |
| input tokens per ask | 1 195 | 1 066 |
| cost per ask | $0.000050 | $0.000045 |
| latency per ask | 0.23 s | 0.41 s |
| verdict identical to the other mode | 72/72 bands | 72/72 bands |

Routing saves 11% and costs 180 ms, because the 30 extra questions are almost
free: the request overhead dominates, not the question text. Stay on fan-out
while every category has three sub-questions.

Routing starts paying when the bars grow: with 6 sub-questions per category,
fan-out sends 66 questions and routing sends 7. It is also the only way to give
one category its own prompts or an extra call. `eval/probe.py --route` measures
both modes — re-run it before switching.

### Decision in code (option, measured, not adopted)

The TypeSafe skill argues that "should the user do it" is the wrong question to
ask a model: the judgments belong to the model and the decision belongs in code.
Tested on the 72 answers already collected: a score built from the three bars
(signed by whether each bar argues for or against) correlates with the model's
verdict at **r = +0.57**, agrees on the band **35/72**, and is off by 0.16 on
average. The worst kinds are exactly those whose triple contains `control`
(relationship 0.40, work 0.21): a high "is it under your control" does not mean
"do it".

So with today's bars the verdict cannot be recomputed — the bars describe the
situation, they do not decide it. Adopting the skill's architecture would mean
replacing the triples with decision-relevant judgments ("is it needed", "can
the user afford it", "will they regret it") and then computing the number in
code. That trades a calibrated model probability for our own weights, which is
a product decision, not a refactor. Revisit after real users.

## 4. Answer → screen

```
kind.choice → which triple to show
verdict.noul → the big number
3 × noul     → the bars under it
```

`verdict` is the answer. The bars are context, not a formula. If they contradict
each other ("says 0.58, but 'will I still use it' is 0.42") — that is an honest
contradiction, we show it as it is. That is the "why" without a single word.

### Choosing the topic by hand

The topic is picked automatically. It is also the one thing the user can
override, because a wrong topic is the only failure the user sees as nonsense:
the number is there, but the bars ask about something else ("buy a franchise"
lands in `risk`, so the bars talk about catastrophe instead of money).

The little topic label on the answer card is a tap target — `purchase ⌄` opens a
sheet with the ten topics and Auto on top. It is almost free:

- all 33 bars already arrived in the same response, so switching is local,
  instant, offline, and costs neither a request nor a question of quota;
- `verdict` does not depend on the topic — only the three bars change;
- the sheet lists plain language (*Buying something*, *Money and lending*,
  *Work and career*, *Studying*, *Family and friends*, *Telling someone
  something*, *Timing*, *Risk*, *Habits*, *Moving*), no jargon, no icons;
- the choice lasts for that session only. A new session starts on Auto, or the
  user picks a topic once and wonders for a month why everything is a purchase;
- `fits < 0.4` outranks the override: picking a topic by hand must not turn
  nonsense into a decision;
- history stores `kindSource: auto | user`, so we can later measure how often
  the automatic topic was actually wrong.

Not on the main screen. Two fields and a word is the whole point; a picker
there would make the minimal screen look like a settings form.

`noul` has no separate `confidence` — the probability itself is the certainty.

### The number is banded, not printed as the answer

| `verdict` | Screen | What the app does |
|---|---|---|
| > 0.6 | **yes** | shows the number and the bars |
| < 0.4 | **no** | shows the number and the bars |
| 0.4 – 0.6 | **maybe** | does not pretend: asks for more context ("додай деталей — перерахую") |

Saying "yes" at 0.51 is a lie, so the middle band is never rendered as an
answer. `maybe` is a prompt to give Jev more to weigh, not a verdict. Thresholds
live in one constants file; the band is provisional until there are enough
labelled answers.

Measured on 30 everyday questions (UA+EN, `eval/probe.py`):

| Input | mean | range | yes / maybe / no |
|---|---|---|---|
| bare question | 0.46 | 0.05–0.73 | 9 / 34 / 17 |
| + 1–3 sentences of situation | 0.52 | 0.09–0.94 | 16 / 5 / 15 |
| + several paragraphs | 0.47 | 0.07–0.88 | 9 / 5 / 12 |

So: two or three sentences are enough. Three paragraphs buy nothing. The same
question went 0.45 → 0.89 once the situation was attached, which is the whole
argument for the situation field.

## 5. Magic ball

`choice` over 20 phrases (English): "Without a doubt", "It is decided",
"No question", "Yes, definitely", "You can count on it", "As I see it, yes",
"Most likely", "Outlook good", "Yes", "Signs point to yes", "Shaky", "Ask
later", "Can't say now", "Focus and ask again", "Don't count on it", "No",
"My sources say no", "Outlook not good", "Very doubtful", "Ask again".

The ball animation is weighted by the real `probabilities` — it is pulled toward
the phrase with the highest probability. Plus a "breakdown" screen: all 20
dimmed, with percentages. That cannot be generated, and it is screenshot
material.

## 6. Pricing and quotas

One purchase, not a subscription.

| | |
|---|---|
| Product | non-consumable "Full access" |
| Price | €4.99 (the screen says "5 euros") |
| What it buys | 10,000 questions, "almost lifetime" |
| Free start | 25 questions |

Per sale, at VAT 20% and Apple's 15% small-business rate, with the measured
€0.000047 per question:

| | |
|---|---|
| net after VAT and Apple | €3.54 |
| 10,000 questions cost | €0.47 |
| API share of the revenue | 13% |
| questions until zero margin | ~76,000 |

10,000 questions is 33 a day for a year; a normal user asks 10–30 and never
exhausts it. The promise carries a 7× safety margin, which is the point: it is a
lifetime claim that cannot lose money.

Why not €2/month: that nets €1.42, and a novelty app's median subscriber lasts
one to three months — €1.4–4.2 lifetime. €3.54 in a single sale beats it and
leaves no cancel flow to feel bad about. The annual floor is three sales a month,
which covers the worker and the domain.

Rules:

- **Count questions, not requests.** A `maybe` re-ask after added context is
  still one question. Charging twice is what makes a quota feel like a trick.
- **The counter lives in the proxy**, keyed by device-id, so a reinstall does not
  reset it, and StoreKit restore has to return the same number.
- **After 10,000**: a +5,000 pack for €2. Same shape, no subscription. Leaving
  this undefined turns the number into a promise that cannot be kept.

Pricing does not fix acquisition. CAC is €30–70 against €3.54 net, so growth is
organic or nothing.

## 7. Architecture

- **iOS 17+**, SwiftUI + SwiftData, MVVM. Zero third-party dependencies.
- **Networking:** there is no Swift SDK (only Python/JS) → our own client on
  `URLSession` + `Codable`, ~150 lines.
- **Secret:** the API key is **never** in the bundle. A thin proxy (Cloudflare
  Worker, ~40 lines) keeps the key in env and rate-limits per device-id.
  - Fast path for dev builds: `Secrets.xcconfig` (gitignored) and a direct call.
    Such a build **must not** go to TestFlight.
- **Persistence:** SwiftData, `Ask { situation, question, verdict, probability, kind, kindSource, createdAt }`.
- **No images in v1** → no multipart, no 4-photo limit, no
  `TypeSafe-Danger-Zone-Images`.

### Repo structure

```
yesman/
├── README.md
├── PLAN.md
├── eval/probe.py         # Phase 0: model quality check
├── proxy/worker.js       # Cloudflare Worker
└── Yesman/               # Xcode project (Phase 1+)
    ├── YesmanApp.swift
    ├── Models/
    ├── Services/
    └── Views/
```

## 8. Phases

| # | What | Exit criteria |
|---|---|---|
| **0** | `eval/probe.py`: 30 everyday questions → kind, verdict, 3 noul, all raw numbers. Three sets: bare, 1–3 sentences of situation, several paragraphs; languages uk/en/es/fr. **Done 2026-10-30.** | ≥20/30 answers look sensible; no confident 0.9 on nonsense questions; UA/EN gap measured |
| **1** | Proxy + one screen: situation field, question field, button, big number, yes/no/maybe band. The proxy counts questions per device-id against the 25 free ones. | A described situation returns a decisive number from the phone; the 0.4–0.6 band asks for more context instead of answering; no key in the bundle; a reinstall does not reset the counter |
| **2** | Fan-out: `kind`, `fits` + 3 bars. Topic label opens the manual override sheet. | Bars match the topic; switching the topic swaps the bars instantly with no request; `fits < 0.4` blocks the answer even with a hand-picked topic |
| **3** | Magic ball: preset, distribution-driven animation, "breakdown" screen. | The ball never shows a phrase at ~0% |
| **4** | Custom sets: phrase editor, persistence, validation (min. 2, max. 255). | User creates a set and asks with it |
| **5** | StoreKit purchase and restore, +5,000 pack, history (SwiftData), "always yes" joke mode. | Buying restores the same quota after a reinstall; 100 questions do not break the list |
| **6** | Polish: haptics, number count-up animation, icon, `CFBundleDisplayName = yesman` | — |

**Phase 0 blocks everything.** If the model answers nonsense questions with
confidence, the app has to be positioned as a joke — and that decision is made
before any UI.

## 9. Risks

| Risk | How we catch it |
|---|---|
| Confident nonsense on questions without context | Phase 0 |
| Ukrainian accuracy is weaker than English (the docs themselves say so) | Measured 2026-10-30 on 18 situations: decisive verdicts uk 13/18, fr 15/18, en 17/18, es 18/18; mean verdict delta vs en is uk 0.07, fr 0.05, es 0.04. Spanish and French are on par with English, Ukrainian is the softest — the "ask for more context" band absorbs it. `instructions` stay in English |
| `jev-preview`/version changes under our feet | we pin `jev-1.14.0`, log `model` from the response |
| Topic misclassified, so the bars answer the wrong question | 11 kinds with tight criteria, and the `kind` instruction is judged by what the user weighs, not by where it happens. Measured: 1/18 situations get different kinds across uk/en/es/fr (was 4/18 with 8 kinds) |
| Being framed as an "advisor" in App Store review | describe it as entertainment/tool, disclaimer in onboarding |
| Cost | $0.000050 per question measured; 100,000 questions ≈ $5. Not a risk |

## 10. v1 non-goals

Chat. Images. Accounts. Cross-device sync. Android. Web. Other UI
languages (English only in v1; the question itself can be typed in any
language).

## 11. Open questions

1. Default question language in the UI placeholder: English. The user may
   type in any language; measured in uk/en/es/fr.
2. Show the distribution always, or only in the ball.
3. App Store release or personal TestFlight.
4. Bundle ID.
5. Does `verdict` need to be a separate `noul`, or derive the number from the
   three sub-questions with weights (currently: separate `noul`, bars are context).
