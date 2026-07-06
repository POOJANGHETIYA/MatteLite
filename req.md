You are a senior macOS engineer with expertise in SwiftUI, AppKit, Metal, CoreGraphics, and performance optimization.

Build a complete macOS application called **MatteLite**.

## Product Vision

MatteLite creates a subtle paper-like matte overlay across the entire display to reduce perceived eye strain from glossy screens.

It does NOT alter colors aggressively like Night Shift.

Instead it:

* Applies a fullscreen paper-grain texture overlay
* Softens harsh digital whites
* Simulates a matte display surface
* Uses minimal CPU and memory
* Is completely local and privacy-friendly

The experience should feel similar to looking through a premium matte screen protector.

---

# Technical Requirements

## Platform

* macOS 14+
* Swift 5.10+
* SwiftUI
* AppKit where necessary
* Metal for rendering
* No Electron
* No web views
* No third-party dependencies

---

# Architecture

Create a clean architecture with:

```text
MatteLite/
├── App/
├── UI/
├── Overlay/
├── Rendering/
├── Models/
├── Services/
├── Utilities/
└── Resources/
```

Use MVVM.

---

# Main Feature

Create a transparent fullscreen overlay window.

Requirements:

* Borderless
* Always visible
* Click-through
* Doesn't capture keyboard
* Works in fullscreen apps
* Works across Spaces
* Works across multiple monitors

Use:

```swift
NSWindow.Level.screenSaver
```

and proper collection behaviors.

---

# Rendering Engine

Use Metal.

DO NOT:

* Draw random pixels every frame
* Use CPU-based grain generation

Instead:

1. Generate noise textures once
2. Upload to GPU
3. Render fullscreen quad
4. Blend efficiently

Target:

* Near-zero CPU
* <20 MB RAM
* 60 FPS if needed

---

# Matte Effect

Implement:

### Fine Matte

Very subtle grain.

### Paper

Slightly stronger texture.

### Linen

Micro-fiber style texture.

Provide a texture generation system.

Textures should be procedural.

No bundled image assets.

---

# Adjustable Strength

Range:

```text
0% - 15%
```

Default:

```text
4%
```

Live updates.

No restart needed.

---

# Menu Bar App

The app should live primarily in the menu bar.

Menu includes:

```text
MatteLite

Enable Matte
Strength Slider

Texture
  • Fine Matte
  • Paper
  • Linen

Launch at Login

Open Settings
Quit
```

Use:

```swift
MenuBarExtra
```

where appropriate.

---

# Settings Window

Native SwiftUI.

Sections:

### Appearance

* Strength
* Texture Type

### Behavior

* Launch at Login
* Enable on Startup

### Applications

Excluded Apps

Users can add:

* Bundle IDs
* Installed Applications

---

# App Exclusion System

When an excluded app becomes frontmost:

Disable overlay automatically.

When user leaves that app:

Restore overlay.

Examples:

* Figma
* Photoshop
* DaVinci Resolve
* Final Cut Pro
* Games

Implement using:

```swift
NSWorkspace.shared.notificationCenter
```

and frontmost application monitoring.

---

# Multi-Monitor Support

Support:

* Single display
* Dual display
* Multiple displays

Automatically create overlay windows for every screen.

React to:

```swift
NSApplication.didChangeScreenParametersNotification
```

---

# Persistence

Use:

```swift
@AppStorage
```

or UserDefaults.

Persist:

* Enabled state
* Strength
* Texture
* Excluded apps
* Launch at login

---

# Launch At Login

Use modern:

```swift
ServiceManagement
```

APIs.

Do not use deprecated login item methods.

---

# Accessibility

Ensure:

* VoiceOver compatible settings
* Keyboard navigable
* Proper labels
* Dynamic type support where relevant

---

# Performance Requirements

Target:

CPU:
< 1%

Memory:
< 15 MB

Wakeups:
minimal

No rendering updates when settings are unchanged.

Only redraw when:

* Strength changes
* Texture changes
* Screen configuration changes

---

# Nice-to-Have Features

Implement if architecture allows:

### Reading Mode

Adds:

* Slight warm paper tint
* Very subtle contrast reduction

### Automatic Brightness Adaptation

Scale effect strength based on display brightness if accessible.

Design so this can be extended later.

---

# Deliverables

Generate:

1. Complete Xcode project structure
2. All Swift files
3. Metal shader files
4. AppDelegate integration
5. Overlay manager
6. Metal renderer
7. Settings UI
8. Menu bar UI
9. Exclusion manager
10. Persistence layer
11. Launch-at-login manager
12. Build instructions

The code should compile without placeholders.

Favor correctness, performance, maintainability, and native macOS conventions over brevity.

---