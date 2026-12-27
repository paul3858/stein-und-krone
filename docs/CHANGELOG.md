# Änderungsverlauf

## Unveröffentlicht

### Zweite Korrekturrunde BASELINE-001 · 18. Dezember 2026

- Jeder Skin-Wechsel bereitet das spielbare Brett schrittweise vor. Auch beim Rückwechsel zu Stein stehen Nebenräume und zusätzliche Dekoration erst nach der Brettfreigabe an.
- Nach einem Startabbruch bleibt der Dialog bis zur Bereinigung offen. Der nächste Klick und der Tastaturfokus werden gemeinsam mit dem Menü freigegeben. [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md)

### Pflichtkorrekturen BASELINE-001 · 18. Dezember 2026

- Partieende und Aufgeben verwenden einen gemeinsamen Ergebnistyp und erkennen zusätzlich nachweislich erzwungene tote Stellungen.
- Aktive Spielstände werden am ersten automatischen Partieende abgewiesen. Die Zugfolge wird dabei am Datenträger erhalten.
- Schlagversuche im Visual Lab verwenden das gewählte Opfersymbol. Der Wechsel zu den drei Handwerks-Skins bereitet das spielbare Brett zuerst vor und reicht die Arenadetails stufenweise nach.
- Die Bodenzeichnung im Wurzelgewölbe ist in Windows Compatibility wieder sichtbar. [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md)

### Produkt-Baseline BASELINE-001 · 17. Dezember 2026

- Funktionsumfang und Architektur anhand von Quellcode, Ressourcen und Godot-Läufen geprüft. Perft, Sonderregeln, Speicherung, 30 Demo-Kombinationen und Fensterlayouts erfasst.
- Erste gerätegebundene Render-Messungen und visuelle Referenzaufnahmen für Forward+ und den Compatibility-Pfad am Windows-PC erstellt. Die dokumentierte Blockade des Visual Labs bestätigt.
- Architektur, Spielablauf, bekannte Probleme, Roadmap und Teststrategie auf die erhobenen Befunde aktualisiert. Der produktive Projektbestand ist unverändert. [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md)

### Entwicklungseinrichtung · 17. Dezember 2026

- Projektbestand mit Godot-Version, Architektur, Spielfunktionen und technischen Einschränkungen dokumentiert.
- Gemeinsame Projektregeln um Zuständigkeiten, Entwicklungszyklus, Freigaben und Abschlussbedingungen ergänzt. Die Richtlinien für Spielgefühl und Präsentation übernommen.
- Rollengrundlagen für Entwickler, Prüfer und Verbesserer angelegt. Berichtssystem mit Aufgaben-ID, Git-Stand, Status und Belegen eingerichtet.
- Für die Bestandsaufnahme einen Headless-Smoke-Test ausgeführt. Der bestehende Parse-Fehler im Visual Lab ist als SKI-001 erfasst. [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md) · [Bekannte Probleme](KNOWN_ISSUES.md)

### Vorgefundener Produktstand

Lokale Partie, Spielstand, Verlauf, Revanche, Kronenmenü und fünf Skin-Pakete waren im Arbeitsstand bereits vorhanden. Für diese Features ist in diesem Repository kein Commit- oder Releaseverlauf hinterlegt. Frühere Gestaltungsaufträge sind weiterhin im [Verbesserungsprompt](../VERBESSERUNGSPROMPT.md) verfügbar.
