# MatteLite

A subtle, GPU-rendered paper-matte overlay for macOS that reduces perceived eye
strain from glossy screens. It lays a fine, procedural paper grain across every
display, softens harsh digital whites, and simulates a matte display surface —
all locally, with near-zero CPU and minimal memory.

> Think "premium matte screen protector," in software.

---

## Requirements

- macOS **14.0+**
- Xcode **15+** (full Xcode, not just Command Line Tools — the Metal shader
  compiler ships with Xcode)
- Swift 5.10 toolchain (bundled with Xcode 15+)
- No third-party dependencies, no Electron, no web views

## Building & Running

1. Open `MatteLite.xcodeproj` in Xcode.
2. Select the **MatteLite** scheme.
3. (Code signing) The target is configured for **Sign to Run Locally**
   (`CODE_SIGN_IDENTITY = "-"`, empty team). To run on your own machine that is
   enough. To distribute, select your Team under
   *Signing & Capabilities* and set a real signing identity.
4. Press **⌘R**.

The app has no Dock icon (`LSUIElement`); look for the half-filled-circle icon in
the **menu bar**.

### Command line

```bash
xcodebuild -project MatteLite.xcodeproj -scheme MatteLite -configuration Release build
```

---

## How it works

### Overlay window
For every screen a borderless `OverlayWindow` is created at
`NSWindow.Level.screenSaver` with collection behavior
`[.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]`. The
window is transparent, shadow-less, **click-through** (`ignoresMouseEvents`) and
never becomes key/main, so it never steals focus or captures the keyboard. It is
visible across Spaces, over fullscreen apps, and on every monitor.

### Rendering engine (Metal)
- Noise textures are **generated once on the CPU** (`NoiseTextureGenerator`),
  uploaded to the GPU, and cached (`NoiseTextureCache`). No bundled image
  assets; everything is procedural and tileable.
- A `CAMetalLayer`-backed view draws a single **fullscreen quad** sampling the
  tiled noise and outputting **premultiplied alpha**, which the compositor
  blends over the desktop.
- Rendering is **on-demand only** — there is no display link and no per-frame
  work. A frame is drawn only when strength, texture, reading mode, or the
  screen configuration changes. While settings are unchanged, CPU/GPU stay idle.

### Textures
- **Fine Matte** — high-frequency, low-variance grain.
- **Paper** — multi-octave value noise (fBm) for a soft fibrous grain.
- **Linen** — woven micro-fiber pattern (two orthogonal thread families).

### Strength
Adjustable **0%–15%**, default **4%**, applied live (no restart).

### App exclusion
`ExclusionManager` watches `NSWorkspace.didActivateApplicationNotification`.
When an excluded app (e.g. Figma, Photoshop, DaVinci Resolve, Final Cut Pro, a
game) becomes frontmost, the overlay is automatically paused and restored when
you leave it. Add apps by bundle ID or by picking an installed `.app`.

### Multi-monitor
Overlay windows are created for every `NSScreen` and rebuilt on
`NSApplication.didChangeScreenParametersNotification`.

### Persistence
Enabled state, strength, texture, reading mode, enable-on-startup, and the
excluded-apps list are stored in `UserDefaults` (`SettingsStore`). Launch-at-login
state is owned by `SMAppService` (the authoritative source) rather than duplicated.

### Launch at login
`LaunchAtLoginManager` uses the modern `ServiceManagement` `SMAppService.mainApp`
API — no deprecated login-item methods.

---

## Architecture (MVVM)

```text
MatteLite/
├── App/         MatteLiteApp (@main, MenuBarExtra + Settings), AppDelegate
├── UI/          MenuBarView, SettingsView + Appearance/Behavior/Applications
├── ViewModels/  MatteViewModel  (single source of truth / coordinator)
├── Overlay/     OverlayWindow, MetalOverlayView, OverlayManager
├── Rendering/   MetalRenderer, NoiseTextureGenerator, NoiseTextureCache, Shaders.metal
├── Models/      TextureType, RenderParameters, MatteUniforms, ExcludedApp
├── Services/    SettingsStore, ExclusionManager, LaunchAtLoginManager
├── Utilities/   AppLog, MatteConstants
└── Resources/   Info.plist
```

`MatteViewModel` mirrors persisted settings into `@Published` properties; their
`didSet` observers write back to `SettingsStore` and push `RenderParameters` to
the `OverlayManager`, which fans them out to one `MetalRenderer` per screen.

---

## Performance notes

- On-demand rendering → no idle CPU/GPU usage; minimal timer wakeups. Measured
  idle CPU is ≈0% (the renderer does literally no work between changes).
- One small noise texture per style, generated once and shared by all screens.
- Single-channel (`r8Unorm`) textures keep GPU memory tiny.
- The CAMetalLayer drawable pool is capped at 2 (no triple buffering needed for
  a static overlay).

**Memory, honestly:** the measured physical footprint is ~90 MB on Apple
Silicon, dominated by the shared **SwiftUI + AppKit + Metal** framework working
set — not by MatteLite's own allocations (its noise textures and overlay buffers
are a few MB). The spec's < 15 MB target is not achievable for a SwiftUI app that
initializes Metal; that floor is paid the moment those frameworks load. Reaching
< 15 MB would require dropping SwiftUI/`MenuBarExtra` for a pure-AppKit
`NSStatusItem` UI and avoiding a live Metal layer — a different architecture than
this spec asks for.

## Distribution

A Release build is packaged in `dist/`:

- `dist/MatteLite.app` — the standalone app (ad-hoc signed, "Sign to Run Locally").
- `dist/MatteLite.dmg` — a drag-to-Applications disk image.

To rebuild these:

```bash
xcodebuild -project MatteLite.xcodeproj -scheme MatteLite -configuration Release \
  -derivedDataPath build/dd build
# then stage + hdiutil create … (see project history)
```

**Gatekeeper:** the artifacts are **ad-hoc signed**, which is fine on *this*
Mac. On *another* Mac, Gatekeeper will block an ad-hoc app — the user must
right-click → Open the first time. For frictionless distribution you need a
**Developer ID** signature + **notarization** (`xcrun notarytool`), which
requires a paid Apple Developer account.

## Privacy

Fully local. No network access, no analytics, no data collection.

## Notes & extensibility

- **Reading Mode** (implemented) adds a warm paper tint and a gentle contrast
  reduction via shader uniforms.
- **Automatic Brightness Adaptation** (implemented) — `BrightnessService` reads
  display brightness via IOKit and `MatteViewModel` scales the effective
  strength accordingly, polling at a low frequency only while enabled and
  redrawing only when brightness moves meaningfully. It degrades gracefully:
  when brightness can't be read (some Apple Silicon internal panels) the Settings
  toggle is disabled. The service is intentionally swappable for an
  ambient-light-sensor source later.
- App is **non-sandboxed** by design so the overlay can sit at screen-saver level
  across all Spaces and monitor the frontmost app. If you sandbox it later,
  revisit those capabilities.
