<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Sync epics and tickets with gg jira

## Motivation

- `gg jira` synced the user stories of a project management repo with
  Jira. The repos now plan in epics, and the tickets shall reach Jira too.

## Strategy

- Take gg_jira 0.2, which syncs epics and tickets, and describe the new
  behaviour in the README.

## What changed

- gg requires `gg_jira: ^0.2.0`.
- `gg jira push` takes the files to send, or `--all` for every new or
  changed epic and ticket; without either it sends nothing.
- A ticket that is in no active or future sprint goes into the sprint of
  `jira.jsonc`; gg jira never creates a sprint.
- gg_multi_workspace 4.29.0 reserves `jira` as a gg command name, so no
  new repository can be named after it.

## Result

- One `gg jira push` brings epics and their tickets to Jira, linked, and
  only the files that were named.
