# Personal Finance Tracker (React Native Android App)

React Native (Expo) rewrite of the personal finance tracker targeting Android devices via **Expo Go**.

Built with Expo SDK 58, Expo Router, bundled Geist fonts, SVG charts, gesture-driven bottom sheets, and an in-memory mock repository architecture.

> **Stage 1 Implementation:** Interface-only with mock data. Strictly **NO network calls**, **NO persistent disk writes** (no SQLite, no AsyncStorage, no file writes). All state is kept in memory and resets on app restart.

---

## Prerequisites

- [Node.js](https://nodejs.org/) (v20+)
- [Expo Go](https://play.google.com/store/apps/details?id=host.exp.exponent) app installed on your Android device (or an Android emulator)

---

## Setup & Running

### 1. Install Dependencies
```bash
cd native
npm install
```

### 2. Start Metro Development Server
```bash
npx expo start
```

### 3. Open in Expo Go on Android
1. Open the **Expo Go** app on your Android device.
2. Ensure your phone and development computer are connected to the **same Wi-Fi network**.
3. Tap **"Scan QR code"** inside Expo Go and scan the QR code displayed in your terminal.

#### Tunnel Fallback (Development-Only):
If your device cannot connect over local Wi-Fi or you are behind a strict router firewall, run Metro through an Expo cloud tunnel:
```bash
npm run tunnel
# or: npx expo start --tunnel ngrok
```

> ⚠️ **Warning (Development-Only)**: `npm run tunnel` routes development traffic through public endpoints. It is strictly intended for local development and testing in Expo Go. **NEVER use public tunnels once real or sensitive financial data exists on the device.**

---

## Verification & Commands

### Run Vitest Unit Tests
Executes test suite across money, categorization, stats, portfolio holdings, and insights modules:
```bash
npm test
# or: npx vitest run
```

### TypeScript Verification
```bash
npx tsc --noEmit
```

### Expo Doctor Health Check
Verifies Expo SDK dependencies, plugins, and environment sanity:
```bash
npx expo-doctor
```

### Android Production Export
Bundles assets and compiles the Hermetic Android JS bundle:
```bash
npx expo export --platform android
```

---

## Architectural Notes

- **In-Memory Data Repository**: All screens interact strictly through the `DataProvider` interface (`src/data/types.ts`) implemented by `MockDataProvider` (`src/data/MockDataProvider.ts`).
- **Money Representation**: Stored exclusively as integer paise (1 Rupee = 100 Paise). Formatted via `formatPaise()` with `en-IN` grouping and tabular numerals (`fontVariant: ['tabular-nums']`).
- **Theme & Motion Tokens**: Hardcoded styling is eliminated in favor of `src/theme/tokens.ts` (canvas, surfaces, typography, radii, touch targets >= 44dp) and `src/theme/motion.ts`.
- **Navigation**: Expo Router with custom floating pill tab bar (`Home`, `Spending`, `Portfolio`, `Insights`) and Android back button integration.
- **Demo Controls**: The **Profile** screen features a "Demo data" chip, a "Reset demo data" action (restores sample data), and a "Clear demo data" action (clears all lists to review empty states).

---

## 60 FPS Fluency Verification on Budget Android Devices

To verify 60–120 FPS performance on resource-constrained Android devices (e.g., MediaTek Helio, Snapdragon 6-series):

### 1. Zero UI Thread Latency Architecture
- **Zero JS Bridge Traffic in Gesture Loops**: All scrubbing (`TrendChart`) and swiping (`SwipeableExpenseRow`) run entirely on the native UI thread via Reanimated worklets. No `runOnJS` or `setState` is executed during pan gestures.
- **List Virtualization with Deterministic Dimensions**: `FlatList` implements exact `getItemLayout` (Day Headers = 36px, Expense Rows = 60px, Holdings = 60px). Even with the 2,000 transactions stress-test loaded from `Profile > Developer`, scroll remains locked at 60 FPS with `initialNumToRender={12}`, `windowSize={5}`, and `removeClippedSubviews={true}`.
- **Bound on Blur Surfaces**: At most two blurred surfaces render at any time (tab bar pill and modal sheet backdrop).
- **Component Memoization**: Rows are wrapped in `React.memo` with shallow equality checks to eliminate re-render churn.

### 2. Verification via ADB Graphics Diagnostics
Connect your Android device via USB with USB Debugging enabled, then reset and measure gfxinfo frames while scrolling the 2,000 transactions list:

```bash
# Reset gfxinfo stats
adb shell dumpsys gfxinfo <package_name> reset

# Scroll through the Spending list vigorously for 10-15 seconds, then dump metrics:
adb shell dumpsys gfxinfo <package_name>
```

Check the summary at the bottom of the output:
- **Janky frames**: Must be `< 2%` of total frames rendered.
- **90th / 95th / 99th percentile frame times**: Must be under `16.6ms` (or `8.3ms` for 120Hz displays).

### 3. Hermes Profile & Release Mode Verification
Always verify production-grade frame stability without Metro development overhead:
```bash
# Start in minified production mode without React DevTools overhead
npx expo start --no-dev --minify
```
