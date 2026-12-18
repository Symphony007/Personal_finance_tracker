# Koshya — Decisions Log

This file records owner-confirmed decisions, rule clarifications, and permanent project choices.

---

## 2026-12-17 — Permanent Android Application ID & Confirmed HLD Items

- **Android Application ID (`dev.deep.koshya`):** Confirmed permanent for Koshya (`--org dev.deep --project-name koshya`). Must not be changed once builds are distributed, as Android requires the same application ID (and signing key) for in-place updates.
- **HLD D11 — Default accounts (Confirmed):** Every profile starts with two accounts, **Cash** and **UPI**, which the user can rename and add to. Every transaction belongs to an account.
- **HLD D12 — Refund treatment (Confirmed):** Refunds reduce net **Spent** in the month the refund arrives (attributed to the original expense's category) and never count as **Received**. The daily chart shows gross expenses with a separate "Refunds" line explaining the difference.
- **HLD D13 — Android Auto Backup disabled (Confirmed):** `android:allowBackup="false"` is set in `android/app/src/main/AndroidManifest.xml` so Android does not copy app data to Google cloud backup. Moving to a new device relies on the user's own encrypted `.koshya` backup file.

## 2026-12-17 — Design System & Guidelines Resolutions

- **Component size tokens (`KSize`):** Fixed component dimensions use named tokens on a 4 pt grid in `lib/ui/tokens/size.dart` (`S1`/`S2`).
- **Transaction delete UX (`U3`):** Soft-deleting a transaction uses an immediate **Undo** toast (6 s) without a confirmation sheet; confirmation sheets are reserved for destructive/irreversible actions such as deleting a category with transactions, restoring a backup, or erasing all data.
- **Typography (`hero`):** `48 / 56` (`height: 56 / 48`), capped at **130%** text scaling (`T4`); all other text styles scale up to 200%.
- **Money formatting (`F3`):** Indian digit grouping with `₹` and true minus (`U+2212`); paise shown only when non-zero (`₹450`, `₹450.50`) and never rounded away.
- **Surfaces:** Bottom sheets use fully opaque `surface`; the floating tab bar uses `surfaceFloating` (`#FFFFFF` at 92% opacity).
- **Centre Add button (`I3`):** Icon-only (`Add transaction` accessibility label), recorded as a documented exception to `I3`.
- **Analyzer rule (`X2`):** `deprecated_member_use: error` enforced in `analysis_options.yaml` from Phase 1, Step 1.
- **Typography — Instrument Serif glyph scope (Option 1):** Keep `InstrumentSerif` (`assets/fonts/InstrumentSerif-Regular.ttf`) for the splash wordmark, onboarding headlines, and the month title only; it is **never** used for amounts or any text that contains money (`Geist` passes `fontTools` checks for `U+20B9`, `U+2212`, and `tnum`, whereas `InstrumentSerif-Regular` lacks `U+20B9`). Set `fontFamilyFallback: ['Geist']` on `KText.serifDisplay` and `KText.serifMonth`.
- **Icons (`lucide_icons_flutter: 4.0.5`):** Approved and pinned at `4.0.5` (MIT package, upstream Lucide icons ISC; 160/160 pub points; published `2026-11-27`). Use `LucideIcons300` (`stroke-width="1.55"`, closest available weight to `1.75` vs `400`'s `2.0`), with `LucideIcons.forceCompileTimeTreeShaking()` in `main.dart` so release builds subset unused icon fonts.
- **Step 4 dependencies (pinned):** `go_router: 18.2.1` (BSD-3-Clause, 150/160 pub points, published `2026-12-14`), `flutter_riverpod: 3.5.0` (MIT, 140/160 pub points, published `2026-11-06`).
- **Chrome preview frame (`D19`, Option A):** Removed `device_preview: 3.0.0` because its `PreviewPlatformDispatcher` fails to compile on Flutter `3.50.2` (missing `PlatformDispatcher.resetInternalState`). Replaced with a small self-contained `393 × 852` rounded-rectangle frame in `lib/main_preview.dart` injecting `MediaQuery` padding (`59` top, `34` bottom) with the `Fresh install / Lived-in` switch outside the frame and no extra dependencies.
