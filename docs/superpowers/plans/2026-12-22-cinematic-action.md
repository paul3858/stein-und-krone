# Filmszenen mit mehr Aktion Implementation Plan

> Die Umsetzung beginnt nach Freigabe des Plans. Für die Ausführung gelten die Rollen und Übergaben aus [AGENTS.md](../../../AGENTS.md).

## Stand ACTION-031

Die Projektleitung hat die vollständige Umsetzung beauftragt. Die zehn Welten und fünf Ereignisse sind integriert. Technische Prüfungen und gerenderte Stichproben stehen im [Prüfbericht](../../../reports/REVIEW_REPORT.md). Die persönliche Beurteilung der Inszenierung durch die Projektleitung bleibt offen.

## Ziel

Besondere Schachzüge sollen durch Bewegung, Verwandlung und sichtbare Ursache und Wirkung spannend werden. Uhrwerk dient als spielbare Referenz. Die übrigen neun Welten erhalten eigene Ideen.

## Grundlage

[Art Direction](../../ART_DIRECTION.md) · [Architektur](../../ARCHITECTURE.md) · [Prüfbericht ACTION-030](../../../reports/archive/ACTION-031/REVIEW_REPORT.md)

Der Ausgangsstand ACTION-030 zeigte eine normale Figur, eine thematische Form und die Rückkehr mit neu erzeugten Filmfiguren. ACTION-031 übergibt die tatsächlichen Figurenobjekte vom Brett in den Filmraum und zurück. Das Projekt nutzt absolute Fortschrittswerte und getrennte Filmräume.

## Technischer Ansatz

Godot 4.7.1 und GDScript bleiben die Grundlage. Die Weltskripte steuern die räumliche Aktion über den vorhandenen absoluten Fortschritt. Der Direktor und die Filmvorbereitung behalten die Zuständigkeit für Wiedergabe, Überspringen und Ressourcen. Der lokale Node-Generator liefert bei Bedarf angepasste Klangfolgen. Für die sichtbaren Originale wird eine kontrollierte Übergabe zwischen Brett und Filmraum geplant.
## Gestaltungsziele

- Die handelnde Figur ist am Anfang und Ende erkennbar. Es ist dasselbe Figurenobjekt, das auf dem Brett steht. Dazwischen verändert es seine Silhouette deutlich.
- Jede Szene zeigt eine Vorbereitung, eine entschlossene Bewegung, eine sichtbare Wirkung und eine körperlich nachvollziehbare Rückkehr.
- Nach Möglichkeit löst die Hauptaktion eine zweite Bewegung im Raum aus. Licht, Klang und Kamera folgen der sichtbaren Ursache.
- Schnelle und langsame Abschnitte wechseln sich ab. Stillstand bekommt einen klaren Zweck. Die Kamera lässt Kontakt und Ergebnis erkennen.
- Auch geschlagene Figuren und beteiligte Rochadefiguren verwenden ihre tatsächlichen Brettobjekte. Ihre Reaktionen passen zu Material und Rolle. Der Schwerpunkt bleibt bei der handelnden Figur.
- Rochade, Umwandlung, Matt, Turm- und Damenschlag erhalten eigene Abläufe. Beim Schlag prägt auch der angreifende Figurentyp die Bewegung.
- Normale Züge behalten ihre kurze Dauer. Kleine Verbesserungen an Ausholen und Landung bleiben möglich, sobald die großen Szenen überzeugen.
- Die bisherigen Längen bleiben für die erste Probe erhalten. Falls Pausen trotz besserer Choreografie langweilig wirken, wird eine kürzere Fassung zum Vergleich vorgeschlagen.

## Vorschläge für Uhrwerk

