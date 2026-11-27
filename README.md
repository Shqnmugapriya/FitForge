# FitForge — Workout Routine & Gym Logbook

**Forge Your Strength.**  
*Track. Train. Transform.*

- **College Project Number:** 12
- **Project Title:** Workout Routine & Gym Logbook – Mobile App
- **Platform:** Apple iPhone (iOS 17.0+, portrait-primary)
- **Framework Stack:** SwiftUI, SwiftData, Swift Charts, LocalAuthentication, Security (Keychain), CommonCrypto (PBKDF2-HMAC-SHA256)
- **Architecture:** Strict MVVM + Repository Pattern
- **Design Theme:** Royal Titanium (`#141414`, `#252525`, `#EBCB91`, `#AA844B`, `#D1D5DB`, `#F5F5F5`, `#A5A5A5`)
- **Version:** 1.0

---

## Features

1. **Offline-First Gym Logbook (SwiftData)**
   - Record strength training, duration-based cardio, and rest-day recovery entries.
   - Full CRUD operations: create, view details, edit, update status (`Completed`, `Planned`, `Rest Day`), and delete with confirmation.
   - Search by exercise name or muscle group, filter by muscle group, status, and date range, and sort newest/oldest first.

2. **Local Smartphone-Style Application Lock**
   - **No email, password, or cloud account required.**
   - **6-Digit PIN Lock** with animated indicator dots, circular metallic keypad, weak-PIN rejection (`000000`, `111111`, `123456`, sequential/repeating digits), and shake feedback.
   - **3×3 Pattern Lock** with smooth real-time drag tracking, automatic intermediate-node selection, minimum 4-dot validation (6+ recommended), and an accessible Tap Mode alternative.
   - **Face ID / Touch ID** via `LocalAuthentication` with graceful fallback to PIN or Pattern.
   - **Cryptographic Storage:** Salted PBKDF2-HMAC-SHA256 (`600,000` iterations, 32-byte random salt via `SecRandomCopyBytes`, off-main-thread derivation, constant-time comparison) stored in the iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`).
   - **Escalating Persistent Lockouts:** 5 failed attempts → 30s; 6th → 60s; 7th+ → 300s (persisted in Keychain across relaunches).
   - **Background Privacy:** Monitors `scenePhase` to show an opaque privacy overlay in the app switcher and auto-lock when backgrounded (without falsely locking during native biometric prompts).

3. **Royal Titanium Dashboard & Analytics**
   - Real-time statistics computed exclusively from saved SwiftData records (completed workouts, weekly active days, favorite muscle group, current & longest streaks, total sets, total duration, training volume, weekly goal ring).
   - Native **Swift Charts** visualizations on the Progress tab across `Week`, `Month`, and `All Time` ranges.

---

## Folder Structure (MVVM)

```text
FitForge/
├── App/               # FitForgeApp, RootView, MainTabView
├── Models/            # Workout (@Model), MuscleGroup, WorkoutStatus, SecurityConfig, DashboardStatistics
├── ViewModels/        # Auth, SecuritySetup, SecuritySettings, Dashboard, WorkoutForm/List/Detail, Progress, Settings
├── Views/             # Authentication, Dashboard, Workouts, Progress, Settings
├── Services/          # WorkoutRepository, CryptoService, KeychainService, BiometricService, HapticService
├── Components/        # Reusable Royal Titanium UI components
├── Utilities/         # Theme, Constants, DateUtilities, NumberFormatting, ValidationUtilities
└── Assets.xcassets/   # AppIcon (1024x1024), AccentColor, LaunchBackground
FitForgeTests/         # Unit tests for security, repository, validation, and analytics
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
