<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Add gg jira and send HTTP through the host

## Motivation

- The user stories of a project management repo are synced with Jira.
  Until now this needed a Node script inside the DNA; now it is a command of
  gg, available wherever gg runs.
- An embedded gg, compiled to WebAssembly, has no sockets of `dart:io`. Its
  HTTP requests have to go through the host that embeds it.

## Strategy

- Register the command of `gg_jira` as `gg jira`.
- Route every request of `package:http` through `GgHost.http` when the host
  offers it, instead of adding a transport per command.
- Keep the behavior of the native gg unchanged.

## gg jira

- `gg jira status`, `pull`, `push` and `token` come from `gg_jira`.
- `jira` belongs to the commands that work the same in every mode.
- The README explains when to use `gg jira`: to keep the stories of the
  repo and the issues in Jira in step.
- `gg jira token` prints the guide to create and set the Jira token, with
  `gg jira status` as the check.

## HTTP through the host

- `GgHttpCallbacks` on `GgHost` send a request and return status, headers
  and body.
- `GgHttpClient` is a `package:http` client that hands each request to these
  callbacks.
- `runGg` runs the command inside `http.runWithClient` when the host offers
  HTTP. Every package that uses `package:http` then works in the embedded
  gg without knowing about it.
- Without the callbacks nothing changes: the default client of
  `package:http` is used.

## Dependency updates

- `gg_jira` is new: the sync with Jira and its command.
- `gg_one_core`: `RepoLock` and `GgRc` work without `pid`, `Platform` and
  random file access, so they run in the embedded gg.
- `gg_git`, `gg_one_commit` and `gg_multi_commit` read operating system and
  environment from `GgPlatformDelegate`.
- `gg_multi_workspace` reserves `jira` as a command name.

## Open Points

- More packages still read `Platform` directly and fail in the embedded gg
  once their command runs.
