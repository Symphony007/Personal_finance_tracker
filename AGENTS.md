# AGENTS.md — Rules for any AI coding agent working on Koshya

Koshya is a private, local-first personal finance app for Android, built with **Flutter and Dart**.
The product owner is learning to build apps. Explain what you do in plain language, and never rush.
The development machine is Windows. Android Studio is NOT installed; the Android SDK is installed from
the command-line tools. Do not tell the owner to use Android Studio.

The repository root is the `koshya` folder itself (the Flutter project, `docs/` and this file are all directly inside it).

## Read first, in this order
1. `docs/KOSHYA_PROJECT_BRIEF.md` — product requirements (source of truth for WHAT).
2. `docs/KOSHYA_HLD.md` — architecture, data model, financial rules (source of truth for HOW).
3. `docs/KOSHYA_DESIGN_SYSTEM.md` — tokens and component specs (source of truth for LOOK values).
4. `docs/KOSHYA_DESIGN_GUIDELINES.md` — rules for motion, spacing, typography, components, accessibility and
   performance (source of truth for design RULES; MUST rules are never broken).
5. `docs/KOSHYA_ROADMAP.md` — phases. Work on ONE phase step at a time.
6. `docs/KOSHYA_SETUP_WINDOWS.md` — how the environment is set up (read it before debugging tooling).

`docs/design/` holds Figma screenshots. They are a visual reference only. If a screenshot conflicts with
the design-system document, the document wins. If the design system and the guidelines disagree, the
guidelines' MUST rules win; report the conflict.

## Hard constraints (never break these)
- **Zero cost.** No paid APIs, hosting, databases, AI services, subscriptions or usage-based billing.
- **Offline and private.** The app makes no network requests. No analytics, no crash-reporting SDKs, no
  remote fonts (never use the `google_fonts` package's runtime download), no remote images. Fonts and
  assets are bundled. The release manifest must not request the INTERNET permission.
- **Ask before adding any dependency.** State its name, licence, what it does, why it is needed, and its
  maintenance status on pub.dev. Prefer the Flutter and Dart teams' own packages and fewer dependencies.
- **Android only.** Do not add iOS-specific work. Keep code platform-neutral where it costs nothing, but
  do not spend effort on other platforms.
- **Do not use Android Studio-only steps.** Everything must work from the command line and the editor.

## Financial integrity (never break these)
- Money is an **integer number of paise** everywhere (storage, domain, tests), held in the `Money` type.
  Never use `double` for money. All parsing and formatting goes through `lib/domain/money.dart`.
- Money spent and money received are never merged into one total. Follow the reporting table in the HLD.
- Never invent, silently modify, or silently delete a financial record. Deletes are soft deletes with undo.
- Every multi-step write runs in a single database transaction.
- Pending (detected, unconfirmed) items are stored separately from confirmed transactions.

## Categories (never break these)
- The category table starts EMPTY. No seeded categories. No default "Other".
- A category is created only when the user saves a transaction that uses it.
- If a category cannot be inferred with confidence, the transaction is saved as "Needs category"
  (`category_id` is NULL). Never fabricate a category.
- Avoid duplicates and near-duplicates (see the suggester spec in the HLD).
- Renaming, archiving or deleting a category must never damage history (see the HLD).

## Code standards
- Dart null safety, `flutter_lints`, and `flutter analyze` must be clean. Format with `dart format`.
- Layers: `lib/domain` is pure Dart (no Flutter imports) and fully unit tested; `lib/data` talks to the
  database through repository interfaces; `lib/features` holds screens and providers; `lib/ui` holds the
  design system. Screens never run SQL.
- No hard-coded colours, font sizes, spacing or radii in screens or components. Use the tokens in
  `lib/ui/tokens`. Minimum text size 12. Minimum touch target 48x48.
- **Design guidelines are binding.** In particular: no animation longer than 300 ms including delays; exits
  are 60-75% of the entry duration; only transform and opacity animate continuously; money values never
  count up; reduce-motion is honoured; no deprecated Flutter APIs (deprecation warnings are errors); use the
  modern components listed in the guidelines, never the dated ones. Check the review checklist (guidelines
  section 14) before reporting a screen as done.
- **Preview parity:** every screen must also run through `lib/main_preview.dart`, which uses in-memory
  repositories and demo data ("Fresh install" and "Lived-in"). Do not put anything in a screen that only
  works with the real database, the secure storage or other native plugins unless it is behind an
  interface that the preview can replace.
- Keep changes small and focused. Do not refactor unrelated code.
- Do not invent files, functions, packages, APIs or completed functionality. If something is unknown, say so.

## Workflow for every task
1. Restate the task and say which roadmap step it belongs to.
2. For anything larger than a small edit, write a short plan and WAIT for approval.
3. Implement in small steps.
4. Run `dart format .`, `flutter analyze` and `flutter test`. Fix what you broke.
5. Hot reload is available; use it rather than restarting the app when possible.
6. Finish with a report in exactly this format:
   - **Done:** what now works.
   - **Not done / uncertain:** honest gaps.
   - **How to test:** numbered steps for the phone, and for the Chrome preview where relevant.
   - **Decisions or risks:** anything the owner should confirm.
7. Update `docs/DECISIONS.md` when a significant decision is made. Never present an unapproved
   recommendation as settled.

## Stop and ask when
- A requirement is ambiguous or two documents disagree.
- A change would be hard to reverse: schema changes after Phase 2, deleting data, new dependencies, a change
  of the Android application ID or signing key.
- Anything touches permissions, `AndroidManifest.xml`, native Kotlin code, SMS, notifications, files outside
  the app, or the network.
