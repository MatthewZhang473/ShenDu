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

`-startTab 0…3` opens a specific tab; `-open rescue` or `-open checkin` opens that screen directly; `-noNotifications YES` skips the notification permission prompt; `-seedDuplicates YES` adds duplicate records to exercise the merge logic in `DataCleanup.swift`.

## Layout

| Path | Contents |
|---|---|
| `ShenDu/Models/` | SwiftData models: habits, check-ins, rescue sessions, reminders |
| `ShenDu/Views/` | One file per screen |
| `ShenDu/Support/Content.swift` | All quotes, suggested habits and Rescue wording |
| `ShenDu/Support/Theme.swift` | Colours and shared styles |
| `ShenDu/Support/NotificationManager.swift` | Local notification scheduling |

## iCloud sync

The data model is ready for iCloud (CloudKit) sync but it is not switched on, because it needs a paid Apple Developer Program membership. To enable it: select the ShenDu target → Signing & Capabilities → add **iCloud** (tick CloudKit and create a container) and **Background Modes** (tick Remote notifications). No code changes are needed; SwiftData picks the container up automatically.

## Merging pull requests

History on `main` is kept linear: pull requests are rebased, never merged with a merge commit.

- Comment `/merge` on a pull request and the merge bot (`.github/workflows/merge-bot.yml`) rebases its commits onto `main`, merges, and deletes the branch.
- Comment `/rebase` to bring a pull request's branch up to date with `main` without merging it.
- The repository only allows **Rebase and merge**, so the button on the pull request page does the same thing.

If a pull request conflicts with `main`, the bot says so. Rebase it yourself, then try again:

```
git fetch origin
git rebase origin/main      # resolve conflicts, then: git rebase --continue
git push --force-with-lease
```

The bot cannot merge a pull request that changes files under `.github/workflows/`; use the button for those.

## Ideas for later

- Screen Time monitoring and app-usage nudges (needs Apple's Family Controls entitlement)
- An encouraging chatbot using the user's own API key
