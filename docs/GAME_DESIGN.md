# Game Design

## Vorhandener Spielablauf

Das Startmenü führt über „Neue Partie“ zur Spielwelt-Auswahl. Die Liste zeigt vollständige Namen und den Auswahlstatus. Die Szenenvorschau spielt den gebackenen Beispielzug der fokussierten Spielwelt ab. Bei reduzierter Bewegung bleibt sie statisch. Die Anordnung passt sich der Fensterbreite an. [Menüskript](../menu_front.gd)

Eine lokale Partie beginnt auf dem klassischen 8 × 8-Brett. Zwei Personen spielen abwechselnd am selben Gerät. Eine Figur kann per Klick oder Antippen ausgewählt und zum Ziel bewegt werden. Es gibt auch Ziehen und Ablegen. Freie Ziele und Schlagziele erhalten verschiedene Markierungen. Eine ungültige Ablage führt die Figur zu ihrem Ausgangsfeld zurück. Nach dem Zug richtet sich die Brettansicht auf die nächste Seite aus.

Es gibt einen fortsetzbaren lokalen Spielstand. Eine neue Partie ersetzt ihn nach Bestätigung. Pausenmenü, Remisangebot, Remisreklamation und Aufgeben sind aus der Partie zugänglich. Die Übersicht zeigt Zugnotation und gruppierte geschlagene Figuren. Ältere Züge öffnen eine separate Stellungsvorschau. Auf schmalen Fenstern öffnet der vollständige Verlauf über dem Brett und auf großen Fenstern kann er daneben stehen. Nach Partieende steht die Revanche mit Skin- und Farbwahl zur Verfügung. [Spiel und HUD](../game.gd) · [Partieübersicht](../match_overview.gd)

## Spielregeln

Der Regelkern behandelt die Grundregeln einschließlich Schach, Matt, Patt, Rochade, En passant und freier Wahl zwischen Dame, Turm, Läufer und Springer bei der Umwandlung. Eine begrenzte seitenspezifische Suche erkennt zusätzlich kurze Zugfolgen, die jede Mattmöglichkeit ausschließen. Bei Aufgeben zählt die Mattmöglichkeit der gegnerischen Seite. Für Fälle außerhalb der Suchgrenzen gilt die bisherige lokale Wertung. Das laufende Spiel hat keine Schachuhr. [Regelimplementierung](../chess_rules.gd)

## Vorhandene Präsentationspakete

| Skin | Figuren und Arena | Eigene Nahaufnahmen |
| --- | --- | --- |
| Stein | Steinfiguren mit Metallakzenten in der Königshalle | Gewölbe, Wachgang, Kapelle, Thronsaal |
| Verwunschener Wald | Holzfiguren auf einer bewachsenen Lichtung | Wurzelgewölbe, Baumstumpf, Quellbecken, alte Eiche |
| Vulkanschmiede | Eisen und Obsidian in der Vulkanhalle | Lavabecken, Schmiedepresse, Gussofen, Steinbrücke |
| Wintergarten | Porzellan und Frostglas im Gewächshaus | Rosenpavillon, Treppe, Brunnen, Hauptkuppel |
| Uhrwerk | Mechanische Metallfiguren und eine Plattform im Uhrwerk | Pendel, Schlagwerk, Aufzugswerk, Zeigerachse |
| Korallenriff | Verzweigte Korallenformen und Riffarchitektur | Thematische Ereignisräume |
| Sternenobservatorium | Armillarringe, Sternkarten und astronomische Räume | Thematische Ereignisräume |
| Kaiserporzellan | Glasierte Figuren und gestufte Dächer | Thematische Ereignisräume |
| Jadepalast | Kantige Siegelformen und Palastarchitektur | Thematische Ereignisräume |
| Polarlicht | Schräge Kristallfinnen und Wellenreliefs | Thematische Ereignisräume |

Die Sonderinszenierungen konzentrieren sich auf Damen- und Turmschlag, Umwandlung und Matt. Längere Sequenzen lassen sich überspringen. Einstellungen bieten getrennte Lautstärke für Zugeffekte und Atmosphäre sowie Optionen für reduzierte Bewegung, Kamerawackeln und intensive Lichteffekte. Sechs interne Demo-Stellungen bleiben im Quellcode für Entwicklungszwecke erhalten. Die reguläre Skin-Wahl enthält keinen Demo-Auswahlpunkt. Der historische Baseline-Lauf prüfte die fünf damaligen Pakete. Neuere Prüfungen der zehn Startpfade und Sonderzüge stehen im Prüfbericht. [Präsentationspakete](ARCHITECTURE.md) · [Interne Stellungen](../game.gd) · [Prüfbericht](../reports/REVIEW_REPORT.md)
