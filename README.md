# menuBarRuler

A macOS menu bar app that summons a dynamic on-screen ruler — moveable, resizable, and rotatable — sized to real-world dimensions for on-the-go measurements.

## Features

- **Lives in the menu bar** — toggle the ruler, reset position/angle, pick a unit, check calibration status, or quit from the dropdown
- **Click-through overlay** — floats transparently over the target display; the mouse is only captured while the pointer is over the ruler or the warning banner, so you can keep using the windows and tabs underneath
- **Moveable, resizable & rotatable** — drag the ruler body to move it; the rotate and pinch handles are built into the middle of the ruler, so there are no buttons floating around it. Rotating pivots around the ruler's center, and the pinch handle lengthens or shortens it symmetrically about the center
- **Angle snapping** — magnetically snaps near cardinal and diagonal angles (0°, 45°, 90°, 135°, 180°, 225°, 270°, 315°); hold `Shift` while rotating for strict 15° steps
- **Real-world accurate on built-in displays** — measurements are based on Apple's published panel specs for Apple Silicon Macs (M1–M5+ MacBook Air/Pro and 24-inch iMac), not manual calibration
- **Built-in screen clamping & desktop warning** — clamps the ruler inside the built-in display's visible area (below the menu bar, clear of the Dock) so it cannot be dragged onto an external monitor; on desktop Macs (Mac mini, Mac Studio, Mac Pro) or clamshell mode, falls back to EDID dimensions and shows an **Uncalibrated / Approximate** warning banner
- **Always fits the screen** — the ruler can't be extended past the screen edge, and it shortens automatically if rotating it would push it off-screen
- **Markings on top or bottom** — choose which long edge of the ruler carries the tick marks
- **Adjustable opacity** — a 0–10 slider in the menu bar dropdown sets how see-through the ruler body is (0 = transparent, 10 = opaque)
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
| **Rotate around the center** | Drag the circular **rotate handle** in the middle of the ruler (mouse 1) |
| **Snap angle** | Automatically snaps within 3.5° of 0°, 45°, 90°, etc.; hold `Shift` for strict 15° steps |
| **Lengthen / shorten** | Drag the **pinch handle** (hand icon) in the middle of the ruler along its length (mouse 1) |
| **Switch units** | Menu bar dropdown → **CM** / **MM** / **IN** |
| **Move markings to top / bottom** | Menu bar dropdown → **Markings** → **Top** / **Bottom** |
| **Change opacity** | Menu bar dropdown → **Opacity** slider (0–10) |
| **Reset position & angle** | Menu bar dropdown → **Reset Position & Angle** |