| Ereignis | Sichtbarer Ablauf |
| --- | --- |
| Turmschlag | Der Angreifer spannt sich gegen ein Zahnrad vor. Ein kurzer schwerer Schlittenlauf trifft den Turm, dessen Krone kippt. Gegengewichte fangen den Rückstoß ab. |
| Damenschlag | Versetzte Ringe öffnen die Figur. Ein kurzer beschleunigter Bogen schließt die Ringe am Kontakt. Die Gegengewichte laufen nacheinander aus. |
| Rochade | König und Turm koppeln an zwei Führungen an. Beide fahren zeitversetzt auf ihren Wegen und rasten mit getrennten Akzenten wieder ein. |
| Umwandlung | Der Bauer hebt eine Hemmung an. Schalen öffnen sich, Bauteile ordnen sich zur gewählten Figur, danach schließen sich die Schalen. |
| Matt | Ein mehrteiliger Verschluss schließt sich um den gegnerischen König. Die handelnde Figur bleibt sichtbar. Die Konstruktion fährt in klar getrennten Schritten zurück. |

Kamera und Licht folgen dem jeweiligen Ereignis. Ein kurzer Blick auf den Kontakt kann zwischen einer ruhigen Nahansicht und einer räumlichen Ansicht liegen. Lichtwechsel und Klangspitzen sollen den Kontakt markieren. Kamerawackeln bleibt abschaltbar.

## Vorschläge für die übrigen Welten

Die folgenden Ideen sind Entwürfe für die spätere Ausarbeitung. Jedes Ereignis bekommt eine eigene Bewegung innerhalb des jeweiligen Materials und Raums.

| Welt | Eigene Bewegungsgrundlage |
| --- | --- |
| Stein | Felslagen gleiten gegeneinander. Eine keilende Fuge setzt weitere Schichten in Bewegung. |
| Verwunschener Wald | Wurzeln wachsen um die Figuren, spannen sich und rollen sich als Blätter zurück. |
| Vulkanschmiede | Gussplatten werden verdichtet. Glühende Ränder kühlen in versetzten Schritten ab. |
| Wintergarten | Frost verzweigt sich über Glas. Gelenkige Scheiben öffnen sich und tauen am Ende sichtbar auf. |
| Korallenriff | Gerichtete Strömung öffnet Polypen nacheinander. Korallenäste federn zeitversetzt zurück. |
| Sternenobservatorium | Armillarringe kreuzen sich. Eine Linse verschiebt ihren Fokus durch den Raum. |
| Kaiserporzellan | Glasierte Schalen klappen auf. Goldene Nähte folgen den bewegten Flächen. |
| Jadepalast | Siegelplatten verschieben sich und treiben ineinandergreifende Tore an. |
| Polarlicht | Gebogene Kristallfächer öffnen sich. Lichtbänder brechen an den Facetten und ziehen wieder ein. |

### Szenenideen nach Ereignis

Die Ideen sind Ausgangspunkte für die Ausarbeitung nach der Uhrwerk-Abnahme. Turm- und Damenschlag bezeichnen hier die geschlagene Figur. Die Bewegung des Angreifers variiert zusätzlich nach seinem Figurentyp.

