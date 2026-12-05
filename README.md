# 慎独 ShenDu

A personal discipline and self-improvement app for iPhone and iPad: daily check-ins, habits, a Rescue flow for difficult moments, a place for reflections, progress over time, and daily reminders. Supportive, no streaks, no guilt. All data stays on the device.

## Run it

Requires Xcode 16 or later (built with Xcode 27.2, iOS 18+).

1. Open `ShenDu.xcodeproj` in Xcode.
2. Choose an iPhone or iPad simulator in the device menu at the top.
3. Press ⌘R.

To put it on your own iPhone or iPad, see [Install on your iPhone or iPad](#install-on-your-iphone-or-ipad).

### Sample data

In debug builds, launch arguments (Product → Scheme → Edit Scheme → Run → Arguments) fill the app with sample history:

```
-hasOnboarded YES -seedDemo YES
```

`-startTab 0…3` opens a specific tab; `-open rescue`, `-open breathe` or `-open checkin` opens that screen directly; `-noNotifications YES` skips the notification permission prompt; `-seedDuplicates YES` adds duplicate records to exercise the merge logic in `DataCleanup.swift`.

The Reflect tab is `-startTab 4`; add `-open reflect` to start with a blank reflection.

## Install on your iPhone or iPad

The app is not on the App Store; you install it from Xcode onto your own device. A free Apple Account is enough. The same build runs on both iPhone and iPad, so repeat steps 3 to 6 for each device.

You need a Mac with Xcode 16 or later, a device on iOS or iPadOS 18 or later, and a cable for the first install.

1. **Add your Apple Account to Xcode.** Xcode → Settings → Accounts → **+** → Apple Account, and sign in.
2. **Set up signing.** Open `ShenDu.xcodeproj`, click the blue ShenDu project at the top of the left sidebar, select the **ShenDu** target, and open **Signing & Capabilities**. Tick *Automatically manage signing* and choose your name under *Team* (a free account shows as "Personal Team"). If Xcode says the bundle identifier is unavailable, change it to something of your own, for example `com.yourname.shendu`.
3. **Connect the device.** Plug it into the Mac, unlock it, and tap **Trust** when it asks whether to trust this computer.
4. **Turn on Developer Mode** (once per device). On the device: Settings → Privacy & Security → Developer Mode → on, then restart when prompted and confirm after it restarts. The option only appears after the device has been connected to Xcode.
5. **Install.** In Xcode, choose your device in the menu at the top of the window (where the simulators are listed) and press ⌘R. The first build for a device takes a few minutes while Xcode prepares it.
6. **Trust yourself as a developer** (free accounts, first install only). If the app refuses to open with "Untrusted Developer", go to Settings → General → VPN & Device Management on the device, tap your Apple Account under *Developer App*, and tap **Trust**. Then open the app again.

After the first install you can leave the cable out: in Xcode, Window → Devices and Simulators → select the device → tick *Connect via network*. The device then appears in the device menu whenever it is on the same Wi-Fi as the Mac.

### Keeping it installed

- **With a free Apple Account the app stops opening after 7 days.** Connect the device and press ⌘R again to renew it. Your data is kept, as long as you install over the top rather than deleting the app first. A free account can also have only three of its own apps on a device at a time.
- **With a paid Apple Developer Program membership** an install lasts a year, and you can use TestFlight to install without a cable.
- **Updating** is the same as installing: pull the latest code and press ⌘R with the device selected.
- **Deleting the app deletes its data.** Everything is stored on the device only (see [iCloud sync](#icloud-sync)).

## Layout

| Path | Contents |
|---|---|
| `ShenDu/Models/` | SwiftData models: habits, check-ins, rescue sessions, reflections, reminders |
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

## Sound credits

The breathing exercise plays one-minute excerpts of field recordings from Wikimedia Commons, trimmed, faded and level-adjusted. They are in `ShenDu/Sounds/`.

| Sound | File | Original | Author | Licence |
|---|---|---|---|---|
| Ocean waves | `ocean.m4a` | [Beach sounds South Carolina](https://commons.wikimedia.org/wiki/File:Beach_sounds_South_Carolina.ogg) | Anthropic42 at English Wikipedia | Public domain |
| Forest at dawn | `forest.m4a` | [Dawn chorus, West Dorset](https://commons.wikimedia.org/wiki/File:Dawnchorus-uk.ogg) | Silas S. Brown | Public domain |
| Pond at dusk | `pond.m4a` | [Nature sounds ambience in a Dordogne pond](https://commons.wikimedia.org/wiki/File:Nature_sounds_ambience_in_a_Dordogne_pond.ogg) | Glaneur de sons | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0) |

The pond recording's licence requires credit, which the app shows under Settings → About.

## Ideas for later

- Screen Time monitoring and app-usage nudges (needs Apple's Family Controls entitlement)
- An encouraging chatbot using the user's own API key
