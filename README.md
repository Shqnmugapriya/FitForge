# FitForge — Workout Routine & Gym Logbook

**Forge Your Strength.**  
*Track. Train. Transform.*

- **College Project Number:** 12
- **Project Title:** Workout Routine & Gym Logbook – Mobile App
- **Platform:** Apple iPhone (iOS 17.0+, portrait-primary)
- **Framework Stack:** SwiftUI, SwiftData, Swift Charts, LocalAuthentication, Security (Keychain), CommonCrypto (PBKDF2-HMAC-SHA256)
- **Architecture:** Strict MVVM + Repository Pattern
- **Design Theme:** Denim Latte Adaptive Theme
- **Version:** 1.4

---

## Design Theme — Denim Latte

FitForge uses a premium dual-tone **Denim Latte** color palette with full adaptive appearance support.

| Role | Color |
|------|-------|
| Denim Blue (Primary Accent) | `#6386A5` |
| Latte Brown (Secondary Accent) | `#C6A58D` |
| Deep Denim | `#456B8A` |
| Light Denim | `#9AB9D4` |
| Light Beige | `#E9DBD0` |
| Deep Coffee | `#493326` |

### Appearance Modes

| Mode | Background | Card Surface | Primary Text | Secondary Text |
|------|-----------|-------------|-------------|----------------|
| **Dark** (default) | `#121416` | `#22262B` | `#F5F5F5` | `#A4ABB3` |
| **Light** | `#F8F6F3` | `#FFFFFF` | `#344657` | `#64748B` |
| **System Default** | Follows device setting | — | — | — |

Users can switch between Dark, Light, and System Default from **Settings → Appearance**. The selection persists across app launches via `UserDefaults`.

---

## Features

### 1. Offline-First Gym Logbook (SwiftData)

- Record strength training, duration-based cardio, and rest-day recovery entries.
- Full CRUD operations: create, view details, edit, update status (`Completed`, `Planned`, `Rest Day`), and delete with confirmation.
- Search by exercise name or muscle group, filter by muscle group, status, and date range, and sort newest/oldest first.
- All data stored locally on-device using Apple's SwiftData framework. No cloud sync, no external servers.

### 2. Local Smartphone-Style Application Lock