| Welt | Turm wird geschlagen | Dame wird geschlagen | Rochade | Umwandlung | Matt |
| --- | --- | --- | --- | --- | --- |
| Stein | Eine Schicht kippt und stößt den Turm aus seiner Fassung | Ein Bogen spannt sich, die Fuge öffnet sich erst beim Kontakt | Zwei Widerlager gleiten auf getrennten Bahnen ein | Ein Steinblock spaltet sich entlang seiner Adern zur gewählten Figur | Gewölbekeile schließen sich um den König |
| Verwunschener Wald | Eine Wurzel hebt den Turm an und federt zurück | Ein schneller Wurzelbogen spannt sich, Blätter rollen nach | Zwei Triebe wachsen in getrennten Bögen und verwurzeln sich | Eine Knospe öffnet sich und entfaltet die neue Silhouette | Ranken wachsen um den König und rollen sich wieder ein |
| Vulkanschmiede | Eine Presse verdichtet die Gussplatte unter dem Turm | Ein glühender Gussrand kühlt nach einem kurzen Presshub aus | Zwei Formen werden nacheinander auf der Schiene versetzt | Schmelzfluss füllt eine Form, die nach dem Abkühlen aufgeht | Die Ofenkammer schließt, ihre glühenden Ränder verlöschen |
| Wintergarten | Eine Glasscheibe kippt und lässt den Turm gleiten | Ein Frostlauf verzweigt sich bis zum Kontakt und taut zurück | Zwei Glasflügel schwenken mit unterschiedlichem Nachlauf | Ein Eiskern teilt sich in Facetten der gewählten Figur | Frost schließt ein verzweigtes Fenster um den König |
| Korallenriff | Eine Strömung biegt einen festen Korallenast, der zurückfedert | Eine Welle läuft durch mehrere sich öffnende Polypen | Zwei Äste folgen gegenläufigen Wasserbahnen | Ein Polyp öffnet sich und bildet die neue Figur aus | Ein Korallenkranz schließt sich, Blasen steigen zeitversetzt auf |
| Sternenobservatorium | Eine wandernde Linse verschiebt den Turm auf ihrer Bahn | Sich kreuzende Armillarringe richten ihren Fokus auf die Dame | Zwei Himmelskörper wechseln auf getrennten Orbitalbahnen | Eine Sternkarte faltet sich zur gewählten Figur | Ringbahnen schließen sich im Fokus des Königs |
| Kaiserporzellan | Eine gekippte Schale setzt den Turm seitlich ab | Glasiertes Porzellan klappt in versetzten Schichten auf | Zwei Schirme führen die Figuren auf eigenen Bögen | Schalen öffnen sich, goldene Nähte verbinden die neue Form | Ein Fächer glasierten Porzellans schließt sich um den König |
| Jadepalast | Eine Siegelplatte hebt und verschiebt den Turm | Ineinandergreifende Tore rasten nacheinander ein | Zwei Jadetore öffnen sich entlang getrennter Wege | Versetzte Siegelplatten bilden die gewählte Figur | Mehrere Palasttore schließen sich um den König und ruhen aus |
| Polarlicht | Ein Kristallfächer kippt unter dem Turm zurück | Ein Lichtband bricht sich an sich öffnenden Facetten | Zwei Lichtbahnen führen Figuren in versetzten Kurven | Kristallrippen entfalten sich zur neuen Form | Gebogene Eisrippen schließen den Raum um den König |
## Rahmenbedingungen

- Godot 4.7.1 und vorhandene Renderpfade bleiben nutzbar.
- Das Design der Brettmodelle, Schachregeln, Zugprotokoll und gespeicherter Spielstand bleiben unverändert. Die Figurenobjekte wechseln für die Darstellung vorübergehend den Raum.
- Überspringen funktioniert ab dem ersten Moment. Reduzierte Bewegung, Licht- und Wackeleinstellungen bleiben wirksam.
- Geometrie und Klang werden möglichst vorbereitet und wiederverwendet. Der erste besondere Zug darf keine zusätzliche ungebremste Ladepause erhalten.
- Keine neuen externen Abhängigkeiten oder Agentenänderungen.

## Übergabe der Originalfiguren

Die bisherige Figurenfabrik kann während der Vorbereitung für unsichtbare Platzhalter dienen. Sobald der Film startet, wird das jeweilige tatsächliche Figurenobjekt in den Filmraum übernommen. Die Verwandlung arbeitet mit seinem sichtbaren Modell und ergänzenden thematischen Bauteilen. Die Originalfigur wird beim Wechsel weder ersetzt noch freigegeben.

Vor der Übergabe werden Elternknoten, lokale Transformation, Sichtbarkeit und Eingabeeinstellungen gesichert. Bei Rückkehr, Abbruch oder Überspringen werden die Objekte vor dem Freigeben des Filmraums an die Partie zurückgegeben. Die Zugauflösung setzt ihre endgültigen Brettpositionen. Bei einem Schlag entfernt erst der normale Zugabschluss das Opfer. Bei Rochade und entdecktem Matt werden die tatsächlich beteiligten Figuren verwendet.

