# Working on 慎独 ShenDu

SwiftUI + SwiftData app for iPhone and iPad (iOS 18+). See the README for what it is and how to run it.

## Build and check

```
xcodebuild -project ShenDu.xcodeproj -scheme ShenDu -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=<a simulator>' CODE_SIGNING_ALLOWED=NO build
```

- If `xcodebuild` says it needs Xcode, prefix with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.
- There are no tests. Verify by launching in a simulator and looking, on **both an iPhone and an iPad** (the iPad layout is different: sidebar and two columns).
- `simctl` cannot tap. Reach screens with the debug launch arguments listed in `CONTRIBUTING.md` (`-hasOnboarded YES -seedDemo YES -startTab N -open …`); add a new one when a screen cannot be reached.
- New files under `ShenDu/` join the target automatically. Do not edit `project.pbxproj` to add them.

## Conventions

- **Models stay iCloud-ready:** every property has a default, every relationship is optional with an inverse, nothing unique. Register new models in `ShenDuApp.swift`.
- **Wording lives in `Support/Content.swift`.** Tone is plain and kind: no streaks, no guilt, no exclamation marks.
- **Reuse `Support/Theme.swift`:** `Screen`, `Columns`, `.card()`, the `Theme` colours.
- Agents cannot hear. For anything involving sound, give the owner files to listen to and let them choose.

## Pull requests

- One per feature, each on its own branch off `main`, kept to one commit (amend and `--force-with-lease`).
- `main` is rebase-only. Merge by commenting `/merge` on the pull request.
- Only merge what the owner approved at its current commit.
- The description says what changed, what was checked, and what was not. Include **screenshots** of changed screens, iPhone and iPad, sample data only.

Screenshots go on the `pr-assets` branch, one folder per pull request:

```
git worktree add /tmp/pr-assets pr-assets
mkdir /tmp/pr-assets/pr-<number> && cp <screenshots> /tmp/pr-assets/pr-<number>/
git -C /tmp/pr-assets add -A && git -C /tmp/pr-assets commit -m "Screenshots for pull request <number>"
git -C /tmp/pr-assets push origin pr-assets
```

```
<img src="https://raw.githubusercontent.com/MatthewZhang473/ShenDu/pr-assets/pr-<number>/<name>.png" width="300">
```
