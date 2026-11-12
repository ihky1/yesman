# yesman — technical roadmap to App Store v1.0

Written after auditing the repo at commit `ad8b6a2` ("gold liquid background,
neutral glass, Ask/Oracle form"). Estimates assume one developer with AI help,
focused work, no agency.

---

## 1. State of the project

### What exists and works

| Area | State |
|---|---|
| Decision engine | Jev 1.14, pinned `jev-1.14.0`; one fan-out request with `kind` (10 topics), `fits`, `verdict`, 33 bars |
| Banding | yes > 0.6, no < 0.4, maybe in between; maybe asks for more context |
| Not-a-decision guard | `fits < 0.4` blocks the answer |
| Modes | Ask (dry) and Oracle (a `choice` over 14 phrases); Custom was removed in the redesign |
| UI | SwiftUI, pure black canvas, gold "liquid glass bulb", glass fields, mode pill, menu popover, History, Store, Settings, About |
| Design system | `design-language.md` is the current source of truth; `BRIEF.md` §7–§8 predates the gold redesign and is stale |
| Project generation | XcodeGen (`project.yml`), `.xcodeproj` gitignored |
| Assets | App icon, LogoMark, black launch background |
| Eval harness | `eval/probe.py` (short/context/long, 4 languages, fan-out vs routed), `eval/skill_check.py` |
| Platform | iOS 17.0 minimum, portrait only, forced dark |

### What is a stub (must be rebuilt before shipping)

| Area | Now | Needs |
|---|---|---|
| API key | `Config/Secrets.xcconfig` → Info.plist → client | A proxy; the key must not exist in the shipped binary |
| Quota | `Quota.left` in UserDefaults, 25 free / 10,000 unlock | Server-side counter keyed by device; client only displays it |
| Purchase | Store "Purchase" just writes a local flag | StoreKit 2 product, restore, verification |
| Persistence | UserDefaults JSON for sessions and phrases | Acceptable for v1; SwiftData only if the journal grows |
| Onboarding | none | Three screens: what it is, not advice, quota |
| Legal | none | Privacy policy page + in-app link; disclaimers |

### Repo hygiene

- `bulb_asset.jpeg`, `more_liquid_bulb_asset.jpeg`, `new_bulb.jpeg` — 3.9 MB of
  design references committed at the repo root. They should live in `docs/` (or
  leave the repo entirely and stay in the design repo).
- `yesmanLOGO.svg` — belongs next to the other brand files, not the root.
- No tests, no CI, no `PrivacyInfo.xcprivacy`.
- `BRIEF.md` and `design-language.md` overlap; one of them must win.

### Unverified at the time of writing

- The build after the gold redesign: the last build produced no errors but the
  exit status was not confirmed. **First task: `xcodebuild … build` green.**
- The redesigned screens have not been checked on a device, only in code.

---

## 2. Gap analysis

### A. Release blockers (cannot ship without)

1. **Proxy** — the only way to keep the key out of the binary. Also the only
   place quota and rate limits can be honest.
2. **Server-side quota** — the €4.99 / 10,000 promise is a lie if a reinstall
   resets it.
3. **StoreKit** — real purchase, restore, and entitlement the proxy trusts.
4. **Privacy policy** — mandatory for every App Store app. Must say: the
   situation and question text is sent to TypeSafe for processing, not stored by
   us, no accounts, no analytics, device id used only for quota.
5. **App Privacy answers + `PrivacyInfo.xcprivacy`** — including the Required
   Reason API declaration for `UserDefaults` (`CA92.1`).
6. **Export compliance** — `ITSAppUsesNonExemptEncryption = NO` (HTTPS only).
7. **Signing** — `DEVELOPMENT_TEAM` is missing; a real Team ID and automatic
   signing are required for any device build.
8. **App Store Connect record** — bundle id, app record, IAP product, agreements,
   banking, tax.
9. **Store assets** — screenshots (6.9" and 6.5"), description, subtitle,
   keywords, support URL, review notes.
10. **Onboarding disclaimer** — "not advice" must be in-app, not only in the
    description, given questions can touch health, law and money.

### B. Quality and review risk (should fix before submitting)

| Item | Why | Effort |
|---|---|---|
| Error + offline states | Today a failed request shows a raw error string; review and users both notice | 0.5 d |
| 429/529 handling with backoff and a human message | Jev rate limits during launch spikes | 0.5 d |
| Empty / first-run state | The empty screen is two fields and a bulb; needs a one-line hint | 0.2 d |
| Accessibility | Dynamic Type in fields, VoiceOver labels on the icon-only menu button, contrast on 32% captions | 1 d |
| Reduce Motion | The bulb and the scan line must calm down | 0.3 d |
| Unit tests | Band thresholds, quota arithmetic, request payload shape, error mapping | 0.5 d |
| CI | `xcodegen generate && xcodebuild test` on push, macOS runner | 0.5 d |
| Manual topic override | The cheapest fix for "the bars asked about the wrong thing" | 0.5 d |
| Copy review | Remove anything that reads like advice; check the Store text | 0.2 d |

### C. Nice to have (not before v1.0)

Share-a-card image export, daily reminder, widgets, Ukrainian UI, SwiftData
journal, Apple Watch, iPad layout, App Attest, analytics.

---

## 3. Roadmap

### Phase 0 — Baseline (0.5 day)

- Confirm the build is green; run the app on the iPhone 13 and in the simulator.
- Move the design JPEGs out of the root; update `.gitignore`.
- Decide which document is the design source of truth (`design-language.md`) and
  mark the stale sections of `BRIEF.md` or merge them.
- Add `PrivacyInfo.xcprivacy` and `ITSAppUsesNonExemptEncryption = NO`.
- Add the missing `DEVELOPMENT_TEAM` and verify a device build.

**Exit:** `xcodebuild build` and a physical-device install both succeed; the
privacy manifest is in the bundle.

### Phase 1 — Proxy and honest quota (2–3 days)

- Cloudflare Worker (TypeScript, no framework) with three endpoints:
  `POST /ask`, `POST /oracle`, `GET /quota`.
- Secret `JEV_API_KEY` in the Worker env; the app never sees it. Remove the key
  from `Info.plist` and `Secrets.xcconfig` for Release builds.
- Device identity: random UUID stored in the **Keychain** (survives reinstall),
  sent as a header; the Worker keys quota by it.
- KV (or Durable Object) record: `{ deviceId → questionsLeft, purchasedAt }`.
  Decrement on every successful model call; 1 user question = 1 unit even if the
  client retries or recomputes.
- Rate limit per device per minute; a global daily cap as a circuit breaker.
- **Never log** the situation or question text.
- Client: point `SystemOneClient.baseURL` at the proxy, drop the Authorization
  header, show quota from `GET /quota`.
- Staging and production Worker environments; a `PROXY_BASE_URL` per build config.

**Exit:** the built binary contains no key (`strings Yesman.app/Yesman | grep -i
apikey` is empty); reinstall keeps the same quota; killing the network produces
a clean error, not a crash.

### Phase 2 — Money (2–3 days)

- App Store Connect: non-consumable `com.hlibkyba.yesman.full`, €4.99, localized
  display name and description.
- StoreKit 2 in the client: `Product.products`, `purchase()`, `Transaction
  .currentEntitlements`, `AppStore.sync()` for restore.
- Send the signed transaction (JWS) to the Worker; the Worker verifies it with
  Apple's keys and credits 10,000 questions once per `transactionId`.
- Store screen shows real state: price from StoreKit (never hardcode), quota
  left, Restore.
- Sandbox test: buy, restore, reinstall, refund behaviour, "Ask to Buy" off.

**Exit:** a sandbox purchase credits the server, a reinstall keeps it, restore on
a second device returns the same quota, and no purchase can be credited twice.

### Phase 3 — Product completeness (2–3 days)

- Onboarding, three screens, skippable: what yesman does · "it weighs wording,
  it is not advice" · 25 free questions, then 10,000 for €4.99.
- Maybe-flow polish: the recompute path must feel like the same card, not a new
  question.
- Manual topic override sheet (topic label on the answer card).
- Settings: haptics (exists), questions left, privacy policy, version.
- Error catalogue: no network, timed out, rate limited, quota empty, model error.
- Accessibility pass + Reduce Motion.
- Tests and CI from §2B.

**Exit:** a first-time user can go from install to answer without help; every
failure state has words; VoiceOver can reach every control.

### Phase 4 — Store presence (2–3 days)

- Screenshots: 6.9" and 6.5", dark, three to five frames — ask screen, a yes
  answer with bars, a maybe with "add more context", history.
- Metadata: name, subtitle (*"one number, three checks"*), description, keywords,
  category (Utilities), support URL, privacy policy URL.
- Review notes: what the app does, that it gives no advice, that 25 free
  questions exist for the reviewer, and that no account is needed.
- Age rating questionnaire; export compliance; App Privacy answers.
- TestFlight: internal first, then an external group of 10–20 people for a week.

**Exit:** TestFlight build with no P0 bugs, crash-free sessions in the beta
group, Store listing ready.

### Phase 5 — Submission and launch (1–2 weeks calendar)

- Submit; expect one rejection round (most first submissions get one).
- Phased release over 7 days; watch support mail and the Worker error rate.
- Tag `v1.0` in git; write the changelog.

**Exit:** the app is live and the purchase works for a real user with real money.

---

## 4. Release checklist

**App Store Connect**

- [ ] Bundle id registered (`com.hlibkyba.yesman` or a final one)
- [ ] App record, category, age rating
- [ ] IAP product created, priced, localized, ready to submit
- [ ] Paid apps agreement, banking, tax
- [ ] Screenshots 6.9" + 6.5"
- [ ] Description, subtitle, keywords, support URL
- [ ] Privacy policy URL live
- [ ] App Privacy answers (user content sent to a processor; no tracking)
- [ ] Export compliance answered
- [ ] Review contact and notes

**Technical**

- [ ] No API key in the binary
- [ ] Quota survives reinstall
- [ ] Purchase + restore verified in sandbox
- [ ] Offline, 429, timeout, empty quota all have words
- [ ] `PrivacyInfo.xcprivacy` present with the `UserDefaults` reason
- [ ] Version/build numbers bumped; icon and launch screen correct
- [ ] Crash-free in TestFlight over a week

**Legal**

- [ ] Privacy policy published
- [ ] "Not advice" disclaimer in onboarding and About
- [ ] No claims that could read as medical, legal or financial advice

---

## 5. Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Proxy quota and StoreKit entitlement drift apart | Paid users blocked or free questions | One source of truth (Worker); client never decides entitlement |
| App Review rejects the one-time "10,000 questions" as a disguised consumable | Blocks release | Keep it a non-consumable unlock; if rejected, switch to a consumable pack (same Worker code) |
| Questions touching health/law/money read as advice | Rejection, or real harm | Onboarding disclaimer, careful copy, `fits` guard, no advice wording anywhere |
| Jev price or version changes | Margin, behaviour | Pin the version; price is a constant in one place; budget for 2× |
| Ukrainian is the softest language (13/18 decisive vs 17/18 en) | More "maybe" for the core audience | Already handled by the maybe flow; measure after launch |
| One device drains quota/key via a leaked build | Small money, but noisy | Rate limit per device, daily global cap, Keychain identity |
| No tests, one developer, no CI | Regressions ship | Phase 0–3 include the minimum test set and CI |
| iOS 17 minimum with iOS 27 SDK | Untested on the oldest supported version | Test on an iOS 17 simulator runtime before submission |

---

## 6. Decisions needed before Phase 1

1. **Bundle id** — `com.hlibkyba.yesman` stays, or a domain-based one?
2. **Apple Developer account** — active and paid, and which Team ID?
3. **Proxy host** — `*.workers.dev` (free, ugly) or a custom domain (needed for a
   credible privacy policy URL and future email)?
4. **Privacy policy hosting** — GitHub Pages in this repo, or a small site?
5. **Price** — €4.99 / 10,000 confirmed? Top-up pack +5,000 / €2 in v1 or later?
6. **Custom mode** — gone for good, or returning after launch?
7. **App Attest** — skip for v1 (simple device id) or invest a week in attestation?

---

## 7. Definition of Done for v1.0

A stranger installs yesman, understands what it does in ten seconds, asks three
questions, sees honest bands, buys 10,000 more for €4.99, restores the purchase
after reinstalling, reads a privacy policy that matches reality, and never sees
a raw error or an API key.