*(A `TrackpadRotateModifier` using SwiftUI's `RotateGesture` is also scaffolded in `Gestures/RulerGestures.swift` for future testing.)*

## Project Structure

```text
menuBarRuler/                              (repository root)
├── README.md
├── .gitignore
├── .github/workflows/ci.yml               CI: builds and runs the unit tests on every push / pull request
├── docs/                                  Privacy policy + support page (publish with GitHub Pages from /docs)
├── menuBarRuler.xcodeproj                 Xcode project (macOS app + unit-test targets)
├── menuBarRuler/                          App sources (folder-synced into the app target)
│   ├── menuBarRulerApp.swift              App entry point (MenuBarExtra window)
│   ├── Model/
│   │   ├── MeasurementUnit.swift          cm / mm / fractional inches, tick rules & formatting
│   │   ├── TickEdge.swift                 Top / bottom marked-edge setting
│   │   └── RulerState.swift               @Observable state: center pivot, angle, length, clamping
│   ├── Display/
│   │   ├── DisplayMetricsProviding.swift  Protocol + DisplayMetrics / CalibrationSource models
│   │   ├── MacModelSpecs.swift            Apple Silicon built-in display specs (hw.model lookup)
│   │   └── SystemDisplayMetrics.swift     Aspect-aware scaling math + EDID fallback
│   ├── Window/
│   │   ├── RulerPanel.swift               Full-screen borderless, transparent, non-activating NSPanel
│   │   └── RulerPanelController.swift     Panel lifecycle, overlay view & display-change observer
│   ├── Views/
│   │   ├── MenuContent.swift              MenuBarExtra dropdown: toggle, reset, unit, status, quit
│   │   ├── RulerView.swift                Ruler body with built-in rotate & pinch handles
│   │   ├── TickMarksView.swift            Canvas-based tick marks & numeric labels
│   │   ├── MeasurementReadout.swift       Live length & angle readout pill
│   │   └── UncalibratedBanner.swift       Warning banner for desktop/clamshell/unknown displays
│   └── Gestures/
│       ├── AngleSnapper.swift             Magnetic & Shift 15° angle snapping helpers
│       ├── DraggableModifier.swift        Reusable mouse-1 drag modifier in overlay space
│       └── RulerGestures.swift            Projection/angle math & optional RotateGesture modifier
└── menuBarRulerTests/                     Swift Testing unit tests
    ├── AngleSnapperTests.swift
    ├── MeasurementUnitTests.swift
    ├── DisplayMetricsTests.swift          Scaling math + MacModelSpecs table checks
    └── RulerStateTests.swift              Clamping, pivot, reset, gesture math
```

## Build, Run & Test

### Requirements

- A Mac running **macOS 14.0 (Sonoma)** or later (Apple Silicon recommended for calibrated built-in display accuracy)
- **Xcode** (free from the Mac App Store). A paid Apple Developer account is **not** needed to run the app on your own Mac.

### Run the app

1. Open **`menuBarRuler.xcodeproj`** in Xcode (double-click it, or **File → Open…**).
2. In the toolbar, select the **menuBarRuler** scheme and the **My Mac** destination.
3. Press **`⌘R`**. The project is already configured for macOS 14, local signing ("Sign to Run Locally"), and `LSUIElement = YES`, so there is no Dock icon.
4. No window appears. Look for the **ruler icon** in the menu bar (top-right), click it, and choose **Show Ruler**.
5. Stop with **Quit menuBarRuler** in the dropdown, or **Stop** (`⌘.`) in Xcode.

> **Notch tip:** if the icon is missing on a notched MacBook, macOS may be hiding it behind the notch. Quit a few other menu bar apps while testing.

### Run the unit tests

Press **`⌘U`** in Xcode, or from Terminal:

```bash
xcodebuild test -project menuBarRuler.xcodeproj -scheme menuBarRuler -destination 'platform=macOS'
```

### Real-world accuracy check

1. Hold a credit card (85.6 mm × 53.98 mm / 3.37 in × 2.125 in) flat against the built-in display and compare it to the ruler in `mm`, `cm` and `in`.
2. Change the scaled resolution in **System Settings → Displays** (and, on notched MacBooks, toggle **Scale to fit below built-in camera**) and confirm the ruler stays accurate.
3. Confirm clicks outside the ruler pass through to the apps underneath.

### Troubleshooting

- *Build error about duplicate `@main`:* make sure no other app entry file is in the target alongside `menuBarRulerApp.swift`.
- *Signing error:* select the **menuBarRuler** target → **Signing & Capabilities** and choose **Sign to Run Locally** or your free Personal Team.
- *Nothing appears after clicking Show Ruler:* open the dropdown and check the status line; use **Reset Position & Angle** to bring the ruler back.

---

<details>
<summary><sub>Publishing to the Mac App Store (checklist)</sub></summary>

1. **Join the [Apple Developer Program](https://developer.apple.com/programs/)** (paid, yearly). Needed for App Store distribution.
2. **Make the app yours:** in the target's **Signing & Capabilities**, select your Team, and change the bundle ID from the placeholder `dev.menubarruler.menuBarRuler` to one you own. App Sandbox is already enabled (required for the Mac App Store).
3. **Before shipping:** replace the placeholder app icon in `menuBarRuler/Assets.xcassets`, set the version/build numbers, and verify the unconfirmed newest Mac entries in `MacModelSpecs.swift` (M5 and later) against Apple's tech specs.
4. **Host the policy and support pages:** `docs/privacy.md` and `docs/index.md` are ready (the contact email is already filled in); turn on GitHub Pages (repo **Settings → Pages → Deploy from a branch → `main` / `/docs`**) and use those URLs as the privacy policy and support URLs.
5. **Create the app record** in [App Store Connect](https://appstoreconnect.apple.com): name, category, description, keywords, screenshots, support URL, privacy policy URL, and the App Privacy answers (this app collects no data).
6. **Upload a build:** Xcode → **Product → Archive** → **Distribute App → App Store Connect**. Optionally test first with TestFlight.
7. **Submit for review** and respond to any feedback. Paste the text from `APP_REVIEW_NOTES.md` into the App Review notes (it explains where to find the menu bar icon, how to test, and why the "Uncalibrated" banner can appear).

Resources: [App Store Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) · [App Store Connect Help](https://developer.apple.com/help/app-store-connect/) · [Distributing your app](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases) · Outside the App Store: [notarize and distribute directly](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)

</details>

<details>
<summary><sub>Release smoke-test checklist (run before every release)</sub></summary>

1. `⌘U` (or CI) passes, then **Product → Archive** succeeds.
2. Launch: menu bar icon appears, no Dock icon, no window.
3. **Show Ruler** / **Hide Ruler** work; **Reset Position & Angle** recenters the ruler.
4. Drag the ruler; it stops flush against the menu bar and every screen edge.
5. Rotate with the handle (also with `Shift`) and snap near 0°, 45°, 90°; extend/shorten with the pinch handle; the ruler never leaves the screen.
6. Click windows and tabs outside the ruler; clicks pass through. The ruler itself still drags.
7. Switch **cm / mm / in**, move the markings **Top / Bottom**, and move the **Opacity** slider from 0 to 10.
8. Hold a credit card (85.6 × 53.98 mm) to the built-in display and compare, then change the scaled resolution (and the notch-avoiding mode) and compare again.
9. Connect an external display, and close the lid (clamshell): the **Uncalibrated** banner appears and the ruler stays usable.
10. VoiceOver: the ruler reads as "Ruler" with its length and rotation, and the rotate and length handles adjust with swipe up/down.
11. **Quit menuBarRuler** exits cleanly.
12. Tag the release (`git tag v1.0.0 && git push --tags`) so you can roll back to it.

</details>

---

© 2026 iamtomriddle2. All rights reserved.
