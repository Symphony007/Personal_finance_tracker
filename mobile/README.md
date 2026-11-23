# FinTrack Mobile (Layer 1)

A single-user, mobile-first, local-first Progressive Web App (PWA) for personal finance tracking.

## Core Features (Layer 1)
- **Spending Screen:** Month hero number (total spent in integer paise), "vs last month" same-elapsed-days comparison, cumulative spending trend line (Day 1 to end of month), category stacked bar and ranked breakdown, transactions grouped by day.
- **Add / Edit Bottom Sheet:** Amount first and auto-focused, optional note, auto-guessed category with selectable chips, date picker with "Today" and "Yesterday" quick buttons, UPI/Cash toggle, "Save and add another" multi-entry flow, clear inline validation.
- **Undo Deletion:** 5-second undo toast replaces instant deletion; all touch targets are at least 44px tall.
- **Local-First & Offline:** Powered by an offline service worker (`vite-plugin-pwa`) and Web App Manifest; requests persistent storage on first load via `navigator.storage.persist()`.
- **Private Data Management:** Export all data as validated JSON, import backups with strict version & schema validation, reset learned category rules, and clear all data.
- **Honest Design:** No AI labels, no fake status messages, dark color-scheme, accessible solid colors (>= 4.5:1 contrast), dark scrollbar, and honors `prefers-reduced-motion`.

## Architecture
Core logic is decoupled from React and browser DOM into pure, testable TypeScript modules in `src/modules/`:
- `money.ts`: Integer paise parsing and formatting (never floats, handles ₹1.15, ₹19.99, ₹1,250.50 exactly).
- `categorize.ts`: Automatic category guessing and user correction learning.
- `stats.ts`: Monthly totals, same-elapsed-days comparisons, and cumulative trend series.
- `storage.ts`: `StorageEngine` interface with a `LocalStorageEngine` implementation, plus backup export/import validation.
- `reference/`: Archived Home, Portfolio, Insights, and live-price prototype code preserved for future layers.

## Setup & Running

### Requirements
- Node.js 18+ (tested on Node 22/24)
- npm

### 1. Install Dependencies
```bash
cd mobile
npm install
```

### 2. Run Tests (Vitest)
```bash
cd mobile
npm test
```
Runs the Vitest suite covering paise math, category learning, elapsed-day comparisons, and backup validation.

### 3. Start Development Server
```bash
cd mobile
npm run dev
```
Open [http://localhost:5173/](http://localhost:5173/) in your browser.

### 4. Testing on a Mobile Phone over Wi-Fi
To test directly on your phone over the local network:
```bash
cd mobile
npm run dev -- --host
```
1. Look at the terminal output for the Network URL (e.g. `http://192.168.X.X:5173/`).
2. Make sure your phone is connected to the same Wi-Fi network as your computer.
3. Open the Network URL in Chrome, Safari, or your preferred mobile browser.
4. (Optional) In Chrome on Android tap **"Add to Home screen"** or in Safari on iOS tap **Share &rarr; "Add to Home Screen"** to install it as a standalone PWA.

### 5. Production Build
```bash
cd mobile
npm run build
```
Generates production assets, the web app manifest, and offline service worker in `mobile/dist/`.
To preview the production build:
```bash
npm run preview
```
