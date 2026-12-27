# Studio Office

Ein eigenständiges Godot-Fenster für das Stein-&-Krone-Team. Das Büro und seine Animationen sind symbolische Visualisierungen lokaler Statusmeldungen. Ohne Meldungen steht ein Agent auf „Unbekannt“. Meldungen älter als 120 Sekunden werden als veraltet angezeigt.

## Windows-Start

1. Im Ordner `studio-office` die Datei **Studio Office.cmd** doppelt anklicken. Bei Entwicklungsaufträgen startet der Manager das Fenster automatisch. Es bleibt im Vordergrund und kann jederzeit geschlossen werden.
2. Der Starter sucht Godot über `GODOT_BIN`, den PATH und den bekannten lokalen Godot-4.7.1-Pfad. Bei einer anderen Installation `GODOT_BIN` in der startenden Umgebung auf die vollständige EXE setzen. Ein bereits gestartetes Fenster wird wiederverwendet.
3. Mit dem Mausrad zoomen, mit gedrückter rechter Maustaste drehen und einen Arbeitsplatz anklicken. Die Rollenwahl bietet einen zweiten Weg zum Detailfenster. Der Demo-Schalter zeigt klar markierte Beispieldaten.

Das Fenster kann neben Codex und dem Spiel laufen. Es öffnet ein separates Projekt unter `studio-office/app`. Das Hauptspiel ignoriert diesen Ordner über `.gdignore`. Für den Start wird Godot 4.7 benötigt. Es werden keine externen Dienste gestartet.

Das Fenster bleibt unter Windows im Vordergrund, bis du es schließt oder minimierst. Ein lokaler Heartbeat verhindert doppelte Starts. Die Godot-Benutzerdaten für Studio Office liegen unter `studio-office/data/runtime`. Ein neuer echter Manager-Status mit `working` startet das Fenster bei Bedarf erneut.

## Echte Meldungen

Der installierte Codex-CLI-Stand bietet mit [Codex app-server](https://developers.openai.com/blog/codex-as-a-platform) Ereignisse für eine vom Client verbundene Sitzung. Studio Office verbindet sich nicht mit dem bestehenden Desktop-Chat und liest keine Chatdateien. Für die laufende Manager-Arbeit verwenden wir deshalb explizite, bestätigte Statusmeldungen.

Der Manager schreibt bei tatsächlichem Fortschritt oder einer erhaltenen Übergabe aus dem Projektordner beispielsweise

```powershell
& .\studio-office\Write-StudioEvent.ps1 -TaskId 'SK-123' -Agent manager -Status working -Description 'Prüfung der Menüführung begonnen'
& .\studio-office\Write-StudioEvent.ps1 -TaskId 'SK-123' -Agent pruefer -Status done -Description 'Menüprüfung übergeben' -Tests @('Menütest bestanden') -Files @('tests/ui/menu_flow_test.gd')
```

Diese Beispiele nur mit tatsächlich zutreffenden Angaben ausführen. Subagenten übergeben ihren Status an den Manager, der ihn einträgt. Erlaubte Rollen sind `manager`, `entwickler`, `pruefer`, `technical_artist`, `game_designer`, `ui_designer` und `asset_creator`. Statuswerte sind `working`, `waiting`, `meeting`, `done`, `problem` und `unknown`. Eine gemeldete Übergabe mit `meeting` benötigt `-HandoffTo <andere Rolle>`. Optional sind `-Files`, `-Tests`, `-Problems` und `-Screenshot` mit einem relativen PNG/JPG-Pfad unter `reports/evidence/`.

Der Writer setzt UTC-Zeitstempel und schreibt UTF-8-JSONL nach `studio-office/data/events.jsonl`. Das Fenster liest die Datei regelmäßig. Der Demo-Modus schreibt keine Live-Ereignisse. Ungültige oder unvollständige Zeilen werden übersprungen. Die Anzeige liest höchstens die letzten 256 KiB und zeigt höchstens 300 Ereignisse. Die lokale Ereignisdatei ist von Git ausgeschlossen.

Keine Zugangsdaten, privaten Modellgedanken, vollständigen Chats oder unnötigen personenbezogenen Daten eintragen. Der Writer prüft kurze Texte und einige typische Geheimnisformate. Die inhaltliche Prüfung bleibt beim meldenden Agenten.

## Technische Prüfung

Die Anwendung ist von den Schachregeln getrennt. Prüfskripte liegen unter `studio-office/app/tests` und `studio-office/tests`. Grafische Prüfungen benötigen einen funktionierenden Godot-Renderer.

Mit der lokalen Godot-Konsolen-EXE lässt sich der Ereignisleser aus dem Projektordner prüfen

```powershell
& $godot --headless --path studio-office/app --script ../tests/event_store_test.gd
```

Für den Dashboard-Test zuerst mit `-LogPath` einen separaten Testpfad verwenden und dort eine explizite Testmeldung für `manager` mit Status `working` schreiben. Danach `--script res://tests/dashboard_smoke.gd -- --log <Testpfad>` übergeben. Mit `--capture <PNG-Pfad>` und grafischem Renderer entsteht eine gekennzeichnete Demo-Aufnahme. `res://tests/live_event_check.gd -- --task <Aufgaben-ID>` liest ausschließlich das echte lokale Protokoll. `res://tests/render_budget.gd` misst grafische Bildintervalle und Zeichenaufrufe.
