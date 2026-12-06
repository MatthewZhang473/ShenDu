# Contributing

## Build

Open `ShenDu.xcodeproj` in Xcode 16 or later and press ⌘R. There are no tests; check changes by running the app on both an iPhone and an iPad simulator, since the iPad layout is different.

## Sample data

In debug builds, launch arguments (Product → Scheme → Edit Scheme → Run → Arguments) fill the app with sample history:

```
-hasOnboarded YES -seedDemo YES
```

`-startTab 0…4` opens a specific tab (0 Today, 1 Rescue, 2 Progress, 3 Settings, 4 Reflect); `-open rescue`, `-open breathe`, `-open checkin` or `-open reflect` (with `-startTab 4`) opens that screen directly; `-noNotifications YES` skips the notification permission prompt; `-seedDuplicates YES` adds duplicate records to exercise the merge logic in `DataCleanup.swift`.

## Pull requests

One pull request per feature, each on its own branch off `main`. History on `main` is kept linear: pull requests are rebased, never merged with a merge commit.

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
