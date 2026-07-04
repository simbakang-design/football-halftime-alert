# macOS Halftime Alert MVP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a local macOS MVP that can run on the user's Mac, show a football halftime watchlist, evaluate halftime score gaps, and trigger local desktop alerts.

**Architecture:** Keep the reusable football logic in `HalftimeAlertKit`, then add a SwiftPM macOS SwiftUI executable named `HalftimeAlertMac`. The local app uses manual/mock score state first, reads the user's API-Football key from the local environment when available, and remains structured so a real `APIFootballScoreProvider` can be added without rewriting UI logic.

**Tech Stack:** Swift 6.2, SwiftPM, macOS 14+, SwiftUI, UserNotifications, AppKit launch glue, project-local `script/build_and_run.sh`, ignored `Config/Secrets.xcconfig`.

---

## Pivot From iOS

The prior plan remains useful for the future iPhone app, but the immediate MVP is macOS-only. This avoids iOS background execution, signing, simulator, and App Store constraints while proving the product loop:

1. Add or select matches locally.
2. Track score/status.
3. Evaluate at halftime.
4. Notify only for tied or one-goal halftime scores.

## Tooling Constraint

The current machine has Command Line Tools rather than full Xcode selected. Use SwiftPM commands and a generated `.app` bundle through `script/build_and_run.sh`. Do not depend on XCTest or Swift Testing yet; continue using `swift run HalftimeAlertKitTestRunner` for automated checks.

## File Structure

- Modify `Package.swift`: add executable product and target `HalftimeAlertMac`.
- Create `Sources/HalftimeAlertKit/Domain/MatchStatus.swift`: normalized match status.
- Create `Sources/HalftimeAlertKit/Domain/MatchSnapshot.swift`: normalized score snapshot.
- Create `Sources/HalftimeAlertKit/Rules/HalftimeAlertRule.swift`: pure halftime alert rule.
- Create `Sources/HalftimeAlertKit/Providers/ScoreProvider.swift`: replaceable provider protocol.
- Create `Sources/HalftimeAlertKit/Providers/MockScoreProvider.swift`: deterministic local score source.
- Modify `Sources/HalftimeAlertKitTestRunner/main.swift`: verify the rule without XCTest.
- Create `Sources/HalftimeAlertMac/App/HalftimeAlertMacApp.swift`: macOS SwiftUI app entry point.
- Create `Sources/HalftimeAlertMac/App/AppDelegate.swift`: foreground activation for bundled SwiftPM app launch.
- Create `Sources/HalftimeAlertMac/Models/LocalMatch.swift`: UI-facing editable match model.
- Create `Sources/HalftimeAlertMac/Stores/MatchMonitorStore.swift`: local watchlist state and alert dispatch.
- Create `Sources/HalftimeAlertMac/Services/DesktopNotifier.swift`: macOS local notification bridge.
- Create `Sources/HalftimeAlertMac/Views/ContentView.swift`: root split-view layout.
- Create `Sources/HalftimeAlertMac/Views/MatchListView.swift`: watchlist sidebar.
- Create `Sources/HalftimeAlertMac/Views/MatchDetailView.swift`: score/status editor and decision explanation.
- Create `Sources/HalftimeAlertMac/Views/AddMatchView.swift`: add-match sheet.
- Create `Sources/HalftimeAlertMac/Views/SettingsView.swift`: local API key status.
- Create `script/build_and_run.sh`: one command to build, bundle, launch, and verify.
- Create `.codex/environments/environment.toml`: Codex app Run action.

## Tasks

### Task 1: Core Alert Logic

- [ ] Add `MatchStatus`, `MatchSnapshot`, and `HalftimeAlertRule`.
- [ ] Update `HalftimeAlertKitTestRunner` with checks for tied, one-goal, two-goal, and pre-halftime states.
- [ ] Run `swift run HalftimeAlertKitTestRunner`.
- [ ] Commit the core logic.

### Task 2: macOS SwiftUI App Shell

- [ ] Add `HalftimeAlertMac` to `Package.swift`.
- [ ] Create app entry point and foreground activation delegate.
- [ ] Create a split-view UI with watchlist sidebar, detail pane, add sheet, and settings pane.
- [ ] Run `swift build`.
- [ ] Commit the app shell.

### Task 3: Local Monitoring Behavior

- [ ] Create `MatchMonitorStore` with editable local matches.
- [ ] Evaluate matches through `HalftimeAlertRule`.
- [ ] Prevent duplicate alerts for the same halftime state.
- [ ] Wire the detail view controls to score/status changes.
- [ ] Run `swift run HalftimeAlertKitTestRunner` and `swift build`.
- [ ] Commit the monitoring behavior.

### Task 4: Desktop Notification And Run Script

- [ ] Add `DesktopNotifier` using `UserNotifications`.
- [ ] Add `script/build_and_run.sh` that builds `HalftimeAlertMac`, stages `dist/HalftimeAlertMac.app`, reads `Config/Secrets.xcconfig` into `API_FOOTBALL_KEY` without printing it, and launches the bundle.
- [ ] Add `.codex/environments/environment.toml` with a Run action.
- [ ] Run `./script/build_and_run.sh --verify`.
- [ ] Commit the runnable macOS MVP.

## Done Criteria

- `swift run HalftimeAlertKitTestRunner` passes.
- `swift build` passes.
- `./script/build_and_run.sh --verify` launches a foreground macOS app process.
- The UI lets the user add a match, change score/status, and see whether halftime would trigger an alert.
- Notification requests are local-only and do not expose the API key.
