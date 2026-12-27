# Szenenlabor

Das lokale Szenenlabor zeigt die vorhandenen Filmräume unabhängig von einer Partie. Es verwendet die gleichen Welt-, Zeit- und Klangskripte wie das Spiel. Die Figuren erscheinen als Filmvorschaumodelle. Brettübergang und tatsächliche Originalbindung werden im Spiel geprüft.

## Start

Im Projektordner mit Godot 4.7.1 starten. `$godotExe` bezeichnet den lokalen Godot-Konsolenpfad.

```powershell
& $godotExe --path . --script res://tools/cinematic_studio.gd
```

Für Compatibility kann `--rendering-method gl_compatibility` ergänzt werden. Der normale Projektstart bleibt unverändert.

## Bedienung

- Welt, Ereignis, Figur und Seite wählen. Bei Rochade und Umwandlung werden die beteiligten Figuren automatisch festgelegt.
- Bei Matt lassen sich Schlag und Umwandlung gesondert aktivieren. Für einen Schlag kann die betroffene Figur gewählt werden.
- Mit Abspielen oder der Leertaste starten und pausieren. Der Regler springt direkt zu einer Filmposition.
- Tempo verändert die Wiedergabegeschwindigkeit. Der Ton folgt der Filmzeit und wird bei Pause oder Sprung neu ausgerichtet.
- Licht und Kamerawackeln lassen sich zur Sichtprüfung umschalten. Ton kann stummgeschaltet werden.
- Einzelbild speichern schreibt die aktuelle 3D-Vorschau ohne Bedienoberfläche nach `.godot/cinematic-studio/`. Der Dateiname enthält Welt, Ereignis, Seite und Zeitposition.
- Die Vorschau passt sich dem Fenster an. Sehr große Fenster werden auf höchstens 1920 × 1080 Renderpixel begrenzt.

Die Vorschau konstruiert Räume synchron. Ein Wechsel kann auf schwächeren Rechnern kurz dauern. Das Labor prüft keine Schachlegalität. Für echte Zug- und Abbruchtests dient die Spielintegration.

## Prüfungen

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/cinematic_studio_cin038_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tools/cinematic_studio.gd -- --smoke-test
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tools/cinematic_studio.gd -- --smoke-test
```

Der Kopflos-Test prüft Kontext, Ressourcen und reproduzierbare Kameraposen aller 50 Welt-Ereignis-Paare. Der Studiotest wechselt Räume und Zeitpositionen und kontrolliert den Lebenszyklus. Eine Sicht- und Hörprüfung mit grafischem Fenster und Audiogerät bleibt für die gestalterische Abnahme sinnvoll.
