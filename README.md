# menuBarRuler

A macOS menu bar app that summons a dynamic on-screen ruler — moveable and rotatable — sized to real-world dimensions for on-the-go measurements.

## Features

- **Lives in the menu bar** — toggle the ruler, pick a unit, or quit from the dropdown
- **Moveable & rotatable** — drag the ruler anywhere and rotate it to any angle
- **Real-world accurate** — measurements are based on the published specifications of the Mac you're using, not on user calibration
- **Multiple units** — centimeters, millimeters, and inches with unit-appropriate tick spacing

## How Measurements Work

The ruler is only accurate on a Mac's **built-in display**. It does not support external monitors.

1. **Detect the device** — the Mac model identifier is read (e.g. `Mac15,7` via `sysctl hw.model`), and `CGDisplayIsBuiltin` identifies the built-in screen.
2. **Look up the panel specs** — a table maps each model to its built-in display's native pixel dimensions and pixels per inch, as published in Apple's tech specs.
3. **Compute the physical size** — physical width in mm is `nativePixels / ppi * 25.4`, which gives the number of points per millimeter for the screen's current scaled mode.
4. **Draw the ruler** — tick marks are placed using that scale, so on-screen distances match real-world distances.

### Limitations

- Apple publishes ppi as a rounded value, so expect a small error (well under 1%).
- Each new Mac model needs an entry in the spec table. For an unrecognized model, the app falls back to reading the display's EDID size (`CGDisplayScreenSize`), which is less precise.
- Macs without a built-in display (Mac mini, Mac Studio, Mac Pro) are not supported.
- Scaled display modes, such as the one that avoids the notch on newer MacBooks, change the active screen area and need to be accounted for.

## Project Structure

```
menuBarRuler/
├── menuBarRulerApp.swift               App entry point
├── Model/
│   ├── RulerState.swift                Observable state: position, angle, length, unit, visibility
│   └── MeasurementUnit.swift           enum: cm / mm / inches; conversion + tick spacing rules
├── Display/
│   ├── DisplayMetricsProviding.swift   Protocol: pointsPerMillimeter(for: NSScreen)
│   ├── MacModelSpecs.swift             Table of built-in display specs by Mac model identifier
│   └── SystemDisplayMetrics.swift      Real impl: spec table lookup, EDID fallback for unknown models
├── Window/
│   ├── RulerPanel.swift                NSPanel subclass: borderless, clear, floating, non-activating
│   └── RulerPanelController.swift      Owns the panel lifecycle; show/hide; screen-change tracking
├── Views/
│   ├── RulerView.swift                 The ruler body — composes scale + ticks + readout
│   ├── TickMarksView.swift             Canvas-based tick/label drawing for a given unit & scale
│   ├── MeasurementReadout.swift        Live length label
│   └── MenuContent.swift               MenuBarExtra dropdown: toggle ruler, unit picker, quit
└── Gestures/
    ├── DraggableModifier.swift         Reusable drag-to-move modifier
    └── ...
```
