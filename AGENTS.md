# AGENTS.md — how to work in this repo

Instructions for coding agents (and humans) working on yesman. The product and
the engine are described in [`BRIEF.md`](BRIEF.md), the release plan in
[`ROADMAP.md`](ROADMAP.md), and the visual system in
[`design-language.md`](design-language.md).

---

## Build and run

```bash
xcodegen generate            # after adding or deleting any Swift file
xcodebuild -project Yesman.xcodeproj -scheme Yesman \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

- The API key for local builds lives in `Config/Secrets.xcconfig` (gitignored).
  Never print it, commit it, or paste it into an issue.
- Debug launch arguments preset the flow: `-demo`, `-maybe`, `-oracle`, `-menu`,
  `-history`, `-store`.
- Thresholds and every question wording live in `Yesman/Models/Taxonomy.swift`.
  Do not hardcode them anywhere else.

---

## Issue policy

The tracker is the project's memory. Agents use it for everything they **do not
fix in the same change**.

### When to open an issue

Open one when you:

1. find a bug or a gap and **do not fix it now** (it is out of scope for the
   current task, or needs a product decision);
2. deliberately defer work — a `shortcut:` or a stub with a known limit;
3. hit a risk you cannot resolve (an external dependency, a store policy, a
   measurement that invalidates a decision);
4. make a change that creates follow-up work somewhere else (client ↔ proxy,
   design ↔ code, docs).

### When not to

- You fix it in the same change — just fix it and say so in the commit.
- It is already tracked — **search first**:
  `gh issue list --search "keyword" --state all`.
- It is a question about the product — ask the user, do not file an issue.
- It is cosmetic nitpicking inside the task you were given.

### How to open one

```bash
gh issue create \
  --title "[Area] Short imperative title" \
  --label ios --label priority-medium \
  --body "$(cat <<'EOF'
Context
What is wrong or missing, and where (file:line or doc section).

Why it matters
What breaks or what the user/reviewer will notice.

Scope
The smallest set of changes that resolves it. Out-of-scope notes go here too.

Acceptance
Testable statements — how a reviewer knows it is done.

Ref: ROADMAP.md §…, issue #…
EOF
)"
```

Rules for the body:

- **One issue = one shippable outcome.** Do not bundle unrelated fixes.
- Always include acceptance criteria; "fix the bug" is not one.
- Reference files by path and line, docs by section.
- **Never paste** API keys, `.env` contents, real user text, or personal data.

### Labels

| Label | Meaning |
|---|---|
| `release-blocker` | v1.0 cannot ship without it |
| `priority-high` | on the critical path, do next |
| `priority-medium` | important, not blocking |
| `ios` | SwiftUI client |
| `backend` | Worker, API, quota |
| `storekit` | purchase, App Store Connect |
| `release` | submission, privacy, signing |
| `design` | UI, UX, onboarding |
| `documentation` | docs only |
| `accessibility` | barriers for people with disabilities |
| `bug` / `enhancement` | GitHub defaults, use when they fit |

Pick one priority plus one or two areas. Do not invent new labels without
asking.

### Linking code to issues

When code carries a known limit or a deferred fix, leave a one-line comment with
the issue number:

```swift
// shortcut: quota is local until the Worker lands, see #1
```

Anyone reading the line must be able to find the reason and the plan.

### Closing

- Close an issue only when its acceptance criteria are met, and name the commit:
  `gh issue close 12 --comment "Fixed in <sha>"`.
- If a fix is partial, comment with what remains and keep it open.
- Never delete an issue to make the list look clean. If something is rejected,
  close it with a reason.

---

## Definition of done for a change

1. `xcodegen generate` when files were added or removed, and the build passes.
2. No secret, no generated file and no design reference in the diff.
3. If thresholds, request shape, wording, or the taxonomy changed — re-run
   `eval/` and say what moved.
4. If the change touches the design system, update `design-language.md` in the
   same commit.
5. Related issue closed with the commit, or a new one filed for what was
   deferred.

---

## Repo conventions

- **Zero third-party dependencies** in the iOS app. If a dependency seems
  necessary, open an issue and argue for it first.
- The Xcode project is generated: never edit `Yesman.xcodeproj`, never commit it
  or the generated `Yesman/Info.plist`.
- Product decisions live in `BRIEF.md`; if code and brief disagree, the brief
  wins until it is changed on purpose.
- The app speaks English. The user's question may be in any language; never
  translate it before sending it to the model.
- Do not log the situation or question text, anywhere, ever.
