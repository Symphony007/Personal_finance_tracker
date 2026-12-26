# Koshya

Private, offline-first personal finance app for Android, built with **Flutter** and **Dart**.

From the Sanskrit word *Kosha* — a treasury or sheath that keeps what matters safe.

Koshya has no accounts, no cloud sync, no analytics, no ads, and **no `INTERNET` permission** in the release APK. All records stay encrypted on your phone.

---

## Download (Android)

Latest tagged version: **[v1.0.1](https://github.com/Symphony007/Personal_finance_tracker/releases/tag/v1.0.1)** · [All releases](https://github.com/Symphony007/Personal_finance_tracker/releases)

| Architecture | File | Size | SHA-256 |
|---|---|---|---|
| **arm64-v8a** *(recommended — most modern phones)* | [Koshya-1.0.1-arm64.apk](https://github.com/Symphony007/Personal_finance_tracker/releases/download/v1.0.1/Koshya-1.0.1-arm64.apk) | 24.94 MB | `A1F37506F14FB9CB760A0C59DC1F8BA742BB8281C85BFF5BE4B498D7652629D3` |
| **armeabi-v7a** *(older 32-bit phones)* | [Koshya-1.0.1-armv7.apk](https://github.com/Symphony007/Personal_finance_tracker/releases/download/v1.0.1/Koshya-1.0.1-armv7.apk) | 22.95 MB | `70307D83BEFACAE20B8EEEA12EB16C5275CAEAF7303951E5A619BF75A8434604` |

- **Requirements:** Android 7.0+ (API 24); target SDK 36.
- **Package ID:** `dev.deep.koshya` (debug/preview builds use `dev.deep.koshya.debug` as **Koshya Dev**, so they install side-by-side without touching real data).
- **Upgrading:** `v1.0.1` (`versionCode` `2002` / `1002`) is signed with the same release certificate as `v1.0.0`, so installing it over `v1.0.0` preserves all encrypted data.
- **Sideloading note:** If you install the APK directly, Android will ask you to allow installation from your browser or file manager. You can verify integrity against the SHA-256 hash above before installing.

> **Note:** The direct download links above require attaching `Koshya-1.0.1-arm64.apk` and `Koshya-1.0.1-armv7.apk` to the [`v1.0.1` GitHub Release](https://github.com/Symphony007/Personal_finance_tracker/releases/tag/v1.0.1) (APKs are kept out of git via `.gitignore`).

---

## Screenshots

Captured from sample mode (`Koshya Dev`):

| Home | Activity | Insights | Add transaction |
|---|---|---|---|
| ![Home](docs/ui_inventory/screenshots/11_home_sample_top.png) | ![Activity](docs/ui_inventory/screenshots/14_activity_sample_top.png) | ![Insights](docs/ui_inventory/screenshots/22_insights_sample_spent_top.png) | ![Add transaction](docs/ui_inventory/screenshots/29_add_sheet_spent_filled.png) |

---

## Features

- **Accurate money handling:** Stored and calculated strictly as integer paise (`Money`), never floating-point `double`. Indian digit grouping, `₹` symbol, true minus (`−`), and paise shown only when non-zero.
- **Separate totals:** Spent, Received, and Net are never merged ambiguously; Transfers never count in Spent, Received, or Insights; Refunds reduce net Spent in the month they arrive under the original expense's category.
- **Four-tab dark editorial UI:** Swipe or tap between **Home**, **Activity**, **Insights**, and **More**, with a floating glass tab bar and dedicated numeric keypad inside the Add sheet.
- **Instant Activity filtering:** Filter by All, Spent, Received, Transfers, Period, Category, Needs category, Small spends, and search (note, category, or amount) without skeleton flashes or stale rows.
- **Accounts & transfers:** Default Cash and UPI accounts plus custom accounts, opening balances, archiving, and transfers between accounts.
- **Refunds & failed/reversed entries:** Partial or full linked refunds capped at the original expense, plus void/unvoid marking with linked-record protection.
- **Manual categories:** Category table starts empty (no seeded categories and no default "Other"). Offers 15 Spent and 4 Received ready-made choices created only when saved; rename, change icon, merge, archive/restore, and safe delete with reassignment.
- **Safe deletes:** Transactions soft-delete immediately with a 6-second **Undo** toast.
- **Encrypted backup & restore:** Export and restore versioned `.koshya` backups encrypted with Argon2id + AES-256-GCM to any location you choose (no unencrypted temp file).
- **App lock:** Off by default. Optional 6-digit PIN (salted Argon2id hash in Android Keystore) plus optional biometric unlock, 30-second background lock, cooldown, and hide-in-recents (`FLAG_SECURE`).
- **Data health & recovery:** Read-only database health check under **More > About Koshya**, plus safe recovery screens that never overwrite or delete an unreadable database file.
- **Try sample data:** Explore an isolated in-memory 2–3 month dataset from **More** without touching real data, preferences, keys, or app lock.

---

## Privacy & Permissions

- **No network access:** Release builds omit `android.permission.INTERNET`.
- **Encrypted storage:** SQLite database encrypted with **SQLite3 Multiple Ciphers (`sqlite3mc`)** using a random 256-bit key stored via `flutter_secure_storage` (Android Keystore).
- **Backups blocked from cloud/transfer:** `android:allowBackup="false"`, plus Android 12+ `dataExtractionRules` and legacy `fullBackupContent` excluding app data from cloud backups and device-to-device transfers.
- **Release APK permissions:**
  - `USE_BIOMETRIC` / `USE_FINGERPRINT` — optional biometric unlock for app lock.
  - `ACCESS_NETWORK_STATE` / `WAKE_LOCK` — added transitively by Media3 (`video_player`) for the bundled cold-start intro clip (`assets/splash_intro.mp4`); the app itself never makes network requests.
  - `dev.deep.koshya.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` — standard AndroidX internal receiver permission.
- **Bundled assets only:** `Geist` (`400`, `500`, `600`) and all category icons are bundled locally (no runtime font or image downloads). SIL OFL licence text ships in `assets/fonts/licenses/`.

See **More > Privacy & honest limits** inside the app for full details and honest limitations (for example, an already-unlocked or rooted device, or losing a backup passphrase).

---

## Building from Source

### Prerequisites

- Flutter **3.50.2** (Dart `^3.14.2`)
- Android SDK command-line tools (Android Studio is not required)
- JDK 21 (for release builds / `keytool`)

### Run locally

```powershell
# Install dependencies
flutter pub get

# Run static analysis and tests
flutter analyze
flutter test

# Run the isolated in-memory preview app (installs as "Koshya Dev")
flutter run -t lib/main_preview.dart
```

### Build signed release APKs

Release builds require a local `android/key.properties` file (gitignored) pointing to your signing keystore with `storePassword`, `keyPassword`, `keyAlias`, and `storeFile`. Builds fail explicitly if it is missing rather than falling back to the debug key.

```powershell
flutter build apk --release --split-per-abi
```

Output APKs are written to `build/app/outputs/flutter-apk/` (`app-arm64-v8a-release.apk`, `app-armeabi-v7a-release.apk`, `app-x86_64-release.apk`).

---

## Project Documentation

- [Project Brief](docs/KOSHYA_PROJECT_BRIEF.md) — product scope and requirements
- [High-Level Design](docs/KOSHYA_HLD.md) — architecture, schema, financial rules, backup format
- [Design System](docs/KOSHYA_DESIGN_SYSTEM.md) — colour, typography, spacing, glass & motion tokens
- [Design Guidelines](docs/KOSHYA_DESIGN_GUIDELINES.md) — binding UX, accessibility, and performance rules
- [Roadmap](docs/KOSHYA_ROADMAP.md) — phased milestones
- [Decisions](docs/DECISIONS.md) — recorded architectural and product decisions
- [Agent Guide](AGENTS.md) — repository rules and constraints

---

## Fonts & Third-Party Licences

Open-source licences for all packages and the bundled **Geist** font (SIL Open Font License 1.1, in `assets/fonts/licenses/`) are available inside the app under **More > About Koshya > Open-source licences**.
