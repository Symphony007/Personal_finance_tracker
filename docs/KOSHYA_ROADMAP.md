# Koshya — Roadmap (Flutter edition)

Rules of the road
- One phase at a time, one step at a time. Finish, test on your phone, commit, then move on.
- Every step ends with the agent's report: **Done / Not done / How to test / Decisions or risks**.
- You approve at the end of each phase. Nothing moves to the next phase without your OK.
- Effort is relative: **S** small, **M** medium, **L** large. Real time depends on your pace and the AI tool's free quota.
- If the AI tool's free quota runs out, you can wait for the reset or continue with any other agent or editor: the rules and plans live in the repo, not in the tool.

---

## Phase 0 — Environment, proof and repo (you, with the setup guide)
**Goal:** the toolchain works end to end without Android Studio, and the project documents are in the repo.
**Effort:** M (mostly downloads and one-time setup)

Steps (details in `KOSHYA_SETUP_WINDOWS.md`)
1. Install Git, a JDK, the Flutter SDK, the Android command-line tools, then the SDK components with `sdkmanager`.
2. Run `flutter doctor -v` until the Android toolchain is green (an "Android Studio not found" warning is expected and fine).
3. Connect your phone (USB debugging) and mirror it with scrcpy.
4. Install Antigravity's Dart and Flutter extensions.
5. Create the project, run it on the phone with hot reload, run it in Chrome.
6. **Proof gate:** build a release APK of the blank app and install it on your phone with `adb install`.
7. Put the docs, `AGENTS.md` and Figma screenshots in the repo. First Git commit.

**Done when:** the starter app opens on your phone with hot reload, opens in Chrome, the release APK installs, and the agent can read the docs.
**If the gate fails:** stop and tell me the exact error. That is the point at which we decide whether to install Android Studio just once as a toolbox, or find another fix. Nothing else starts until this passes.

---

## Phase 1 — Foundations
**Goal:** the invisible parts that everything else stands on.
**Effort:** M

Steps
1. **Clean the starter.** Remove the counter demo. Create the folders from HLD section 13. Set up `flutter_lints` and set `deprecated_member_use` to `error` in `analysis_options.yaml`. `flutter analyze` and `flutter test` must pass.
2. **Tokens, fonts, theme.** `lib/ui/tokens/`; bundle Geist and Instrument Serif (verify they contain the ₹ sign and a true minus); motion tokens with separate enter and exit durations (nothing over 300 ms); a development-only "design system" screen showing colours, type scale and components in every state at 100% and 200% text size. Review `KOSHYA_DESIGN_GUIDELINES.md` with the owner at the end of this phase.
3. **UI kit.** Button, Chip, Segmented control, Input, ListRow, Card, EmptyState, Skeleton, Toast, AmountText. Match the design-system document.
4. **Navigation shell and two entry points.** Four tabs with the floating tab bar and a centre add button opening an empty sheet. `lib/main.dart` for the real app; `lib/main_preview.dart` for Chrome with a built-in phone frame and a "Fresh install / Lived-in" switch.
5. **Spikes (each ends with "works" or a fallback):**
   a. Drift with SQLite3 Multiple Ciphers (encrypted) on your phone and in tests (encrypted from first creation).
   b. Bottom sheet and floating tab bar smoothness on the weakest phone you have.
6. **Money.** `money.dart` (parse, format, add) with thorough tests, including Indian grouping and 2-decimal limits.
7. **Database.** Schema v1, migrations, repository interfaces, Drift repositories, in-memory repositories, constraint tests.

**Done when:** the shell looks right on your phone and in Chrome, tests pass, the database is encrypted and a dev screen can create and read a transaction.
**You approve:** the look of the UI kit against your Figma, and HLD items D11, D12, D13.

---

## Phase 2 — Transaction core *(UI & core screens ported in v5, 2026-12-23; approved 2026-12-23)*
**Goal:** record and review money, with categories that grow from use.
**Effort:** L

Steps
1. **Add transaction (Spent and Received).** Amount keypad, date, Cash or UPI, description, Save, toast. *(Done)*
2. **Category selection (replaces removed suggester).** Manual-only category selection (no suggestions, vocabulary, or hint learning; overrides HLD D8/7.3); 15 Spent-only ready-made choices (created only on Save) + 15 custom tinted PNG icons. *(Updated 2026-12-24)*
3. **Category row in the Add sheet.** Ready-made Spent choices, quick chips (most recent and frequent first), "All categories" picker with search, "+ New" with icon picker (default `'tag'`), Needs category state. *(Updated 2026-12-24)*
4. **Activity.** Grouped flat list (`KTxRow`), search, filters, empty and static loading states, sticky `"12 Nov"` headers. *(Done)*
5. **Transaction detail.** View, category edit, Edit button, immediate soft delete with 6 s Undo toast (no DeleteSheet). *(Done — merged to `main`)*
6. **Home.** Greeting, month switcher, serif hero amount (`InstrumentSerif 76` w/ `Geist` fallback for `₹`), sparkline w/ projection & scrub, Received/Net `KCountUp`, quick actions, conditional `"N to review"`, flat `Recent` 5 rows. *(Done)*
7. **Reporting domain (`MonthlySummary`)** with integer-paise HLD 7.1 rules. *(Done — verified HLD 7.1, edge cases, and InMemory/Drift parity)*

**Done when:** from a fresh install you add an expense, optionally pick one of the 15 ready-made Spent choices (or create a custom one with an icon) and it saves atomically; leaving no category saves as "Needs category"; nothing is lost on app restart.
**You approve:** the Add flow feel (the most important screen) and the custom category icons.

