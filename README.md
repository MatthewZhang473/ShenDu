# 慎独 ShenDu

A personal discipline and self-improvement app for iPhone and iPad: daily check-ins, habits, a Rescue flow for difficult moments, progress over time, and daily reminders. Supportive, no streaks, no guilt. All data stays on the device.

## Run it

Requires Xcode 16 or later (built with Xcode 27.2, iOS 18+).

1. Open `ShenDu.xcodeproj` in Xcode.
2. Choose an iPhone or iPad simulator in the device menu at the top.
3. Press ⌘R.

To run on your own device, select the ShenDu target → Signing & Capabilities, pick your team, and change the bundle identifier to something unique.

### Sample data

In debug builds, launch arguments (Product → Scheme → Edit Scheme → Run → Arguments) fill the app with sample history:

```
-hasOnboarded YES -seedDemo YES
```

`-startTab 0…3` opens a specific tab; `-open rescue` or `-open checkin` opens that screen directly.

## Layout

| Path | Contents |
|---|---|
| `ShenDu/Models/` | SwiftData models: habits, check-ins, rescue sessions, reminders |
| `ShenDu/Views/` | One file per screen |
| `ShenDu/Support/Content.swift` | All quotes, suggested habits and Rescue wording |
| `ShenDu/Support/Theme.swift` | Colours and shared styles |
| `ShenDu/Support/NotificationManager.swift` | Local notification scheduling |

## Ideas for later

- Screen Time monitoring and app-usage nudges (needs Apple's Family Controls entitlement)
- An encouraging chatbot using the user's own API key
