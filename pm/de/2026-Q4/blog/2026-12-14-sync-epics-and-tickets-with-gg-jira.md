<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Epics und Tickets mit gg jira abgleichen

## Motivation

- `gg jira` hat die User Stories eines Projektmanagement-Repos mit Jira
  abgeglichen. Die Repos planen jetzt in Epics, und auch die Tickets sollen
  nach Jira.

## Strategie

- gg_jira 0.2 übernehmen, das Epics und Tickets abgleicht, und das neue
  Verhalten in der README beschreiben.

## Was sich geändert hat

- gg verlangt `gg_jira: ^0.2.0`.
- `gg jira push` nimmt die zu übertragenden Dateien, oder `--all` für jedes
  neue oder geänderte Epic und Ticket; ohne beides überträgt es nichts.
- Ein Ticket, das in keinem aktiven oder künftigen Sprint ist, kommt in den
  Sprint aus `jira.jsonc`; gg jira legt nie einen Sprint an.
- gg_multi_workspace 4.29.0 reserviert `jira` als gg-Befehlsnamen, so kann
  kein neues Repository danach benannt werden.

## Ergebnis

- Ein `gg jira push` bringt Epics und ihre Tickets verknüpft nach Jira, und
  nur die Dateien, die genannt wurden.
