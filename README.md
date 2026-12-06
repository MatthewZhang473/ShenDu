<p align="center">
  <img src="ShenDu/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="120" alt="ShenDu app icon">
</p>

# 慎独 ShenDu

A personal discipline and self-improvement app for iOS.

> 莫见乎隐，莫显乎微，故君子慎其独也。<br>
> Be watchful over yourself, most of all when alone. (《中庸》)

## What it does

<table>
  <tr>
    <th width="20%">Today</th>
    <th width="20%">Rescue</th>
    <th width="20%">Breathe</th>
    <th width="20%">Reflect</th>
    <th width="20%">Progress</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/today.png" width="100%" alt="Today screen"></td>
    <td><img src="docs/screenshots/rescue.png" width="100%" alt="Rescue screen"></td>
    <td><img src="docs/screenshots/breathe.png" width="100%" alt="Breathe screen"></td>
    <td><img src="docs/screenshots/reflect.png" width="100%" alt="Reflect screen"></td>
    <td><img src="docs/screenshots/progress.png" width="100%" alt="Progress screen"></td>
  </tr>
  <tr>
    <td align="center" valign="top">Daily check-ins and the habits you chose</td>
    <td align="center" valign="top">A two-minute pause for difficult moments</td>
    <td align="center" valign="top">Guided breathing, with natural sounds</td>
    <td align="center" valign="top">A place to write whenever something is on your mind</td>
    <td align="center" valign="top">How the days have gone over time</td>
  </tr>
</table>

On iPad the same screens sit beside a sidebar:

<img src="docs/screenshots/today-ipad.png" width="500" alt="Today on iPad">

## Run it

Requires Xcode 16 or later (built with Xcode 27.2, iOS 18+).

1. Open `ShenDu.xcodeproj` in Xcode.
2. Choose an iPhone or iPad simulator in the device menu at the top.
3. Press ⌘R.

To put it on your own device, see [Install on your iPhone or iPad](docs/INSTALL.md).

## Layout

| Path | Contents |
|---|---|
| `ShenDu/Models/` | SwiftData models: habits, check-ins, rescue sessions, reflections, reminders |
| `ShenDu/Views/` | One file per screen |
| `ShenDu/Support/Content.swift` | All quotes, suggested habits and Rescue wording |
| `ShenDu/Support/Theme.swift` | Colours and shared styles |
| `ShenDu/Support/NotificationManager.swift` | Local notification scheduling |

## More

- [Install on your iPhone or iPad](docs/INSTALL.md)
- [Contributing](CONTRIBUTING.md): sample data and pull requests
- [Credits](CREDITS.md)
