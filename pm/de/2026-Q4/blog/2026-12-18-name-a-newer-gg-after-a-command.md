<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Nach einem Befehl auf ein neueres gg hinweisen

## Motivation

- Ein Nutzer arbeitete mit einem gg, das eine Woche hinter dem neuesten
  Release lag. Zwei Fixes für sein Problem waren schon veröffentlicht;
  nichts hat ihn darauf hingewiesen
- gg hat nie nachgesehen, ob es eine neuere Version gibt

## Änderung

- `WarnOutdatedGg` fragt die pub.dev-API nach dem neuesten gg, höchstens
  einmal am Tag; die Antwort liegt in `~/.gg/gg_latest.json`
- `runGg` startet die Abfrage zusammen mit dem Befehl und gibt danach
  `gg <neueste> is available, you have <installierte>. Update with
  dart pub global activate gg` aus
- Sie blockiert nie: Die Abfrage wartet höchstens drei Sekunden, jeder
  Fehler bleibt still, eine Vorabversion zählt nie als neuer
- Aus mit `GG_NO_UPDATE_CHECK` und auf CI (`CI` ist gesetzt). `--version`
  gibt nur die Version aus
- Nur `bin/gg.dart` schaltet sie ein: Wer `runGg` einbettet, liefert sein
  eigenes gg aus

## Tests

- Der Hinweis, der Tages-Cache, ein unlesbarer oder nicht schreibbarer
  Cache, eine scheiternde Abfrage, Vorabversionen, die Antwort von pub.dev,
  die Umgebungsschalter
- `runGg` zeigt den Hinweis nach dem Befehl, wartet auf kein langsames
  pub.dev und lässt `--version` unverändert
