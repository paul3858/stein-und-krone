# Prüfbericht · PLAY-041

- Status **Bestanden mit Einschränkungen beim Kaltstart und subjektiven Hörtest**
- Git-Stand **master ohne ersten Commit**, Arbeitsdateien unversioniert
- Godot 4.7.1 unter Windows, NVIDIA RTX 4060
- [Entwicklungsbericht](DEVELOPMENT_REPORT.md) · [Messung](../docs/PERF_041.md) · [Vorheriger Prüfbericht](archive/PLAY-041/REVIEW_REPORT.md)

## Partie und Bedienung

- Sechs vollständige automatisierte Partien mit 70 Halbzügen und zwei übersprungenen Filmen bestanden. Regelstand, Figurenpositionen, gespeicherte Stände und Matt wurden verglichen.
- Die zunächst zu strenge Prüfung erwartete beim mattgesetzten König die Ruheposition. Sie berücksichtigt jetzt die geneigte Endpose. Die Wiederholung bestand.
- Schachregression mit Perft 20, 400 und 8902, Spielstand, reduzierte Bewegung und Menüführung bestanden. Zehn Pauseversuche bestanden.

## Film und Klang

- 50 Filmfälle und 10.000 Zeitsamples mit 50 Kontakten bestanden. Die unabhängige Trajektorienprüfung bestand 60.000 Samples über 300 Rollenfälle.
- Grafische Stichproben liefen in allen zehn Filmwelten. In Stein, Uhrwerk, Wald und Koralle wurden Filmübergänge in der echten Spielszene aufgenommen und gesichtet.
- 50 Foley-Fälle und 300 Rollen-Mischungen bestanden. Der konservative Spitzenwert betrug 0,894, der Foley-Wert 0,349. Die Hörwirkung wurde nicht subjektiv abgehört.

## Performance

- Acht grafische Bildpaare für Wald und Koralle bestanden den Vergleich. Höchstens 16 von 256.000 Pixeln je Bild wichen um mehr als zwei Kanalstufen ab.
- Die Shader-Erzeugung wurde in vier wechselnden Messrunden schneller. Für die gesamte Raumkonfiguration und kalte Filmstarts ist kein stabiler Zeitgewinn belegt.
- Zwölf zusätzliche Shader-Prüfungen bestätigten getrennte Parameter und korrekte Ressourcenfreigabe. Die gestufte Aufwärmvariante blieb ein Versuch.
- Die gewählten Prüfungen umfassten lokale Partien und grafische Stichproben. Windows- und Web-Exporte wurden in diesem Auftrag nicht erneut erstellt.

[Protokolle und Aufnahmen](evidence/PLAY-041/)
