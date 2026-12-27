# Bekannte Probleme und offene Nachweise

## SKI-001 · Visual Lab startet nicht vollständig

**Status:** Korrigiert. Das Visual Lab übergibt das ausgewählte Opfersymbol an `capture_imprint()`. 52 von 52 Skripten laden. Heller und dunkler Schlag, Neustart, reduzierte Bewegung und Arenaumschaltung wurden geprüft. [Visual Lab](../visual_lab.gd) · [Prüfbefehl](TESTING.md#bestätigten-visual-lab-fehler-reproduzieren)

## SKI-002 · Git hat noch keine Vergleichsbasis

**Status:** Bestätigt. `master` enthält keinen Commit. Git meldet keinen Remote und keine versionierten Dateien. Die Baseline identifiziert den Ausgangsstand per SHA-256-Dateimanifest. [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md)

## SKI-003 · Startumgebung und Exporte

**Status:** Bestätigte Lücken im Projektordner. Der verwendete Godot-Editor liegt lokal in Downloads. Im Projekt fehlen Exportprofile, CI-Konfiguration und eine versionierte automatisierte Testsuite. Der lokale Standardordner für Export-Templates zeigte keine installierte Version. Windows- und Browserexport sowie echtes Mobilgerät und Browser sind weiterhin offen.

## SKI-004 · Einzelne Frame-Spitzen beim Skin-Wechsel

**Status:** Verbessert, weiter offen. Die Bühne und die Arena werden in aufeinanderfolgenden Frames eingebaut. In der warmen Forward+-Stichprobe sanken die Spitzen insbesondere beim Rückwechsel von Uhrwerk zu Stein. Beim Wald überschritten vier von fünf Freigabeframes der gezielten Nachmessung weiterhin 50 ms. Im Wintergarten mit leerem Godot-Cache dauerte das erste Renderintervall mit sichtbarem Brett auf beiden getesteten Renderern etwa 1,68 Sekunden. [Messungen BUGFIX-001](../reports/archive/BUGFIX-001/DEVELOPMENT_REPORT.md#nachmessung-der-startspitzen)

## SKI-005 · Shader-Cache-Meldungen in Windows Compatibility

**Status:** In der lokalen Testumgebung beobachtet. Der Desktop-Lauf mit OpenGL Compatibility schrieb wiederholt `f.is_null()` aus `_save_to_cache` ins Protokoll. Menü, alle fünf Bretter und die Damenschlag-Sequenzen erreichten ihre Prüfpunkte. Ursache und Auftreten in einer normalen Desktop- oder Browserausführung sind separat zu prüfen. Die Bilder zeigen zudem abweichende Schatten und Kontraste, besonders im Wintergarten. [Renderer-Vergleich](../reports/DEVELOPMENT_REPORT.md#rendering-und-performance)

## SKI-006 · Bodenzeichnung im Wurzelgewölbe

**Status:** Für Windows Compatibility anhand der fixierten Referenzpose korrigiert. Die Aufhellung liegt im Material des Gewölbebodens. Die Umgebungsbeleuchtung und der Forward+-Pfad verwenden ihre bisherigen Werte. [Messwerte und Bildbelege](../reports/DEVELOPMENT_REPORT.md#rendering-und-performance)

## SKI-007 · Erster Klick nach abgebrochenem Start

**Status:** Korrigiert. Der Startdialog zeigt die Bereinigung an und stellt anschließend die Bedienung und den Fokus wieder her. Die unabhängige Forward+-Prüfung bestätigte auch den ersten Klick nach Freigabe und den Schutz des Spielstands. [Prüfbericht BUGFIX-001](../reports/archive/BUGFIX-001/REVIEW_REPORT.md)

## SKI-008 · Brettrahmen am Fensterrand oder hinter der Übersicht

**Status:** Korrigiert. Die normale Brettkamera passt den projizierten Rahmen beim Stillstand und während der Drehung an die verfügbare Fläche an. Die Prüfungen decken den Rand zur Übersicht und kompakte Fenster ab. [Prüfbericht BUGFIX-001](../reports/archive/BUGFIX-001/REVIEW_REPORT.md)

## SKI-009 · Stein-Halle verdeckt das Brett beim Seitenwechsel

**Status:** Korrigiert. Bei 390 × 720 bleibt das Brett beim Wechsel zu Schwarz und zurück zu Weiß auch im ersten gerenderten Bild nach der Drehung sichtbar. Das wurde in Forward+ und Compatibility geprüft. [Prüfbericht BUGFIX-001](../reports/archive/BUGFIX-001/REVIEW_REPORT.md)

## SKI-010 · Audio-Ressourcenwarnung beim Schließen während des Skin-Wechsels

**Status:** Korrigiert. Beim Beenden hält das Spiel auch den Klickton der Oberfläche an. Fünf Nachprüfungen im Headless-Modus schlossen während einer laufenden Skin-Vorbereitung ohne Ressourcen- oder Skriptwarnung. [Entwicklungsbericht BUGFIX-001](../reports/archive/BUGFIX-001/DEVELOPMENT_REPORT.md)

## SKI-011 · Uhrwerk-Atmosphäre bleibt beim Fensterschluss im Audiomixer

**Status:** Korrigiert. Der produktive Schließpfad stoppt die Wiedergabe und wartet innerhalb einer begrenzten Frist auf ihre Freigabe. Die Nachprüfung deckt reguläres und pausiertes Spiel mit aktiver Atmosphäre ab. [Prüfbericht BUGFIX-001](../reports/archive/BUGFIX-001/REVIEW_REPORT.md)

## SKI-012 · Bewegungseinstellung während eines Zuges

**Status:** Korrigiert. Beim Aktivieren reduzierter Bewegung während eines kurzen Zuges oder Seitenwechsels wird die laufende Animation vollständig abgeschlossen. Der Zug und sein Verlauf werden einmal übernommen. [Prüfbericht BUGFIX-007](../reports/archive/KNIGHT-VIS-008/REVIEW_REPORT.md)

## SKI-013 · Fehlende Flächen an Figuren

**Status:** Korrigiert. Beim Zusammenfassen von Figurenflächen gingen bei den fünf neuen Spielwelten Geometrien verloren. Besonders sichtbar war das am Kopf des Korallenriff-Springers. Die Flächen werden vor dem Zusammenfassen einheitlich indiziert. [Prüfbericht KNIGHT-VIS-008](../reports/REVIEW_REPORT.md)

## Noch offene Prüfabdeckung

- Startstellungs-Perft, fünf zusätzliche Perft-Stellungen und gezielte Remisfälle bestehen. Die Mattprüfung erfasst beweisbare Fälle im festgelegten Suchbudget. Größere und tiefere Stellungen können offen bleiben. Zuvor zu spät beendete aktive Spielstände können nach der strengeren Replay-Prüfung abgelehnt werden. [Regeln](../chess_rules.gd) · [Speichern](../local_save.gd)
- Bildzeiten liegen für einen Rechner und zwei Desktop-Renderer vor. Bildzeiten auf schwächerer Hardware, Arbeitsspeicherverlauf, echte Touch-Bedienung, akustische Abnahme und Browser benötigen eigene Prüfungen. Die Kameraposen wurden geometrisch geprüft. Bei den visuellen Stichproben lag der Schwerpunkt auf der Grundstellung und dem Damenschlag. [Teststrategie](TESTING.md)