- **No email, password, or cloud account required.**
- **6-Digit PIN Lock** with animated indicator dots, circular keypad, weak-PIN rejection (`000000`, `111111`, `123456`, sequential/repeating digits), and shake feedback.
- **3×3 Pattern Lock** with smooth real-time drag tracking, automatic intermediate-node selection, minimum 4-dot validation (6+ recommended), and an accessible Tap Mode alternative.
- **Face ID / Touch ID** via `LocalAuthentication` with graceful fallback to PIN or Pattern.
- **Cryptographic Storage:** Salted PBKDF2-HMAC-SHA256 (`600,000` iterations, 32-byte random salt via `SecRandomCopyBytes`, off-main-thread derivation, constant-time comparison) stored in the iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`).
- **Escalating Persistent Lockouts:** 5 failed attempts → 30s; 6th → 60s; 7th+ → 300s (persisted in Keychain across relaunches).
- **Background Privacy:** Monitors `scenePhase` to show an opaque privacy overlay in the app switcher and auto-lock when backgrounded (without falsely locking during native biometric prompts).

### 3. Dashboard & Fitness Overview

- Context-aware greeting with current date and motivational tagline.
- Weekly goal progress ring with seven-day weekday indicators and remaining-days count.
- Compact fitness overview strip: total workouts, active days, sets completed, training volume, total duration, and current streak.
- Recent workout activity cards.

### 4. Progress Analytics & Exercise Breakdown

- **Training Insights** dynamic chart container with Activity / Volume / Duration metrics.
- **Time Range Selector:** Week, Month, All Time — all analytics update immediately.
- **Muscle Group Distribution** compact summary with proportional breakdown.
- **Exercise Breakdown** list with per-exercise session count, total volume, average weight, and improvement delta.
- **Individual Exercise Analytics** detail view: performance trend chart, heaviest weight (strength) or average duration (cardio), personal records, and exercise workout history.
- All analytics computed exclusively from saved SwiftData records using native **Swift Charts**.

### 5. Adaptive Appearance System

- Three appearance modes: Dark (default), Light, and System Default.
- Denim Blue hero gradient cards on the Dashboard, Latte Brown accent surfaces.
- Consistent adaptive styling across all authentication screens, workout forms, detail views, progress charts, and settings.
- Settings screen displays current theme name and color swatches with one-tap mode switching.

---

## Folder Structure (MVVM)

```text
FitForge/
├── App/               # FitForgeApp, RootView, MainTabView
├── Models/            # Workout (@Model), MuscleGroup, WorkoutStatus, SecurityConfig, AppAppearance, DashboardStatistics
├── ViewModels/        # Auth, SecuritySetup, SecuritySettings, Dashboard, WorkoutForm/List/Detail, Progress, Settings
├── Views/             # Authentication, Dashboard, Workouts, Progress, Settings
├── Services/          # WorkoutRepository, CryptoService, KeychainService, BiometricService, HapticService
├── Components/        # Reusable Denim Latte UI components
├── Utilities/         # Theme, Constants, DateUtilities, NumberFormatting, ValidationUtilities
└── Assets.xcassets/   # AppIcon (1024×1024), AccentColor, LaunchBackground
FitForgeTests/         # Unit tests (Auth, Repository, Dashboard, Exercise Analytics, Appearance)
FitForgeUITests/       # End-to-end UI tests
```

---

## Security Limitations Notice

FitForge's PIN Lock and Pattern Lock are **custom app-level locks** designed to protect the application UI and logbook workflow inside FitForge. They do **not** replace the iPhone system passcode, Secure Enclave device unlock, or iOS full-disk Data Protection. Always keep a strong iPhone device passcode enabled.

---

## Building and Running in Xcode

1. Open `FitForge.xcodeproj` in Xcode (tested with Xcode 27.2 / iOS 27.2 SDK; minimum deployment target iOS 17.0).
2. Select the **FitForge** scheme and an iPhone simulator (e.g., `iPhone 18 Pro` or `iPhone 17`).
3. Press **Cmd + R** to build and run, or **Cmd + U** to run `FitForgeTests` and `FitForgeUITests`.

### Command-Line Build & Test

```bash
xcodebuild test \
  -project FitForge.xcodeproj \
  -scheme FitForge \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

### Biometric Testing Notes (Simulator / Device Hub)

- In Xcode 27.2's **Device Hub** (`DeviceHub.app`), Face ID and Touch ID controls are under the macOS menu bar **`Device`** menu (not `Features`), powered by `DeviceKit.framework`:
  - **`Device → Face ID`** (on Face ID devices such as `iPhone 18 Pro`):
    - Toggle **Face ID Enrollment** on before opening Security Setup or Security Settings.
    - When FitForge prompts for Face ID, select **`Authorized with Face ID`** to simulate a match or **`Unauthorized with Face ID`** to test fallback to PIN / Pattern.
  - **`Device → Touch ID`** (on Touch ID devices):
    - Toggle **Touch ID Enrollment** on, then simulate **`Authorized with Touch ID`** or **`Unauthorized with Touch ID`**.
- `xcrun simctl` in Xcode 27.2 does not provide a `biometrics` subcommand.
- When biometrics are unenrolled or unavailable, FitForge displays the specific reason in **Security Settings** and falls back to your configured 6-digit PIN or 3×3 Pattern Lock.

---

## Version History

| Version | Description |
|---------|-------------|
| **1.4** | Denim Latte Adaptive Theme — dual-tone appearance system with Dark, Light, and System Default modes. |
| **1.3** | Advanced Progress analytics — dynamic Training Insights chart, exercise-wise breakdown, individual exercise performance detail. |
| **1.2** | Compact UI & navigation optimization — reduced scrolling, distinct tab purposes, streamlined Dashboard and Settings. |
| **1.1** | Premium UI/UX refinement — polished Royal Titanium styling, improved visual hierarchy, layout fixes. |
| **1.0** | Baseline release — offline gym logbook, PIN Lock, Pattern Lock, Face ID / Touch ID, SwiftData persistence, Dashboard, Progress, Settings. |
