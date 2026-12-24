# App Review notes (paste into App Store Connect)

Paste everything below the line into **App Store Connect → your app version → App Review Information → Notes** (limit: 4,000 characters).

---

menuBarRuler is a menu bar utility. It has NO main window and NO Dock icon (it is an agent app), so after launch the only thing that appears is a small ruler icon at the right side of the menu bar.

HOW TO TEST (about 1 minute)
1. Launch the app and click the ruler icon in the menu bar (top right). On a Mac with a camera notch, macOS can hide menu bar icons behind the notch if many are open; quit a few other menu bar apps if you don't see it.
2. Choose "Show Ruler". A see-through on-screen ruler appears.
3. Drag the ruler to move it. Use the circular-arrows handle in the middle of the ruler to rotate it (hold Shift for 15-degree steps), and the hand (pinch) handle next to it to make the ruler longer or shorter by dragging along it.
4. In the menu bar dropdown: switch between cm / mm / in, move the markings to the Top or Bottom edge, and change the Opacity slider (0 to 10).
5. Click windows and apps outside the ruler. Clicks pass through to them; only the ruler (and the warning banner, if shown) captures the mouse.
6. Choose "Hide Ruler" to hide it, or "Quit menuBarRuler" to exit.

ABOUT MEASUREMENT ACCURACY
The ruler matches real-world size using Apple's published panel specifications for the Mac's BUILT-IN display (MacBook Air, MacBook Pro, 24-inch iMac). On a Mac with no built-in display (Mac mini, Mac Studio, Mac Pro), on an external monitor, in a virtual machine, or on a Mac model the app doesn't know yet, the app shows an orange "Uncalibrated - Approximate Measurements" banner and falls back to the display's reported size. This is expected behavior, not a bug. To check accuracy on a supported built-in display, hold a credit card (85.6 x 53.98 mm) flat against the screen next to the ruler.

PERMISSIONS, PRIVACY, ACCOUNTS
- No account or sign-in. No demo credentials are needed.
- No network access. No data is collected. No analytics or third-party SDKs.
- Runs in the App Sandbox. It does not ask for Accessibility, Screen Recording, Input Monitoring, or any other permission.
- It reads the Mac model identifier and display size on-device to calculate the scale, and the pointer position while the ruler is showing so clicks can pass through. Nothing is stored or sent anywhere.

ACCESSIBILITY
With VoiceOver, the ruler is read as "Ruler" with its length and rotation. The rotate and length handles adjust with swipe up / swipe down, and the ruler can be moved with VoiceOver actions.

Contact: gleam.bride-6@icloud.com
