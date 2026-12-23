# menuBarRuler

A macOS menu bar app that summons a dynamic on-screen ruler — moveable, resizable, and rotatable — sized to real-world dimensions for on-the-go measurements.

## Features

- **Lives in the menu bar** — toggle the ruler, reset position/angle, pick a unit, check calibration status, or quit from the dropdown
- **Full-screen click-through overlay** — floats transparently over the target display while letting clicks outside the ruler, handles, and warning banner pass through to apps underneath
- **Moveable, resizable & rotatable** — drag the ruler body to move, drag the end resize handle to stretch/shrink, and drag the rotation grab handle (mouse 1) to pivot around the zero (`0`) end
- **Angle snapping** — magnetically snaps near cardinal and diagonal angles (0°, 45°, 90°, 135°, 180°, 225°, 270°, 315°); hold `Shift` while rotating for strict 15° steps
- **Real-world accurate on built-in displays** — measurements are based on Apple's published panel specs for Apple Silicon Macs (M1–M5+ MacBook Air/Pro and 24-inch iMac), not manual calibration
- **Built-in screen clamping & desktop warning** — clamps the ruler inside the built-in display so it cannot be dragged onto an external monitor; on desktop Macs (Mac mini, Mac Studio, Mac Pro) or clamshell mode, falls back to EDID dimensions and shows an **Uncalibrated / Approximate** warning banner
- **Multiple units** — centimeters (`cm`), millimeters (`mm`), and fractional inches (`in` with 1/2", 1/4", 1/8", and 1/16" tick marks)

## Requirements

- **macOS 14.0 (Sonoma)** or later (uses `@Observable`, `MenuBarExtra`, `Canvas`, and SwiftUI gestures)
- **Apple Silicon Macs** (M1–M5+ MacBook Air, MacBook Pro, and 24-inch iMac) are fully calibrated via `MacModelSpecs`
- Desktop Macs (Mac mini, Mac Studio, Mac Pro), clamshell setups, external displays, and unrecognized models run with the EDID fallback and display an uncalibrated warning banner

## How Measurements Work

The ruler is calibrated for a Mac's **built-in display** only. External monitors are uncalibrated.

