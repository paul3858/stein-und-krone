# Studio Office · STUDIO-044

- Status **Abgeschlossen**, unabhängig geprüft
- Git-Stand **master ohne ersten Commit**, Arbeitsdateien unversioniert
- Umfang **Eigenständige lokale Anwendung**. Schachregeln und Spielmechaniken blieben unverändert.

## Umsetzung

Studio Office ist ein separates Godot-Projekt unter [studio-office](../studio-office/README.md). Der [Windows-Starter](../studio-office/Studio%20Office.cmd) öffnet das Büro. Sieben individuell gestaltete Arbeitsplätze, Besprechungstisch, Zoom, Drehung, Auswahl und Detailansicht sind enthalten. Aufgaben und Ereignisse erscheinen in eigenen Ansichten. Der Demo-Modus kennzeichnet Beispieldaten sichtbar.

Der Manager meldet bestätigte Arbeitsschritte über [Write-StudioEvent.ps1](../studio-office/Write-StudioEvent.ps1). Die lokale JSONL-Datei wird regelmäßig gelesen. Unbekannte und veraltete Zustände werden gekennzeichnet. Bei einer frischen gemeldeten Übergabe bewegen sich Absender und Empfänger zum Tisch. Der gemeldete Status des Empfängers bleibt erhalten.

Die installierte Codex-Version bietet App-Server-Ereignisse für verbundene Sitzungen. Studio Office ist nicht mit dem bestehenden Desktop-Chat verbunden und verwendet deshalb den vereinbarten expliziten Statusweg. Es liest keine Chatdateien.

## Prüfungen

- Windows-Starter öffnete ein echtes Fenster. Der Testprozess wurde anschließend geschlossen.
- Godot 4.7.1, Headless-Dashboard und Ereignistests bestanden. Zoom, Drehung, Auswahl, Übergabe, Screenshot-Laden, ungültige Zeilen, veraltete Meldungen und Demo-Trennung wurden geprüft.
- Ein echtes Manager-Ereignis für STUDIO-044 wurde aus dem lokalen Protokoll gelesen und bestätigt.
- Grafischer Compatibility-Test bei 1280 × 800 und 800 × 650 auf einer RTX 4060 bestanden. [Gesichtete Demo-Aufnahme](evidence/STUDIO-044/office-demo.png).
- Die Bündelung statischer Geometrie senkte die gemessenen Zeichenaufrufe von 689 auf 225 pro Bild. Die gemessenen rund 10 ms pro Bild gelten für diese Testhardware mit VSync und sind keine Zusage für andere Rechner.
- Der Prüfer bestätigte die Korrekturen für veraltete Ereignisse und Empfänger bei Übergaben. Keine blockierenden Befunde.

## Grenzen

Die Figurenbewegungen sind symbolisch und geben ausschließlich gemeldete Zustände wieder. Neue Meldungen erfordern den lokalen Schreibaufruf. Eine automatische Verbindung zum laufenden Codex-Desktop-Chat wurde nicht eingerichtet. Weitere Laptop-Hardware wurde nicht vermessen.
