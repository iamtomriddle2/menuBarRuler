# menuBarRuler

A macOS menu bar app that summons a dynamic on-screen ruler — moveable and rotatable — matched to real-world dimensions for on-the-go measurements.

## Features

- **Lives in the menu bar** — toggle the ruler, pick a unit, calibrate, or quit from the dropdown
- **Moveable & rotatable** — drag the ruler anywhere and rotate it to any angle
- **Real-world accurate** — screen metrics derived from the display's physical size (via `CGDisplayScreenSize` + EDID)
- **Multiple units** — centimeters, millimeters, and inches with unit-appropriate tick spacing
- **Per-display calibration** — credit-card drag-to-match calibration, with correction factors saved per display

## Project Structure

```
menuBarRuler/
├── menuBarRulerApp.swift               App entry point
├── Model/
│   ├── RulerState.swift                Observable state: position, angle, length, unit, visibility
│   └── MeasurementUnit.swift           enum: cm / mm / inches; conversion + tick spacing rules
├── Display/
│   ├── DisplayMetricsProviding.swift   Protocol: pointsPerMillimeter(for: NSScreen)
│   ├── SystemDisplayMetrics.swift      Real impl via CGDisplayScreenSize + EDID
│   └── CalibrationStore.swift          Per-display manual correction factors (UserDefaults)
├── Window/
│   ├── RulerPanel.swift                NSPanel subclass: borderless, clear, floating, non-activating
│   └── RulerPanelController.swift      Owns the panel lifecycle; show/hide; screen-change tracking
├── Views/
│   ├── RulerView.swift                 The ruler body — composes scale + ticks + readout
│   ├── TickMarksView.swift             Canvas-based tick/label drawing for a given unit & scale
│   ├── MeasurementReadout.swift        Live length label
│   ├── CalibrationView.swift           Credit-card drag-to-match calibration UI
│   └── MenuContent.swift               MenuBarExtra dropdown: toggle ruler, unit picker, calibrate, quit
└── Gestures/
    ├── DraggableModifier.swift         Reusable drag-to-move modifier
    └── ...
```