1. **Detect the device** — reads the Mac model identifier via `sysctlbyname("hw.model")` (e.g., `Mac15,7`), and uses `CGDisplayIsBuiltin` to select the built-in display.
2. **Look up panel specs** — `MacModelSpecs` maps each model identifier to its built-in display's native pixel dimensions and published PPI.
3. **Compute physical size & account for scaled modes** — physical panel size in mm is `nativePixels / ppi * 25.4`. `SystemDisplayMetrics` reads the active `CGDisplayCopyDisplayMode` and compares its aspect ratio (`pixelWidth / pixelHeight`) against the panel's native aspect ratio:
   - If the active mode fills the full physical width (standard scaled modes like *More Space* / *Larger Text*, as well as *Scale to fit below built-in camera* notch-avoiding modes), `pointsPerMillimeter = Double(mode.width) / panelWidthMM`.
   - If the active mode is pillarboxed (narrower than the panel's native aspect ratio), `pointsPerMillimeter = Double(mode.height) / panelHeightMM`.
4. **Draw the ruler** — `TickMarksView` places tick marks inside a SwiftUI `Canvas` using that scale so on-screen distances match real-world distances.
5. **Track live display changes** — `RulerPanelController` listens for `NSApplication.didChangeScreenParametersNotification` via Swift Concurrency (`for await`) and updates the scale factor, overlay frame, and screen clamping automatically.

### Limitations

- Apple publishes PPI as a rounded value, so expect a small error (well under 1%).
- Newly released Mac models need an entry in `MacModelSpecs.swift`. Unrecognized models fall back to EDID (`CGDisplayScreenSize`), which is less precise and triggers the uncalibrated banner.
- Macs without an active built-in display (Mac mini, Mac Studio, Mac Pro, or MacBooks in clamshell mode) run with the EDID fallback and display an **Uncalibrated — Approximate Measurements** warning banner.

## Controls

| Action | Gesture / Control |
| --- | --- |
| **Show / hide ruler** | Click the ruler icon in the menu bar → **Show Ruler** / **Hide Ruler** |
| **Move ruler** | Drag the ruler body (mouse 1) — clamped to the target screen |
| **Rotate around zero (`0`) end** | Drag the circular **rotate handle** at the far end (mouse 1) |
| **Snap angle** | Automatically snaps within 3.5° of 0°, 45°, 90°, etc.; hold `Shift` for strict 15° steps |
| **Resize length** | Drag the **resize handle** (`↔`) at the far end (mouse 1) |
| **Switch units** | Menu bar dropdown → **CM** / **MM** / **IN** |
| **Reset position & angle** | Menu bar dropdown → **Reset Position & Angle** |

*(A `TrackpadRotateModifier` using SwiftUI's `RotateGesture` is also scaffolded in `Gestures/RulerGestures.swift` for future testing.)*

## Project Structure

```text
menuBarRuler/
├── README.md
├── menuBarRulerApp.swift               App entry point (MenuBarExtra window)
├── Model/
│   ├── MeasurementUnit.swift           cm / mm / fractional inches, tick rules & formatting
│   └── RulerState.swift                @Observable state: origin pivot, angle, length, clamping
├── Display/
│   ├── DisplayMetricsProviding.swift   Protocol + DisplayMetrics / CalibrationSource models
│   ├── MacModelSpecs.swift             Apple Silicon built-in display specs (hw.model lookup)
│   └── SystemDisplayMetrics.swift      Aspect-aware scaling math + EDID fallback
├── Window/
│   ├── RulerPanel.swift                Full-screen borderless, transparent, non-activating NSPanel
│   └── RulerPanelController.swift      Panel lifecycle, overlay view & display-change observer
├── Views/
│   ├── MenuContent.swift               MenuBarExtra dropdown: toggle, reset, unit, status, quit
│   ├── RulerView.swift                 Ruler body, zero-pivot anchor, resize & rotation handles
│   ├── TickMarksView.swift             Canvas-based tick marks & numeric labels
│   ├── MeasurementReadout.swift        Live length & angle readout pill
│   └── UncalibratedBanner.swift        Warning banner for desktop/clamshell/unknown displays
└── Gestures/
    ├── AngleSnapper.swift              Magnetic & Shift 15° angle snapping helpers
    ├── DraggableModifier.swift         Reusable mouse-1 drag modifier in overlay space
    └── RulerGestures.swift             Projection/angle math & optional RotateGesture modifier
```

## How to Run & Test on Your Own Mac

### 1. What You Need to Download

- **A Mac running macOS 14.0 (Sonoma) or later** (Apple Silicon recommended for calibrated built-in display accuracy).
- **Xcode** (free):
  - Install from the **Mac App Store** (search for *Xcode*), or download directly from [developer.apple.com/xcode](https://developer.apple.com/xcode/).
  - **First launch:** Open Xcode and accept the license agreement. When prompted, allow Xcode to install any required macOS components / Command Line Tools.
- **This repository / folder** (if pulling from Git, install Git via Xcode's Command Line Tools or `xcode-select --install` in Terminal).

> **Tip:** You do **not** need a paid Apple Developer account to build and run this app on your own Mac.

### 2. Setting Up the Xcode Project

Because this folder currently holds the Swift source files without an `.xcodeproj`, create a macOS App project in Xcode once:

1. Open **Xcode** → **File → New → Project…**
2. Select **macOS → App** and click **Next**.
3. Fill in:
   - **Product Name:** `menuBarRuler`
   - **Interface:** `SwiftUI`
   - **Language:** `Swift`
   - **Storage / Tests:** Leave defaults (optionally check **Include Tests** if you plan to add unit tests using Swift Testing).
4. Save the project alongside (or inside) your working folder.
5. Delete the auto-generated `ContentView.swift` and replace the auto-generated `menuBarRulerApp.swift` with the files from this folder (`menuBarRulerApp.swift`, `Model/`, `Display/`, `Window/`, `Views/`, `Gestures/`). Drag them into Xcode's Project Navigator (make sure **Copy items if needed** is unchecked if they're already inside the project folder, or checked if copying from elsewhere, and ensure your `menuBarRuler` target checkbox is ticked).
6. Select the **menuBarRuler** project in the left sidebar → select the **menuBarRuler** target:
   - Under **General → Minimum Deployments**, set **macOS** to **14.0**.
   - Under **Signing & Capabilities**:
     - Leave **Signing Certificate** as **Sign to Run Locally** (or pick your free Personal Team).
     - **App Sandbox** can stay enabled (`sysctlbyname("hw.model")`, `CGDisplayIsBuiltin`, and `CGDisplayScreenSize` are read-only and work inside the sandbox).
   - Under **Info** (optional, recommended for menu bar apps): add the key `Application is agent (UIElement)` (`LSUIElement`) set to **`YES`**. This hides the app from the Dock and `Cmd+Tab` switcher so it lives purely in the menu bar.

### 3. What to Know About Xcode When Running

1. **Choose the right destination:** In Xcode's top toolbar, make sure the run destination next to the `menuBarRuler` scheme is set to **My Mac**.
2. **Build and Run:** Press **`⌘R`** (or click the **Play** button). The first build takes a little longer while Xcode compiles dependencies; subsequent builds are fast.
3. **Where to look after launching:** Because this is a menu bar utility (especially with `LSUIElement = YES`), **no regular app window will pop up**. Look in the **top-right macOS menu bar** for the **ruler icon**, click it, and select **Show Ruler**.
4. **If the menu bar icon looks hidden:** On MacBooks with a camera notch, if you have many menu bar icons open, macOS may hide extra icons behind the notch. Close or quit a couple of unused menu bar items temporarily while testing.
5. **Stopping the app:** Use **Quit menuBarRuler** from the dropdown menu, or click **Stop** (`⌘.`) in Xcode.
6. **Quick accuracy sanity check:** Place a real ruler or credit card (85.6 mm × 53.98 mm / 3.37 in × 2.125 in) gently against your built-in display to verify scale accuracy across `cm`, `mm`, and `in`, and toggle between scaled display modes in **System Settings → Displays** to verify live recalibration.
7. **Common first-run troubleshooting:**
   - *Build error about duplicate `@main`:* Make sure Xcode's generated app entry file isn't still in the target alongside `menuBarRulerApp.swift`.
   - *Minimum version error (`@Observable` / `RotateGesture`):* Confirm **Minimum Deployments → macOS** is set to **14.0** or higher.
   - *No Swift files compiling:* Select a missing Swift file in Xcode's Project Navigator, open the right-hand **File Inspector**, and verify **Target Membership → menuBarRuler** is checked.
