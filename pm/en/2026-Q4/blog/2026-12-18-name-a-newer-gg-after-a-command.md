<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Name a newer gg after a command

## Motivation

- A user ran gg a week behind the newest release. Two fixes for the
  problem in front of them were already published; nothing told them
- gg never looked whether a newer version exists

## Change

- `WarnOutdatedGg` asks the pub.dev API for the newest gg, at most once a
  day; the answer is kept in `~/.gg/gg_latest.json`
- `runGg` starts the lookup together with the command and, after it,
  prints `gg <newest> is available, you have <installed>. Update with
  dart pub global activate gg`
- It never blocks: the lookup waits three seconds at most, every failure
  stays silent, a prerelease never counts as newer
- Off with `GG_NO_UPDATE_CHECK`, and on CI (`CI` is set). `--version`
  prints the version only
- Only `bin/gg.dart` turns it on: an embedder of `runGg` ships its own gg

## Tests

- The hint, the daily cache, an unreadable or unwritable cache, a failing
  lookup, prereleases, the pub.dev answer, the environment switches
- `runGg` prints the hint after the command, waits for no slow pub.dev
  and keeps `--version` clean
