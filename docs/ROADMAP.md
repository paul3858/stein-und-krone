# Entwicklungsplan · Stein & Krone

## Ziel und Vorgehen

Die Projektleitung hat Grafik und Spielgefühl als ersten Schwerpunkt gewählt. Wir verbessern die zehn vorhandenen Spielwelten schrittweise und bewahren die Lesbarkeit des Schachbretts. Performance und korrekte Spielzustände werden bei jedem Paket mitgeprüft.

Vor jedem konkreten Änderungspaket klären wir kurz die Wünsche der Projektleitung. Eine kleine Spielprobe dient als Entscheidungshilfe, bevor ein Stil auf mehrere Welten übertragen wird. Die fünf vereinbarten Etappen und ihre Prüfungen sind unten festgehalten.

## Ausgangspunkt

Vorhanden sind lokales Schach zu zweit, ein fortsetzbarer Spielstand, zehn Spielwelten, thematische Arenen und Plattformen, Zug- und Schlaginszenierungen sowie Ton- und Darstellungseinstellungen. Das Hauptmenü und die Spielwelt-Auswahl sind vorhanden. Jüngst wurden fehlende Figurenflächen in den fünf neueren Welten korrigiert.

Die bekannten Grenzen stehen in [Bekannte Probleme](KNOWN_ISSUES.md). Die [Art Direction](ART_DIRECTION.md) beschreibt die bestehende Gestaltung. Prüfungen und Bedienpfade stehen in der [Teststrategie](TESTING.md).

Die vertiefte Gestaltung der besonderen Filmszenen und ihre Prüfmatrix stehen im [Filmplan CIN-038](CINEMATIC_ROADMAP.md). Das [Szenenlabor](CINEMATIC_STUDIO.md) ermöglicht die getrennte Vorschau.

## Etappe 1 · Grafische Referenz und Lesbarkeit

- [x] Korallenriff als vorgeschlagene Referenz im laufenden Spiel prüfen. Eine feste Kameraposition, Grundstellung und einen Schlag aufnehmen. Uhrwerk als Vergleich für bewegte Szenerie heranziehen.
- [x] Silhouetten, Feldfarben, Schatten, Materialglanz und Kontrast prüfen. Fehlende Flächen, flackernde Flächen und verdeckte Felder zuerst korrigieren.
- [x] Eine überarbeitete Referenz mit gezieltem Hauptlicht, weicher Aufhellung und ruhigen Hintergrunddetails gestalten. Vorher und nachher bei gleicher Kamera vergleichen.

**Abnahme**

- Alle sechs Figurenarten und beide Seiten sind in normaler Spielansicht erkennbar.
- Auswahl und legale Ziele bleiben auch bei Bewegung sichtbar.
- Vorher- und Nachherbilder sowie eine Messung der Bildzeiten liegen vor. Die Projektleitung entscheidet über die Richtung.

## Etappe 2 · Bewegung, Treffer und Klang

- [x] Normalzug, Schlag und Seitenwechsel auf unmittelbare Rückmeldung und flüssige Übergänge prüfen. Bewegungen mit klar erkennbarem Kontakt und kurzem Nachschwingen abstimmen.
- [x] Bauern-, Springer-, Läufer-, Turm- und Damenschläge nach Opfer und Spielwelt unterscheiden. Die vorhandenen Spezialinszenierungen für Turm, Dame, Umwandlung und Matt auf Timing und Überspringen prüfen.
- [x] Geräusche mit dem sichtbaren Kontakt synchronisieren. Lautstärke, Atmosphäre und Zugeffekte abstimmen. Licht und Partikel so dosieren, dass das Brett lesbar bleibt.

**Abnahme**

- Zug, Kontakt und Ergebnis sind bei normalem Tempo verständlich.
- Reduzierte Bewegung, deaktiviertes Kamerawackeln und gedämpftes Licht funktionieren einzeln.
- Ein Normalzug und mehrere Schlagarten werden im Spiel geprüft. Längere Sequenzen lassen sich überspringen, ohne den Zug doppelt zu übernehmen.

## Etappe 3 · Eigenständige Spielwelten

- [x] Die bestätigte Referenz auf die fünf neueren Welten übertragen. Korallenriff nutzt verzweigte Formen, das Sternenobservatorium Instrumentenringe, Kaiserporzellan gestufte Dächer, der Jadepalast kantige Siegel und Polarlicht schräge Kristallformen.
- [x] Figuren, Brettplattform und Bodenobjekte je Welt gemeinsam prüfen. Bewegte Details wie Ringe, Polypen oder Laternen gezielt einsetzen.
- [x] Die ursprünglichen fünf Welten stichprobenartig auf denselben Qualitätsstandard prüfen. Nur bestätigte Schwächen überarbeiten.
- [x] Betroffene Menükarten und Vorschauclips bei Bedarf neu erzeugen und mit dem Spielbild vergleichen.