Für die Umwandlung beginnt der echte Bauer die Szene. Die nach den Schachregeln gewählte neue Figur übernimmt am Ende. Die Übergabe darf weder die Stellung noch das Zugprotokoll verändern.

## Prüfungsfokus

- Überspringen während Vorbereitung, Kontakt und Rückkehr stellt die korrekte Partie und die ursprünglichen Figurenobjekte wieder her. Beim Schlag wird das Opfer erst durch den normalen Zugabschluss entfernt.
- Bei Umwandlung beginnt der echte Bauer die Verwandlung. Am Ende steht die für die Partie gewählte neue Figur, auch bei sofortigem Überspringen.
- Reduzierte Bewegung und ausgeschaltete Lichteffekte lassen Zugergebnis und Rückmeldung verständlich.
- Wiederholtes Abtasten und Sprünge im Fortschritt erzeugen dieselbe Pose ohne anwachsende Zustände.
- Kalte Starts, vorbereitete Starts und kleine Fenster bleiben getrennt prüfbar.

## Etappe 1 · Ausgangsstand messen

**Dateien**

- Lesen · `cinematics/world_base.gd`, `cinematics/world_clockwork.gd`, `cinematics/film_identity.gd`
- Prüfen · `tests/cinematics/review_action_render.gd`, `tests/cinematics/review_action_rhythm.gd`

- [ ] Uhrwerk mit allen fünf Ereignissen und verschiedenen Angreifern als Ausgangsstand aufnehmen. Auftritt, Hauptaktion, Kontakt und Rückkehr in Echtzeit ansehen.
- [ ] Dauer, auffällige Pausen, Kontaktzeit, Vorbereitung und Bildzeiten festhalten. Gleiche Szene und Einstellungen für den späteren Vergleich verwenden.
- [ ] Abnahme durchführen. Der Vergleich muss erkennen lassen, ob die neue Bewegung stärker und verständlicher wirkt.

## Etappe 2 · Spielbare Uhrwerk-Probe

**Dateien**

- Ändern · `cinematics/world_clockwork.gd`, bei Bedarf `cinematics/clockwork_escapement.gd`
- Übergabe integrieren · `game.gd`, `cinematics/director.gd`, `cinematics/film_identity.gd` und `cinematics/film_preparation.gd`
- Bei belegtem Bedarf ändern · `cinematics/film_identity.gd`, `cinematics/world_base.gd`
- Prüfen · `tests/cinematics/world_clockwork_test.gd`, `tests/cinematics/review_action_rhythm.gd`, `tests/cinematics/review_action_factory.gd`

- [x] Die tatsächlichen Figurenobjekte aus der Partie an die Filmidentität übergeben. Ihre Instanzidentität während der Szene erhalten. Die Vorbereitung darf die Brettobjekte noch nicht verschieben.
- [x] Turmschlag und Damenschlag mit unterschiedlichen Bewegungswegen, Reaktionen und Nachbewegungen gestalten. Die Figurentypen unterscheiden.
- [x] Rochade, Umwandlung und Matt mit eigenen Mechanismen ergänzen.
- [x] Kamera, Licht und die vorbereiteten Klangfolgen auf die Kontaktmomente abstimmen.
- [x] Anfang, Kontakt und Rückkehr als gerenderte Stichproben prüfen. Rhythmus-, Figuren- und Überspringtests ausführen.
- [x] Einen Übergabetest für Instanzidentität und Rückgabe ergänzen. Elternknoten, Transform, Sichtbarkeit und Prozessmodus prüfen.
- [ ] Die Wirkung von Uhrwerk im Spiel durch die Projektleitung beurteilen lassen. Die vollständige Umsetzung wurde bereits beauftragt.

## Etappe 3 · Neun Welten ausarbeiten

**Dateien**

