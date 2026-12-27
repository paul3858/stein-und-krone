# Technische Entscheidungen

## DEC-001 · Bestehender Godot-Stand

**Status:** Bestehenden Stand dokumentiert.

Produktivcode bleibt kompatibel mit Godot 4.7 und dem lokal nachgewiesenen Patchstand 4.7.1. Forward+ ist der Desktop-Standard. Mobile und Web sind in der Projektdatei auf Compatibility gesetzt. Änderungen an Engine-Version oder Renderziel können Shader, Exporte und Performance betreffen und brauchen eigene Prüfungen. [Projektkonfiguration](../project.godot)

## DEC-002 · Autoritativer Regelkern

**Status:** Bestehendes Design als Projektregel festgehalten.

Die aktuelle Stellung und das Zugprotokoll gehören dem Regelkern. Der Spielfluss übernimmt bestätigte Züge und gibt der Darstellung die für den Effekt benötigten Informationen. Der Verlauf rekonstruiert Stellungen aus dem Protokoll separat. Diese Zuständigkeit bleibt auch bei neuen Präsentationspaketen und Spielmodi bestehen. [Datenfluss](ARCHITECTURE.md#zug-und-speicherung)

## DEC-003 · Lokaler Spielstand in Version 1

**Status:** Bestehendes Format dokumentiert.

Der einzelne lokale Spielstand verwendet das Zugprotokoll ab der Grundstellung sowie Skin und Farbzuordnung. Beim Laden wird der Regelkern zur Rekonstruktion genutzt. Änderungen am Format sollen alte Dateien in die Prüfungen aufnehmen und gegebenenfalls eine Migration mitbringen. [Speicherimplementierung](../local_save.gd)

## DEC-004 · Präsentationspakete und gebackene Menübilder

**Status:** Bestehende Umsetzung dokumentiert.

Die zehn Skins nutzen dieselbe Regelbasis und wählen in eigenen Ressourcen die Darstellung aus. Die Spielwelt-Auswahl zeigt vollständige Namen und spielt gebackene Beispielzüge in der Szenenvorschau ab. Damit benötigt die Vorschau zur Laufzeit keine separat abgespielte 3D-Partie. Bei optischen Änderungen kann der zugehörige Menüclip separat neu erzeugt werden. [Paketbeschreibung](../presentation_pack.gd) · [Bake-Werkzeug](../tools/bake_menu_examples.gd)

## DEC-005 · Getrennte Übergaben und lokaler Ausgangsstand

**Status:** Für die Einrichtung festgelegt.

Implementierung, unabhängige Prüfung und Verbesserungsvorschläge haben eigene Rollen und Berichte. Für diese Einrichtung wird der vorhandene dateibasierte Arbeitsstand mit Branch und Prüfsummen erfasst. Ein versionierter Ausgangspunkt bleibt eine Entscheidung der Projektleitung. [Projektregeln](../AGENTS.md) · [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md)

## DEC-006 · Begrenzte Mattprüfung und Prüfung aktiver Zugprotokolle

**Status:** Implementiert für die genehmigten Korrekturen BASELINE-001.

Der Regelkern unterscheidet nachweislich mögliche, unmögliche und offene Mattfälle. Die Suche arbeitet auf Stellungs- und Wiederholungskopien und ist auf acht Figuren, vier Halbzüge und 64 Knoten je Seite begrenzt. Bestehende sichere Material- und Bauernregeln bleiben Teil der Ergebnisentscheidung. Wiederbesuche, Budgetabbrüche und das Erreichen einer künftigen automatischen Zugzahl- oder Wiederholungsgrenze bleiben als Beweis für eine bereits tote Stellung offen. Der aktive Spielstand verwendet dieselbe Ergebnisentscheidung vor Beginn und nach jedem Halbzug. [Regelkern](../chess_rules.gd) · [Speichern](../local_save.gd) · [FIDE-Schachregeln](https://handbook.fide.com/chapter/E012023)

## DEC-007 · Spielbares Brett vor optionaler Arenakulisse

**Status:** Für den gemeinsamen Startablauf aller Skins implementiert. Messwerte und Restspitzen stehen im [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md).

Die Vorbereitung nutzt den bestehenden Hauptthread über mehrere Frames. Feste Steinwände, Boden, Brett und Figuren gehören zum spielbaren Kern. Dekoration und Ereignisräume laden danach in freien Spielphasen. Der vorhandene Brett-Ausschnitt trägt die Inszenierung, wenn ein Ereignisraum noch lädt. Der Startdialog bleibt bis zum Ende eines Abbruchs modal. Sobald die vorbereitete Partie übernommen wird, greift der Speicherschutz des bestehenden Spielstandablaufs. Diese Reihenfolge vermeidet zusätzliche vorgehaltene Skins und behält die vorhandenen prozeduralen Arenen bei. [Spielstart](../game.gd) · [Raumaufbau](../stone_hall.gd) · [Steingeometrie](../stone_arena_geometry.gd)

## DEC-008 · Projektlokale Codex-Rollen

Historischer Stand. Die aktive Rollenbesetzung wurde durch DEC-010 geändert.

Der Manager beauftragt Entwickler, Prüfer und Verbesserer über die nativen Codex-Rollen und übernimmt die Übergaben. Die Rollenbeschreibungen bleiben im Projekt. Die TOML-Dateien hinterlegen die Namen und kompakten Startanweisungen. Die Projektkonfiguration begrenzt gleichzeitig offene Subagenten auf zwei. Das Verbot weiterer Delegation steht in den Projekt- und Rollenanweisungen. Für wichtige Änderungen am Regelkern oder Spielzustand bleibt die unabhängige Prüfung verbindlich. [Manager-Rolle](../agents/MANAGER.md) · [Projektkonfiguration](../.codex/config.toml)

## DEC-009 · Sichtbare Brettansicht beim Seitenwechsel

Die orthografische Kamera verwendet den vom HUD freigegebenen Bereich und prüft die tatsächliche projizierte Breite und Höhe des physischen Bretts mit Sicherheitsabstand. In geschlossenen Arenen hat die freie Sicht auf die Spielfläche und die Figuren Vorrang. Die Halle begrenzt die Kamera nach Möglichkeit über das gesamte Fenster. Bei Fensterformaten, deren Strahlen den Innenraum überspannen, begrenzt sie den Weg entlang der Sehachse anhand des Spielfeldbereichs. Dabei hält die Kamera die vordere Schnittebene hinter den Figuren. Die normalen Kameraposen nutzen die bisherige Bildgröße als Untergrenze und vergrößern den Ausschnitt bei Bedarf. [Brettgrenzen](../chess_stage.gd) · [Brettkamera](../game.gd) · [Hallenbegrenzung](../stone_hall.gd)

## DEC-010 · Technical Artist als projektlokale Rolle

Der Technical Artist ersetzt den aktiven Verbesserer. Er bearbeitet ausdrücklich zugewiesene visuelle Ressourcen und Darstellungscode in Abstimmung mit dem Entwickler. Gameplay und Architektur bleiben beim Entwickler, unabhängige Tests beim Prüfer. Technische Verbesserungsplanung übernimmt der Manager bei Bedarf. Frühere Verbesserungspläne bleiben als historische Nachweise erhalten. Die bestehenden Modell- und Berechtigungsvorgaben bleiben unverändert.

[Technical Artist](../agents/TECHNICAL_ARTIST.md) · [Rollenkonfiguration](../.codex/agents/technical_artist.toml)

## DEC-011 · Qualitätsorientierte Teamkoordination

Der Manager führt als Game Director und Technical Lead die Integration und technische Planung. Entwickler verantwortet Gameplay und Architektur, Technical Artist die zugewiesene visuelle Umsetzung, Prüfer die unabhängige Qualitätssicherung. Unabhängige Arbeit kann parallel erfolgen. Gemeinsame Schnittstellen und Dateibereiche werden vorab abgestimmt. Bestehende Luna- und Berechtigungsvorgaben bleiben erhalten. Die Art Direction hält visuelle Standards fest.

[Manager](../agents/MANAGER.md) · [Art Direction](ART_DIRECTION.md)

## DEC-012 · Statische Figurendetails zusammenfassen

**Status:** Für die Figurenpräsentation umgesetzt.

Statische Geschwister unter demselben Figurenpivot werden bei passenden Materialien und Rendereinstellungen zu einem Mesh zusammengefasst. Originalknoten bleiben für bestehende Pfade verborgen erhalten. Bewegliche und leuchtende Teile bleiben separat. Bei lokalen Shaderkoordinaten ist eine Zusammenfassung auf identische Transformationen begrenzt. Dadurch sinkt die Zahl der Zeichenaufrufe, während Pivots und Effekte erhalten bleiben. [Implementierung](../piece_mesh_batches.gd) · [Prüfbericht](../reports/REVIEW_REPORT.md)
## DEC-013 · Erweiterte Studiostruktur

Der Manager koordiniert sechs spezialisierte Rollen. Game Designer spezifiziert Spielkonzepte, UI Designer gestaltet Bedienung und Asset Creator liefert geprüfte Ressourcen an den Technical Artist. Die bestehenden Zuständigkeiten für Gameplay, Integration und unabhängige Prüfung bleiben erhalten. Projektrollen nutzen Luna mit hoher Denkstufe. Die Parallelitätsgrenze beträgt sechs offene Subagenten. Der Client muss neue Rollen nach dem Laden tatsächlich bereitstellen. [Werkzeugnachweis](TOOLING.md)

## DEC-014 · Statische Arenageometrie auf der CPU bündeln

Statische Oberflächen werden mit ihren ursprünglichen Vertexdaten zusammengefasst. Für prozedurale Bögen und gefaste Quader stehen die Daten beim Erstellen bereit. Andere Mesh-Quellen werden je Bündelung einmal gelesen. Material, Schatten, Ebenen und Transformationen bleiben erhalten. Verdeckte oder nicht unterstützte Teile bleiben separat. Beim gestaffelten Aufbau wird die Arbeit weiterhin über Frames verteilt. [Bündelung](../stone_arena_geometry.gd)

## DEC-015 · Lokale Windows- und Web-Exporte

Die Exportvorgaben verwenden Godot 4.7.1 für Windows x86-64 und Web ohne Threads. Berichte, Tests und Werkzeuge werden aus dem Spielpaket ausgeschlossen. Die Ausgabe erfolgt über den gewählten lokalen Pfad. Die offiziellen Vorlagen werden außerhalb des Projekts im Godot-Benutzerordner installiert. [Exportvorgaben](../export_presets.cfg)

## DEC-016 · Hintergrundqualität automatisch regeln

Während einer Partie wertet die Halle gefilterte Bildzeiten aus. Bei längerer Unterschreitung von 45 Bildern pro Sekunde werden dekorative Schatten, Lichtprojektionen und Hintergrundpartikel reduziert. Nach stabilen Werten über 55 Bildern pro Sekunde kehren sie mit einer Haltezeit zurück. Brett, Figuren und Regeln bleiben unverändert. Persönliche Einstellungen für Bewegung und Licht gelten auch nach der Wiederherstellung. [Regelung](../background_quality.gd) · [Integration](../stone_hall.gd)

## DEC-017 · Eigene Klangwelten für die fünf neuen Skins

Die Umgebung besteht aus lokal erzeugten, 24 Sekunden langen Stereo-Schleifen mit einer durchgehenden Kulisse und versetzten thematischen Details. Die WAV-Importe speichern die Vorwärtswiederholung ausdrücklich. Ereignisklänge werden je Welt vorbereitet. Figurenbezogene Kontakt- und Bruchklänge bleiben in den Klangbänken erhalten und tragen die Materialsignatur der jeweiligen Welt. Die vorhandenen Regler für Effekte und Atmosphäre steuern die Wiedergabe. [Klanggenerator](../tools/synthesize_themes.mjs) · [Figurenklänge](../tools/bake_piece_sounds.gd)

Die fünf Umgebungen verwenden eigene Klangquellen und Zeitverläufe. Ein automatischer Vergleich prüft ihre Frequenzverteilung und Dynamik. [Umgebungsgenerator](../tools/synthesize_ambience.mjs)

## DEC-018 · Aufbau einer neuen Partie

Die Kreisöffnung verwendet ein einmaliges Menübild und rendert die vorbereitete Spielszene darunter. Anschließend fallen Szeneriegruppen und Figuren ein. Die Figuren erscheinen paarweise nach Farbe, beginnend mit den Bauern und endend mit den Königen. Der Aufbau verändert keine Schachstellung. Überspringen stellt alle Transformationen wieder her. Beim Fortsetzen, bei reduzierter Bewegung und ohne Grafik wird die Partie unmittelbar angezeigt. [Portal](../match_intro_portal.gd) · [Aufbau](../match_intro_drops.gd)

## DEC-019 · Fallphysik und Licht beim Partieaufbau

Die Fallhöhe folgt der Kontaktzeit und der Erdbeschleunigung. Material und Figurengewicht bestimmen das Rückfedern. Szeneriegruppen werden nach Größe geordnet. Fragmente bewegen sich mit Gravitation oder schweben bei Blättern und Blasen. Ein begrenzter Satz gemeinsam gezeichneter Instanzen hält die Effekte überschaubar. Zwei feine Lichtwellen und der Auftritt der Könige schließen den Aufbau ab. Das Uhrwerk läuft während des Aufbaus weich an. Überspringen stellt alle Posen und das normale Uhrwerktempo wieder her. Intensive Lichter und reduzierte Bewegung folgen den vorhandenen Einstellungen. [Effekte](../match_intro_effects.gd) · [Aufbau](../match_intro_drops.gd) · [Uhrwerk](../clock_arena.gd)

## DEC-020 · Besondere Uhrwerk-Züge

Die frühere Uhrwerk-Inszenierung auf dem Brett wurde für lokale Partien durch DEC-021 ersetzt. Die alten Sequenzbausteine bleiben für bestehende Einzelprüfungen erhalten.

Rochade, Umwandlung, Matt sowie Schläge gegen Dame und Turm erhalten im Uhrwerk-Skin eigene längere Inszenierungen. Figuren falten sich vorübergehend zu mechanischen Wächtern auf. Die Sequenz tastet ihre Darstellung anhand eines absoluten Fortschritts ab und stellt gespeicherte Posen beim Überspringen wieder her. Regeln, Zugprotokoll und Spielstand bleiben beim bestehenden Koordinator und Regelkern. Reduzierte Bewegung verwendet den kurzen bestehenden Zugablauf. [Sequenz](../clockwork_sequence.gd) · [Modelle](../clockwork_guardians.gd)

## DEC-021 · Eigenständige Filmräume

Für lokale Partien erhalten alle zehn Welten eigene Szenen für Rochade, Umwandlung, Matt sowie Schläge gegen Dame und Turm. Ein getrenntes 3D-Fenster hält die Inszenierung unabhängig von der Brettkamera. Thematische Masken verbinden beide Ansichten. Die Brettkamera rendert während der vollständig sichtbaren Filmmitte keine Geometrie.

Wächter, Raumbewegung, Licht und Klang werden je Welt und Ereignis gestaltet. Alle fünfzig Klangfolgen entstehen lokal. Die vorhandenen Einstellungen für Bewegung, Licht und Effekte bleiben wirksam. [Direktor](../cinematics/director.gd) · [Raumgrundlage](../cinematics/world_base.gd) · [Klang](../cinematics/film_audio.gd)

## DEC-022 · Erkennbare Figuren und versetzte Verwandlung

Filmfiguren verwenden zu Beginn und am Ende eine Kopie der aktiven Brettfigur. Die Filmidentität steuert die räumliche Verwandlung anhand eines absoluten Fortschritts. Die Welt bestimmt weiterhin Bewegung und Kamera. Die Brettmodelle und der Regelkern bleiben unverändert. Bei einer Bauernumwandlung zeigt die Rückkehr den gewählten Figurentyp.

Die Filmräume nutzen getrennte Zeitabläufe für die Ereignisse. Eine begrenzte Vorbereitung und überprüfbare Startmessungen sollen Aufbaupausen verringern. Die vorhandenen Einstellungen für reduzierte Bewegung, Licht und Effekte bleiben wirksam. [Filmidentität](../cinematics/film_identity.gd) · [Zeitabläufe](../cinematics/world_base.gd)

Die Welten erhalten unterschiedliche Geschwindigkeitsverläufe zwischen festen Kontaktmomenten. Die Kamera betont die handelnde Figur beim Auftritt und bei der Rückkehr. Bewegliche Teile verwenden eigene Formen, gemeinsame Materialtexturen und gebündelte Zeichenaufrufe. [Vorbereitung](../cinematics/film_preparation.gd)

## DEC-023 · Gewicht und Bildführung in den Filmszenen

Die normalen Filmfiguren erhalten eigene räumliche Skulpturen mit gegliederten Profilen und weltbezogenen Reliefs. Der Springer besitzt einen geformten Kopf mit Mähne, Augen und Nüstern. Die Skulpturen nutzen gemeinsame Geometrie und Materialien. Die Darstellung auf dem Brett bleibt erhalten. [Filmskulpturen](../cinematics/film_piece_sculpture.gd)

Die Filmgeometrie wird als komprimierte ArrayMesh-Ressource je Welt und Figur gespeichert. Der Laufzeitlader verwendet die gespeicherten Oberflächen und kann die Geometrie bei fehlender Ressource erzeugen. Nach Änderungen an der Skulptur kann [der Baker](../tools/bake_film_sculptures.gd) die Ressourcen erneut erstellen und prüfen.

Die Filmszenen verbinden lesbare Anfangs- und Rückkehrposen mit unterschiedlich geformten Übergangsteilen. Diese ziehen sich in die jeweilige Weltform zurück. Die Kamera betont die handelnde Figur und den Kontakt. Eine stetige Zeitabbildung hält die Klangakzente an den vorgesehenen Kontaktposen. Bewegungsabläufe und Gestaltung bleiben für jede Welt eigenständig.

Die Vorbereitung zeichnet die Szene vor dem Start. Bei der Übergabe bleibt das vorbereitete 3D-Fenster im Szenenbaum, damit seine Renderressourcen erhalten bleiben. Die Leitung der Filmszene gibt es anschließend frei. Web-Exporte ohne Threads verwenden eine gestaffelte synchrone Vorbereitung. Schachregeln und Brettmodelle bleiben unverändert.

Für die Gestaltung dienten [John Lasseters Animationsprinzipien](https://philipclaude.github.io/csci461f25/papers/Lasseter_1987_Principles_of_traditional_animation.pdf) als Orientierung für Vorbereitung, Timing und nachlaufende Bewegung. [Filmidentität](../cinematics/film_identity.gd) · [Zeitabläufe](../cinematics/world_base.gd) · [Vorbereitung](../cinematics/film_preparation.gd)

## DEC-024 · Originalfiguren in Filmszenen

Die Filmidentität übernimmt die beteiligten Figurenknoten aus der Partie. Elternknoten, Transformation, Sichtbarkeit und Prozessmodus werden für die Rückgabe gesichert. Während der Öffnung zeigen kurzlebige, nicht steuernde Brettproxies die ursprüngliche Ansicht. Beim Schließen, Abbruch oder Überspringen kehren die Originale vor dem Freigeben des Filmraums zurück. Die Zugauflösung setzt ihre endgültige Position. Bei einer Umwandlung übernimmt die gewählte neue Figur die Rückkehr.

Der vorbereitete Viewport hat einen vom Vorbereitungsdienst unabhängigen Besitzer. So kann das Ende einer Vorbereitung die Figuren im Film nicht freigeben. Bewegungen und Raumreaktionen folgen den jeweiligen Welt- und Ereignisabläufen. Die Klangakzente bleiben an den sichtbaren Kontakt gebunden. [Übergabe](../cinematics/film_identity.gd) · [Direktor](../cinematics/director.gd) · [Vorbereitung](../cinematics/film_preparation.gd)

## DEC-025 · Laden der Filmvorbereitung

Die Filmvorbereitung lädt GDScript-Ressourcen in getrennten Hauptthread-Schritten. Ein lokaler Vergleich mit Godot 4.7.1 zeigte beim parallelen Laden von Skripten zurückbleibende Referenzen. Audiodaten werden weiterhin asynchron geladen. Beim Beenden werden ausstehende Audioanforderungen abgeholt. Das kann das Beenden kurz verzögern. Einzelne Skriptladungen können weiterhin einen Frame verlängern. [Filmvorbereitung](../cinematics/film_preparation.gd) · [Prüfung](../tests/cinematics/film_preparation_test.gd)

## DEC-026 · Lesbare Themenformen und Treffer

Die Filmidentität zeigt zuerst die tatsächliche Brettfigur. [Themenformen](../cinematics/guardian_forms.gd) unterscheiden die sechs Schachrollen durch Silhouette und Proportionen. [Themenaktionen](../cinematics/guardian_actions.gd) erreichen beim Schlag zuerst das Ziel. Der Angreifer folgt nach dem Kontakt. Alle Posen hängen vom Filmfortschritt ab.

Bei Matt durch Schlag wird das echte Opfer als Partner übergeben. Bei gleichzeitiger Umwandlung wird die gewählte Figur als drittes Original übernommen. Die Figuren kehren vor dem Freigeben des Filmraums zur Partie zurück. Die bisherigen Weltteile bleiben verborgen erhalten, solange die jeweiligen Weltskripte ihre Referenzen für die Bewegung benötigen. [WorldBase](../cinematics/world_base.gd)

## DEC-027 · Gewicht, Sichtbarkeit und Klang der Filmaktionen

Die Filmaktionen verwenden je Welt unterschiedliche Beschleunigung, Ausholbewegung, Kontakt und gedämpften Nachlauf. In der Steinwelt läuft ein Riss zum Ziel und hebt eine kurze, gegliederte Faust zum Schlag. Die Bildführung prüft Architektur anhand ihrer sichtbaren Geometrie und sucht bei Verdeckung eine freie Kameraposition. Instanzierte Geometrie wird über ihren gemeinsamen Puffer gelesen. [Aktionen](../cinematics/guardian_actions.gd) · [Kameraprüfung](../cinematics/film_camera_safety.gd)

Jede Klangfolge enthält eigene Materialgeräusche, kurze Ruhe vor dem Kontakt und getrennte Anteile für Anschlag und Ausklang. Die Filmvorbereitung wärmt mehrere Posen auf und hält höchstens eine abgeschlossene Vorschau zur Wiederverwendung bereit. [Klanggenerator](../tools/synthesize_cinematic_films.mjs) · [Filmvorbereitung](../cinematics/film_preparation.gd)

## DEC-028 · Kontaktspuren und Materialreaktionen

[Kontaktgestaltung](../cinematics/impact_presentation.gd) berechnet Fragmentflug, gedämpften Rückprall und Bodenmuster aus der Filmzeit. Die zehn Profile bestimmen Form, Bewegung und Licht. Die Geometrie nutzt zwei Instanzpuffer. Die Kamera berücksichtigt die Raumarchitektur weiterhin getrennt von den kurzlebigen Effekten.

[Filmklang](../cinematics/film_audio.gd) ergänzt die Stereoaufnahme um eine optionale Monospur am projizierten Kontaktpunkt. Die Vorbereitung lädt beide Spuren. Fehlt die Zusatzspur, bleibt die vollständige Stereoaufnahme verfügbar. Die Kontaktanker bleiben mit der Bildzeit abgestimmt. [Generator](../tools/synthesize_cinematic_films.mjs)

## DEC-029 · Durchgehende Filmkamera und Umwandlungsvorschau

Die Filmkamera folgt einer festen, je Welt und Ereignis geprüften Blickrichtung. Eine stabile Figurenhülle begrenzt den Bildausschnitt während der Bewegung. Geometrische Sichtprüfungen stehen für Diagnosen bereit und laufen außerhalb der laufenden Kameraauswertung. [WorldBase](../cinematics/world_base.gd)

Vorbereitete Umwandlungen können ihre sichtbare Zielgestalt vor der Übergabe wechseln. Wenn die Figurenwahl auch den Ereignistyp zwischen Umwandlung und Matt ändert, darf der geöffnete Dialog einen zweiten Raum vorbereiten. Nach der Wahl wird der ungenutzte Raum freigegeben. Die Regelentscheidung bleibt beim Schachkern. [Filmvorbereitung](../cinematics/film_preparation.gd) · [Spielablauf](../game.gd)

## DEC-030 · Gestaffelte Vorbereitung bei der Umwandlung

Wenn die Figurenwahl den Ereignistyp ändert, wartet die zweite Filmvorschau auf den ersten vorbereiteten Raum. Bei der Wahl der Alternative wird die ungenutzte Vorbereitung abgebrochen. Damit konkurrieren die beiden Raumaufbauten beim Öffnen des Dialogs nicht unmittelbar. Kalte Skript- und Grafikinitialisierung kann weiterhin einzelne Bilder verzögern. Die Regeln und die gewählte Figur bleiben maßgeblich. [Filmvorbereitung](../cinematics/film_preparation.gd) · [Spielablauf](../game.gd)

Ist am Zugbeginn eine Bauernumwandlung legal, kann die Partie während der Bedenkzeit genau eine Vorschau vorbereiten. Die passende Figur übernimmt diese Vorbereitung. Bei einer anderen Auswahl, beim Spielwechsel oder bei reduzierter Bewegung wird sie abgebrochen. Die Vorschau beginnt erst nach dem Partieintro.

Bei der Astral-Kamera berücksichtigt der Ausschnitt während der Rückkehr eines Damenschlags die tatsächliche Höhe der geschlagenen Figur. Beim Ausblenden löst sich die Kamera stetig von dieser Position. [Kameraführung](../cinematics/world_base.gd)

## DEC-031 · Szenenzeit und modulare Filmgeometrie

Alle zehn Welten verwenden für jedes besondere Ereignis einen eigenen stetigen Zeitverlauf. Die neun weiteren Welten besitzen eigene Zwischenposen für Vorbereitung, Anflug und Rückkehr. Der Kontakt bleibt am bestehenden Klanganker. [Zeitverläufe](../cinematics/film_timeline.gd)

Die Filmidentität hält die tatsächlichen Brettfiguren während der Szene am Leben und gibt sie anschließend zurück. Zusätzliche Weltgeometrie wird nach Rolle und Material wiederverwendet. Gelenkbewegungen ergeben sich aus der absoluten Filmzeit. Die Regeln und Brettmodelle bleiben unverändert. [Filmidentität](../cinematics/film_identity.gd) · [Weltgeometrie](../cinematics/world_film_details.gd)

Kontaktfragmente verwenden berechneten Luftwiderstand, gedämpften Rückprall und Bodenreibung. Die direkte Zeitauswertung erlaubt reproduzierbares Springen. [Fragmentbewegung](../cinematics/fragment_trajectory.gd)

Das [Szenenlabor](CINEMATIC_STUDIO.md) ist ein eigenständiges Entwicklungswerkzeug. Es verwendet die Filmressourcen und verändert keine Partie. Der [Entwicklungsplan](CINEMATIC_ROADMAP.md) hält die Gestaltungsgrundlagen und Prüfmatrix fest.

## DEC-032 · Uhrwerk-Hallflächen vorberechnen

Die unveränderlichen Flächen der Uhrwerk-Halle liegen als zusammengefasste Ressourcen vor. Das [Erzeugungsskript](../tools/bake_clockwork_hall.gd) leitet sie aus der ursprünglichen Geometrie ab. Version, Gruppe und Oberfläche werden beim Laden geprüft. Bei fehlenden oder unpassenden Ressourcen bleibt der prozedurale Aufbau verfügbar. Bewegliche Teile werden weiterhin zur Laufzeit ausgewertet.

Die Vorberechnung verkürzt auf dem geprüften Rechner den warmen Aufbau der Uhrwerk-Halle. Kalte Shader- und Treiberinitialisierung bleibt vom Renderverfahren und System abhängig. Die Vorbereitungsdiagnose misst Ressourcenladen, Raumaufbau und Render-Warmup getrennt. [Vorbereitung](../cinematics/film_preparation.gd)

## DEC-033 · Filmfiguren und inszenierte Materialreaktionen

Die Filmszenen verwenden für zehn Welten und sechs Rollen eigenständige gebackene Skulpturen. Ihre bearbeitbaren Quellen bleiben im Projekt. Die Originalknoten der Brettfiguren werden während der Verwandlung weiterhin übernommen und anschließend zurückgegeben. [Filmfiguren](../cinematics/film_guardian_sculpture_a.gd) · [Weitere Filmfiguren](../cinematics/film_guardian_sculpture_b.gd) · [Übergabe](../cinematics/film_identity.gd)

Die Regiespuren bestimmen die Bewegung, Bildführung und Beleuchtung je Welt und Ereignis. Gebackene Materialreaktionen und räumlich platzierte Klangphrasen ergänzen den Kontakt. Die Vorbereitung hält die benötigten Ressourcen nur für den jeweiligen Film bereit. Die Darstellung lässt sich ohne fortlaufende Physiksimulation zeitlich abtasten. [Regie](../cinematics/shot_choreography.gd) · [Materialreaktionen](../cinematics/film_physical_events.gd) · [Klang](../cinematics/film_foley.gd)

## DEC-034 · Sichtbare Brettidentität an den Filmrändern

Die Filmidentität bewahrt die sichtbare Geometrie, Materialien und Größe der tatsächlichen Brettfigur. Ihre Ausrichtung wird am Anfang und Ende an die Brettposition angepasst und während der Vorbereitung weich in die Aktionsrichtung gedreht. Die Figur wird nach dem Film mit ihrem ursprünglichen Transform zurückgegeben. Eigenständige Vorschauen verwenden die jeweilige Brett-Stage mit ihrer Palette. [Übergabe](../cinematics/film_identity.gd) · [Vorschau](../cinematics/film_board_models.gd)

## DEC-035 · Filmische Schlagmechanik

Waffen und Raumreaktionen werden aus absoluter Filmzeit ausgewertet. Die
Uhrwerk-Mechanik ist an der tatsächlichen Angreiferwurzel befestigt und folgt
deren Inszenierung. Verdeckte Transformationsknoten behalten beim Zurückspringen
eine reproduzierbare Pose. Die Regeln des Brettspiels bleiben unabhängig.
[Mechanik](../cinematics/clockwork_strike_assembly.gd) ·
[Waffen](../cinematics/guardian_strike_assemblies.gd)
