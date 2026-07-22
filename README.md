# Priority Gauge

An attention/energy allocation instrument for iOS/iPadOS. It tracks a small set of
durable **Lines of Effort (LOEs)** and surfaces, at a glance, which one has gone
longest without attention — the **inverse of a DA Form 6 duty roster**: each LOE
accrues *neglect* over your own actions, and "addressing" an LOE resets it. The
highest counter is the one most due.

This is the reference implementation of the Priority Gauge spec. Every requirement
ID below (Rn / An) refers to that spec.

## What's here

```
.                           # repo root — everything below sits here, no wrapper dir
├── project.yml              # XcodeGen project (app + widget + tests)
├── Shared/                  # compiled into BOTH the app and the widget
│   ├── Config.swift         # App Group id + storage key
│   ├── Model.swift          # LOE, ZoneConfig, Palette, Profile, AppState
│   ├── Engine.swift         # the inverse-DA6 mechanic (R1–R6, R9) — pure
│   ├── Store.swift          # single shared source of truth (R24, R25); name automation (R27)
│   ├── Presets.swift        # color presets (R13) + first-run seed (§12)
│   ├── HexColor.swift       # Codable color
│   ├── GaugeView.swift      # segmented bar (R7, R8, R11, R14)
│   └── Intents.swift        # App Intents: widget taps (R22) + Shortcuts by name (R27)
├── App/                     # the app target (R21, editing §6)
│   ├── PriorityGaugeApp.swift
│   ├── ContentView.swift
│   ├── EditorView.swift
│   ├── Info.plist
│   └── PriorityGauge.entitlements
├── Widget/                  # interactive home-screen widget (R22, R23)
│   ├── PriorityGaugeWidget.swift
│   ├── Info.plist
│   └── PriorityGaugeWidget.entitlements
└── Tests/
    └── EngineTests.swift    # acceptance scenarios A1–A10
```

## Why iOS/SwiftUI (and not, say, a web app)

The spec's MUST list includes an **interactive home-screen widget** that addresses an
LOE on tap without opening the app (R22), **Shortcuts automation by name** (R27), and
an **OmniFocus bridge** (R28). Those are Apple-platform capabilities (WidgetKit +
App Intents), so the platform is a requirement, not a style choice — see spec §11.
The interactive widget in particular requires **iOS 17+** and an **app-extension
target**, which is why this is an Xcode project, not a Swift Playgrounds `.swiftpm`
(Playgrounds can't host a widget extension).

## Build it

On a Mac with Xcode 15+:

```sh
brew install xcodegen          # one-time
xcodegen generate              # run from the repo root
open PriorityGauge.xcodeproj
```

Then, **once**, in Signing & Capabilities:

1. Set your **Development Team** on both the `PriorityGauge` and
   `PriorityGaugeWidget` targets.
2. The **App Group** `group.com.noahjefferson.PriorityGauge` is already declared in
   both `.entitlements` files. If you change the bundle prefix, change the group id
   in `Config.swift`, both `.entitlements` files, and `project.yml` so all four match.

Run the app target on a device or simulator. Add the **Priority Gauge** widget to
the Home Screen to address LOEs from there.

> Generating the `.xcodeproj` from `project.yml` (rather than committing a
> hand-written one) keeps the project definition readable and avoids a brittle,
> machine-generated `project.pbxproj`. If you'd rather not use XcodeGen, create an
> iOS App + a Widget Extension target manually, add the `Shared/` files to both,
> and enable the App Group on each — the source needs no changes.

## How it maps to the spec

| Area | Where |
|------|-------|
| Address math, clamp, hold, most-due (R1–R6) | `Engine.swift` (`Profile.address`, `mostDueIndex`) |
| No time-based change (R2, A2) | nothing schedules a mutation anywhere; widget timeline policy is `.never` (R23) |
| Segmented bar, exact readout, zones by position (R7, R8, R14) | `GaugeView.swift` |
| Most-due emphasis (R11) | border + marker in `GaugeView`, callout in `ContentView` |
| Color customization + presets (R12, R13) | `EditorView` color section, `Presets.swift` |
| LOEs / profiles editing (R15–R20) | `EditorView.swift`, `Store.swift` |
| App surface (R21) | `ContentView.swift` |
| Interactive widget address (R22, A8) | `Widget/…` + `AddressLOEIntent` |
| Persistence + shared truth (R24, R25) | `Store.swift` over App Group `UserDefaults` |
| Named automation (R27, A11) | `AddressLOEByNameIntent`, `Store.address(named:)` |

## OmniFocus / task-manager bridge (R28)

Built with platform automation only — no paid or private API.

**Fed by the task manager (completing a task addresses its LOE).** In OmniFocus,
add an automation/Shortcut that runs on completion of tasks in the mapped
project/tag and calls the **"Address LOE by Name"** Shortcut action exposed by this
app, passing the LOE name (e.g. "Health"). You choose the project→LOE mapping.

**Feeding the task manager (addressing creates a follow-up).** Build a Shortcut that
runs **"Address LOE by Name"** and then creates a next action in OmniFocus via its
`omnifocus:///add` URL scheme or the OmniFocus Shortcuts actions, in the project/tag
you've mapped to that LOE.

Both directions are user-configured Shortcuts, so the mapping lives with you, not
hard-coded in the app.

## Tests

`Tests/EngineTests.swift` encodes acceptance scenarios **A1–A10** against the pure
mechanic (run with ⌘U). The widget tap (A8) and named automation through App Intents
(A11) are verified in the simulator; the name-based mutation they rely on is covered
in `Store`.

## Out of scope (first version)

Cross-device sync, history/analytics, reminders/notifications, accounts — and
anything time-driven (spec §14, consistent with R2).