**Abnahme**

- Jede Welt ist anhand von Formen und Objekten aus der Spielansicht unterscheidbar.
- Figuren und Felder bleiben frei sichtbar. Figurenflächen und Posen bestehen die Geometrie- und Animationstests.
- Bei reduzierter Bewegung bleiben Szenerie und Bedienung verständlich.

## Etappe 4 · Performance und Bedienung

Diese Prüfung begleitet die visuellen Etappen. Hier werden verbleibende Engpässe gezielt bearbeitet.

- [x] Start, Skin-Wechsel und laufende Partie mit gleicher Auflösung, Kamera und Stellung messen. Kalte und warme Starts getrennt erfassen. Bildzeit, Spitzen und Zeichenaufrufe dokumentieren.
- [x] Teure Lichtquellen, Schatten, Partikel und Geometrie anhand der Messung untersuchen. Bei Bedarf Details bündeln oder außerhalb der Sichtweite reduzieren.
- [x] Menü, Spielwelt-Auswahl und Brett bei kleinen Fenstern, Maus, Tastatur und Touch prüfen. Kontrast und Fokus verbessern, wo Eingaben schwer erkennbar sind.

**Abnahme**

- Eine wiederholbare Messreihe auf der Referenzhardware liegt vor. Als vorläufiges Ziel gelten flüssige 60 Bilder pro Sekunde im laufenden Spiel bei 1280 × 800. Abweichungen werden anhand der gemessenen Bildzeiten bewertet.
- Neue sichtbare Details verursachen keine ungeklärte Verschlechterung gegenüber der Referenz.
- Menü und Brett bleiben bei den geprüften Fenstergrößen bedienbar.

Die lokale RTX 4060 erreichte in den fünf neuen Welten bei 1280 × 800 und ausgeschaltetem VSync stabile Medianwerte von 1,5 bis 1,8 ms bei voller Hintergrundqualität. Während des Aufbaus traten längere Bildpausen auf. Zwei Prozessläufe erfassten Spielbarkeit und Hintergrundaufbau getrennt. Die Browserprüfung verwendete simulierte Berührung und schmale Fenster.

Ein sauberer Vorherstand mit identischen Bedingungen liegt ohne ersten Git-Commit nicht vor. Der Lichtvergleich prüft deshalb dieselbe Szene mit ein- und ausgeschalteter Projektion. Die Gesamtwirkung gegenüber einer früheren Spielversion bleibt offen. Physische Touchgeräte und weitere Grafikkarten wurden nicht geprüft.

## Etappe 5 · Stabilität und Auslieferung

- [x] Regeln und Spielstände mit vorhandenen Tests sowie gezielten Fällen für Rochade, En passant, Umwandlung, Remis und Partieende prüfen.
- [x] Start, Fortsetzen, Abbruch, Revanche und Einstellungswechsel testen. Kritische Änderungen am Spielzustand unabhängig prüfen lassen.
- [x] Windows- und Browserexport vorbereiten und auf den jeweiligen Zielgeräten prüfen. Benötigte externe Komponenten und Veröffentlichungen vorher mit der Projektleitung abstimmen.

**Abnahme**

- Die vereinbarten Regel-, Speicher-, Menü- und Grafiktests bestehen.
- Offene Hardware-, Browser- oder Touch-Prüfungen sind ausdrücklich dokumentiert.
- Ein erster versionierter Git-Stand wird nur nach Abstimmung mit der Projektleitung angelegt.

## Später · Zusätzliche Spielinhalte

Tutorials, weitere Spielmodi und zusätzliche Skins bleiben Vorschläge für eigene Aufträge. Sie sollen den vorhandenen Regelkern nutzen. Onlinepartien per Einladung sind für die Schlussphase vorgesehen. Dazu gehören nach bisheriger Planung Gastnamen, Schachuhr und Wiederverbindung. Umfang, Hosting und Datenschutz brauchen eine gesonderte Entscheidung.

## Stand der Etappen

Die Arbeitspakete der fünf Etappen sind umgesetzt und lokal geprüft. Die vereinbarte Lichtprobe wurde auf die fünf neuen Welten übertragen. Die automatische Hintergrundregelung, browserfeste Symbole und schmale Skin-Auswahl wurden zusätzlich korrigiert. Der [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md) enthält Messwerte und verbleibende Grenzen.