- Ändern · `cinematics/world_stone.gd`, `world_forest.gd`, `world_forge.gd`, `world_winter.gd`, `world_coral.gd`, `world_astral.gd`, `world_porcelain.gd`, `world_jade.gd`, `world_aurora.gd` unter `cinematics/`
- Klangquelle · `tools/synthesize_cinematic_films.mjs` und betroffene Dateien unter `audio/films/`
- Prüfen · `tests/cinematics/review_worlds.gd`, `tests/cinematics/review_audio.gd`, `tests/cinematics/review_action_render.gd`

- [x] Die Übergabe der Originalobjekte in allen Welten nutzen. Bewegungswege, Raumeingriffe und Reaktionen je Welt gestalten.
- [x] Die Weltgruppen mit eigenen Mechanismen, Licht, Ton und Kamera ausarbeiten und gerenderte Stichproben prüfen.
- [x] Die Prüfung aller 50 Welt-Ereignis-Kombinationen und der Figurenwechsel durchführen.

## Etappe 4 · Leistung und Bedienbarkeit

**Dateien**

- Prüfen und bei Bedarf ändern · `cinematics/film_preparation.gd`, `cinematics/director.gd`, `cinematics/room_air.gd`
- Prüfen · `tests/cinematics/film_preparation_test.gd`, `tests/cinematics/film_framing_test.gd`, `tests/cinematics/film_runtime_quality_test.gd`

- [x] Geometrie und Materialien vorbereiten oder bündeln. Die Start- und Bildzeiten getrennt messen.
- [ ] Vorher und nachher auf demselben Gerät in Forward+ und Compatibility messen. Vorbereitung, Übernahme und Bildzeiten getrennt erfassen. Ziel ist eine stabile Bildrate ohne zusätzliche Startspitzen.
- [x] Überspringen, reduzierte Bewegung, Licht- und Wackeleinstellungen sowie Fensterwechsel prüfen.
- [x] Windows- und Webexport prüfen. Browserstart und Partieansicht wurden erreicht. Auch im zweiten Durchlauf unterbrach die Browser-Debugverbindung die Bildaufnahme. Die vollständige Filmszene im Browser bleibt ungeprüft.

## Etappe 5 · Abnahme

**Dateien**

- Prüfen · `tests/cinematics/review_action_factory.gd`, `tests/cinematics/review_action_rhythm.gd`, `tests/cinematics/review_audio.gd`, `tests/gameplay/chess_rules_regression_test.gd`
- Dokumentieren · `reports/DEVELOPMENT_REPORT.md`, `reports/REVIEW_REPORT.md`

- [x] Unabhängig prüfen lassen, ob Regeln, Spielstand und Rückkehr unverändert funktionieren.
- [ ] Gerenderte Stichproben und echte Wiedergabe vergleichen. Die Projektleitung beurteilt besonders Spannung, erkennbare Aktion und Unterschiede zwischen Welten.
- [x] Testbelege, Messgrenzen und offene Punkte im Bericht festhalten.

## Prüfaufrufe

Mit dem vorhandenen Godot-Editor in $godotExe ausführen. Die Grafikprüfung benötigt ein Grafikfenster.

~~~powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/original_transfer_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/clockwork_action_motion_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/review_action_rhythm.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/review_action_factory.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/review_worlds.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/review_audio.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_preparation_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/gameplay/chess_rules_regression_test.gd
& $godotExe --path . --rendering-method forward_plus --audio-driver Dummy --resolution 1280x800 --script res://tests/cinematics/review_action_render.gd -- --skin=clockwork --event=castle --preview --transition-samples --evidence
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x800 --script res://tests/cinematics/review_action_render.gd -- --all --no-images
~~~

Gerenderte Beispiele für alle fünf Uhrwerk-Ereignisse und weitere Welten liegen unter [ACTION-031](../../../reports/evidence/ACTION-031/). Die Prüfgrenzen stehen im [Prüfbericht](../../../reports/REVIEW_REPORT.md).
