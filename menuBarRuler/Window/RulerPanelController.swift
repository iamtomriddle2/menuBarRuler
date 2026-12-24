import AppKit
import SwiftUI

/// Owns the lifecycle of the full-screen overlay `RulerPanel`, tracks display changes
/// (resolution, notch scaling, connect/disconnect), and keeps `RulerState` synchronized.
@MainActor
final class RulerPanelController {
    let state: RulerState

    private let metricsProvider: DisplayMetricsProviding
    private var panel: RulerPanel?
    private nonisolated(unsafe) var screenObserverTask: Task<Void, Never>?
    private var hasInitializedPosition = false
    private nonisolated(unsafe) var globalMouseMonitor: Any?
    private nonisolated(unsafe) var localMouseMonitor: Any?

    init(metricsProvider: DisplayMetricsProviding = SystemDisplayMetrics()) {
        self.metricsProvider = metricsProvider

        let initialMetrics: DisplayMetrics
        if let screen = metricsProvider.preferredTargetScreen() {
            initialMetrics = metricsProvider.metrics(for: screen)
        } else {
            initialMetrics = DisplayMetrics(
                pointsPerMillimeter: 110.0 / 25.4,
                isBuiltIn: false,
                visibleFrame: CGRect(x: 0, y: 0, width: 1440, height: 900),
                source: .edidFallback(reason: .noBuiltInDisplay)
            )
        }

        self.state = RulerState(displayMetrics: initialMetrics)
        startObservingScreenChanges()
    }

    deinit {
        screenObserverTask?.cancel()
    }

    func toggle() {
        if state.isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        refreshDisplayMetrics()

        guard let screen = metricsProvider.preferredTargetScreen() else { return }
        let frame = screen.visibleFrame

        if panel == nil {
            let newPanel = RulerPanel(contentRect: frame)
            let rootView = RulerOverlayView(state: state)
            let hostingView = NSHostingView(rootView: rootView)
            hostingView.frame = NSRect(origin: .zero, size: frame.size)
            hostingView.autoresizingMask = [.width, .height]
            newPanel.contentView = hostingView
            panel = newPanel
        } else {
            panel?.setFrame(frame, display: true)
        }

        if !hasInitializedPosition {
            state.resetPosition(for: frame.size)
            hasInitializedPosition = true
        } else {
            state.clampOrigin(within: frame.size)
        }

        panel?.orderFrontRegardless()
        state.isVisible = true
        startMouseTransparencyTracking()
    }

    func hide() {
        stopMouseTransparencyTracking()
        panel?.orderOut(nil)
        state.isVisible = false
    }

    func resetRuler() {
        refreshDisplayMetrics()
        state.resetPosition(for: state.displayMetrics.visibleFrame.size)
        if !state.isVisible {
            show()
        }
    }

    func refreshDisplayMetrics() {
        guard let screen = metricsProvider.preferredTargetScreen() else { return }
        let metrics = metricsProvider.metrics(for: screen)
        state.updateDisplayMetrics(metrics)
        panel?.setFrame(screen.visibleFrame, display: true)
    }

    // MARK: - Click-through

    /// The panel covers the whole screen, so it must stop intercepting the mouse everywhere except
    /// over the ruler, its handles, and the warning banner. `ignoresMouseEvents` is flipped as the
    /// pointer moves; while it is `true` clicks land on the apps underneath. Drags that start on
    /// the ruler keep working because the flag only changes on plain mouse-moved events.
    private func startMouseTransparencyTracking() {
        stopMouseTransparencyTracking()
        updateMouseTransparency()

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateMouseTransparency() }
        }
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            MainActor.assumeIsolated { self?.updateMouseTransparency() }
            return event
        }
    }

    private func stopMouseTransparencyTracking() {
        if let monitor = globalMouseMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = localMouseMonitor { NSEvent.removeMonitor(monitor) }
        globalMouseMonitor = nil
        localMouseMonitor = nil
        panel?.ignoresMouseEvents = false
    }

    private func updateMouseTransparency() {
        guard let panel, state.isVisible else { return }
        let mouse = NSEvent.mouseLocation
        let frame = panel.frame
        // Screen coordinates have a bottom-left origin; the overlay's origin is top-left.
        let point = CGPoint(x: mouse.x - frame.minX, y: frame.maxY - mouse.y)
        let shouldIgnore = !state.isInteractive(at: point, in: frame.size)
        if panel.ignoresMouseEvents != shouldIgnore {
            panel.ignoresMouseEvents = shouldIgnore
        }
    }

    /// Uses Swift Concurrency notifications (no Combine) to respond to resolution changes,
    /// notch-avoiding scaling toggles, and external display connect/disconnect events.
    private func startObservingScreenChanges() {
        screenObserverTask = Task { [weak self] in
            let notifications = NotificationCenter.default.notifications(
                named: NSApplication.didChangeScreenParametersNotification
            )
            for await _ in notifications {
                guard !Task.isCancelled else { break }
                self?.refreshDisplayMetrics()
            }
        }
    }
}

/// Root SwiftUI view hosted inside the full-screen transparent `RulerPanel`.
struct RulerOverlayView: View {
    @Bindable var state: RulerState

    var body: some View {
        GeometryReader { proxy in
            let overlaySize = proxy.size

            ZStack(alignment: .topLeading) {
                // Transparent background keeps non-ruler pixels click-through.
                Color.clear
                    .frame(width: overlaySize.width, height: overlaySize.height)

                RulerView(state: state, overlaySize: overlaySize)

                if !state.displayMetrics.isCalibrated && !state.isBannerDismissed {
                    UncalibratedBanner(
                        reason: state.displayMetrics.uncalibratedReason ?? .noBuiltInDisplay,
                        onDismiss: { state.isBannerDismissed = true }
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.top, RulerState.bannerTopOffset)
                }
            }
            .frame(width: overlaySize.width, height: overlaySize.height, alignment: .topLeading)
            .coordinateSpace(name: RulerGestures.overlayCoordinateSpace)
        }
        .ignoresSafeArea()
    }
}