---

## Phase 3 — Insights *(Done & approved 2026-12-23)*
**Goal:** clear daily, monthly and category understanding.
**Effort:** M

Steps
1. Month switcher with first-record bound and disabled arrows. *(Done — appends year when crossing years)*
2. Daily bar chart, tap to select a day, accessible labels, future days as muted bars. *(Done — amounts/upcoming in Semantics labels, faint 2 dp future dashes)*
3. Spent and Received toggle, three tiles, "By category" bars including "Needs category". *(Done — separate income categories, tap opens Activity filtered to exact matching records including linked refunds)*
4. "Small spends" card (under ₹50) with neutral wording; one neutral comparison card. *(Done — button opens Activity with removable `Under ₹50` chip; same-day integer comparison hidden when insufficient data)*
5. Empty states and tests with very little data and very large data. *(Done — empty, 1-record, 5,000-record perf, `₹99,99,99,999.99`, 200% scale, and Drift/InMemory filter-sum parity tests)*

**Done when:** numbers on Insights equal what you compute by hand for a month of real data.
**You approve:** the chart readability and wording.

---

## Phase 4 — Completeness *(Done & approved 2026-12-24)*
**Goal:** everything in v1's scope, safely.
**Effort:** L

Steps
1. **Accounts and transfers.** Cash and UPI accounts, balances, transfer sheet, transfers excluded from Spent and Received. *(Done & approved 2026-12-23)*
2. **Refunds and voiding.** Link a refund to its expense; mark a payment as failed or reversed. *(Done & approved 2026-12-23)*
3. **Category management.** Rename, archive, merge, safe delete (HLD 7.2). *(Done & approved 2026-12-24 — merged to `main`)*
4. **Onboarding and profile.** Splash, 3 slides, create profile. *(Done — persisted name and `onboarding_completed` in `koshya_prefs.json` before `runApp` with existing-install skip)*
5. **App lock.** PIN (salted hash), biometrics, auto-lock, lockout delay. *(Done & approved 2026-12-24 — merged to `main`)*
6. **Backup and restore.** Encrypted export and import with a preview and atomic restore. *(Done & approved 2026-12-23 — moved to front of Phase 4; Argon2id + AES-256-GCM `.koshya`)*
7. **Privacy and About screens** with the honest limits. *(Done & approved 2026-12-24 — merged to `main`)*

**Done when:** a backup from one install restores correctly on another; deleting a used category never loses a transaction.
**You approve:** refund and transfer behaviour on realistic examples.

---

## Phase 5 — Hardening and friends' build
**Goal:** reliable enough for other people's real money.
**Effort:** M

Steps
1. **Data integrity pass.** Database health check, migration test from every earlier schema, kill the app mid-save. *(Done & approved 2026-12-24 — merged to `main`)*
2. **Performance pass** on the weakest phone: add-sheet open time, list scrolling, chart. *(Built on `feat/phase5-step2-3-perf-a11y` awaiting owner test)*
3. **Accessibility pass:** TalkBack, large font, contrast check. *(Built on `feat/phase5-step2-3-perf-a11y` awaiting owner test)*
4. **Privacy audit:** list the APK's permissions, confirm no network access, Auto Backup off, no sensitive logs.
5. **Signing.** Create a real signing key with `keytool`, keep it outside the repo, back it up in two places, configure release signing. Losing this key means friends cannot update without uninstalling and losing their data.
6. **Build the friends' APK** with `flutter build apk --release` (consider `--split-per-abi` for smaller files) and share the file.
7. **Friends' beta:** 2–3 friends, a short feedback list, a "how to back up" message.

**Done when:** no known data-loss bugs; friends can install and use it; each has a separate private profile.
**You approve:** who receives the app. Store release is not part of this phase (it costs money and needs your approval).

---

## Phase 6 — Intelligence (Stage 3 of the brief)
**Goal:** helpful, transparent assistance without breaking privacy or cost.
**Effort:** L, and research-heavy

Steps
1. **Insights engine (local):** recurring patterns, frequent small purchases, unusual changes. Neutral wording; observed pattern and assumption always separated.
2. **Smart Detection research gate.** Verify the Android permission model for SMS and for notification access (including restrictions on sideloaded apps), existing maintained packages, and Play Store policy. Write the findings in `docs/DECISIONS.md` and get your approval before any code.
3. **Detection pipeline and Review Inbox** (HLD section 12), Android only, opt-in, using a Kotlin component in `android/` behind a platform channel.
4. Share-sheet import of a message and statement import as fallbacks.

**Done when:** a detected alert becomes a pending item, you confirm it, and only then it counts.
**You approve:** the permission wording and the research findings first.

---

## Phase 7 — Future (not committed)
Budgets and goals; wealth and net worth; investments; cloud sync (only if it can stay free and private); iOS and desktop; store release (costs money, needs your approval). *(Dark-only theme shipped permanently on 2026-12-23; Light mode and appearance picker removed.)*

---

## Working with the AI agent

- Start a **new conversation for each phase step**, and begin by telling it to read `AGENTS.md` and the five documents.
- Ask for a **plan first** on anything bigger than a small edit; approve it, then let it build.
- After each step: check the Chrome preview, then your phone, follow the "How to test" list, then **commit** with a clear message.
- Show the agent a **screenshot** next to the Figma image when something looks off, and say exactly what differs.
- Never accept "done" without the report format, a clean `flutter analyze` and passing tests.
- Keep `docs/DECISIONS.md` updated; it is the project's memory.
