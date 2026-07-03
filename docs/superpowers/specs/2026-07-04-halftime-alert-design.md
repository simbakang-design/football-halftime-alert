# Football Halftime Alert Design

## Summary

This project is an iPhone app for a football fan who wants to sleep through late-night matches unless the game is still worth watching at halftime. The user selects 2-5 matches before sleeping. When a monitored match reaches halftime, the app checks the score. If the teams are tied or separated by one goal, the app sends a local notification with a noticeable sound. If the gap is two or more goals, it stays quiet.

The first implementation will be a native SwiftUI MVP for iPhone 16. It will use a replaceable score data interface so the app can start with simulated data and then connect to API-Football using the user's local API key.

## Goals

- Let the user create a short nightly watchlist of 2-5 matches.
- Show each match's teams, kickoff time, score, match status, and alert decision state.
- Alert only when halftime score difference is 0 or 1.
- Keep real API keys out of Git and out of committed source code.
- Support manual score/status correction for testing and future API-data delays.
- Keep the architecture ready for a future backend/push-notification version.

## Non-Goals

- Do not build a full league schedule browser in the MVP.
- Do not depend on a live football API before the local UI and alert rule are working.
- Do not attempt to create iOS system Clock alarms. The MVP uses app notifications.
- Do not commit the user's real API-Football key.

## User Workflow

1. The user opens the app before sleeping.
2. The user adds 2-5 matches by entering teams and kickoff time.
3. The app starts monitoring each match.
4. The match list shows a compact card for each fixture.
5. At halftime, the app evaluates the score gap.
6. If the gap is 0 or 1, the app sends a local notification with sound.
7. If the gap is 2 or more, the app does not notify.
8. The user can manually adjust score/status in the match detail screen.

## Product Screens

### Match List

The main screen is a dense but friendly nightly watchlist. It should show:

- App title: Halftime Alerts.
- Add button.
- Match cards for the active night.
- Teams, kickoff time, current score, and status.
- A human-readable state such as `Monitoring halftime`, `Will alert if HT now`, or `No alert if still 2-goal gap at HT`.

### Add Match

The add screen should capture:

- Home team.
- Away team.
- Kickoff time.
- Optional external fixture ID once API-Football is enabled.
- Score source mode, initially simulated.

### Match Detail

The detail screen should support:

- Current score and match status.
- Manual score correction.
- Manual status correction for testing halftime behavior.
- A visible explanation of whether the current state would trigger an alert.

## Alert Rule

The rule is intentionally small and testable:

- Trigger only when match status is halftime.
- Compute absolute score difference.
- Alert when the difference is 0 or 1.
- Do not alert when the difference is 2 or more.
- Do not alert more than once for the same match halftime.

Examples:

- `0-0`, `1-1`, `2-2`: alert.
- `1-0`, `2-1`, `3-2`: alert.
- `2-0`, `3-1`, `4-1`: no alert.

## Architecture

The app should be split into small units with clear boundaries:

- `Match`: local persisted match configuration and current display state.
- `MatchSnapshot`: normalized score data returned by any score provider.
- `ScoreProvider`: protocol for fetching scores.
- `MockScoreProvider`: deterministic test data for MVP development.
- `APIFootballScoreProvider`: real API-Football integration.
- `HalftimeAlertRule`: pure decision logic for whether to alert.
- `NotificationScheduler`: local notification permission and delivery.
- `MatchStore`: local state and persistence.
- SwiftUI screens: match list, add match, match detail, settings.

The first build should wire `MockScoreProvider` by default. API-Football can be enabled once the Xcode project is in place and the user's local key is configured.

## API-Football Integration

API-Football will be the planned first real provider because its free plan includes football fixtures and live score access with a daily request limit.

Requests use the header:

```text
x-apisports-key: <local API key>
```

Likely endpoints:

- Live matches: `https://v3.football.api-sports.io/fixtures?live=all`
- Single fixture lookup: `https://v3.football.api-sports.io/fixtures?id=<fixture id>`

The app should map API responses into `MatchSnapshot` before business logic sees them. The alert rule should not depend on API-Football response shapes.

## Local API-Key Configuration

The user has created:

```text
Config/Secrets.xcconfig
```

That file should contain:

```text
API_FOOTBALL_KEY = <user's real API-Football key>
```

The real file is ignored by Git. The committed template is:

```text
Config/Secrets.xcconfig.example
```

When the Xcode project exists, `Secrets.xcconfig` should be attached to the app target build configuration. The key can then be bridged into the app through an Info.plist value, for example `APIFootballKey = $(API_FOOTBALL_KEY)`.

For personal MVP use, this is acceptable. For a public App Store release, a backend should hold the API key and the app should call that backend instead.

## iOS Background And Notification Notes

The product goal is sleep-before-kickoff setup with automatic halftime notification. iOS does not allow arbitrary third-party apps to run continuous background polling forever. The MVP should still model this workflow, but the implementation must be honest about platform limits.

MVP strategy:

- Use local notifications for alert delivery.
- Use simulated or foreground-refreshable data while proving the UI and rule.
- Keep the polling/monitoring service replaceable.

Future reliable strategy:

- Run score polling on a backend.
- Have the backend evaluate halftime scores.
- Send push notifications to the iPhone when a match should wake the user.

## Error Handling

The app should handle:

- Missing API key: show setup guidance and keep mock provider available.
- API quota exceeded: show a clear message and pause live fetching.
- Network failure: show last known score and a stale-data state.
- Unknown match status: do not alert unless the app can confidently identify halftime.
- Duplicate halftime checks: do not send duplicate notifications for the same fixture.

## Testing

Unit tests should cover:

- Alert rule for tied, one-goal, and two-goal halftime scores.
- No alert before halftime.
- No duplicate alert for an already-alerted match.
- API response mapping into normalized snapshots.
- Missing API key behavior.

Manual testing should cover:

- Add 2-5 matches.
- Edit score/status manually.
- Trigger an alert-eligible halftime state.
- Trigger a non-alert halftime state.
- Verify notification permission flow.

## Implementation Decisions

- Minimum target: iOS 17.0. This keeps modern SwiftUI patterns available while comfortably supporting the user's iPhone 16.
- Project shape: create a normal SwiftUI iOS app project, with core alert-rule and provider logic kept in small files that can be unit tested.
- First real API-Football flow: search fixtures by date and team names, then let the user pick the intended fixture from matching results. Do not require the user to manually find or enter fixture IDs.
