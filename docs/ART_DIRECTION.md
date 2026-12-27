# Art Direction · Stein & Krone

## Materialreaktionen am Filmkontakt

Die Kontaktinszenierung verbindet die bestehende Themenaktion mit kurzen Lichtimpulsen, Bodenmustern und fliegenden Materialteilen. Schwerkraft, Drehung und gedämpfter Rückprall folgen der jeweiligen Welt. Uhrwerk zeigt eine fahrende Mechanik mit Hammer, Klinken und Nocken. Die Lichtoption schaltet die zusätzlichen Lichtimpulse und Emissionen ab.

Die Stereoaufnahmen erhalten eigene Materialdetails und kurze Ruhe vor dem Kontakt. Eine zusätzliche Monospur folgt dem auf den Bildschirm projizierten Kontaktpunkt der Filmkamera. Lautstärke und Überspringen bleiben mit den vorhandenen Einstellungen verbunden. [Kontaktgestaltung](../cinematics/impact_presentation.gd) · [Klangsteuerung](../cinematics/film_audio.gd)

## Bewegung, Kamera und Klang in Filmszenen

Die Filmgestalten besitzen eigene Körperformen und Materialien. Der Steingolem trägt kantige Basaltplatten und schwere Fäuste. Die übrigen Welten verwenden ihre eigenen Formen und Bewegungen. Die Brettfiguren bleiben erhalten.

Eine Aktion beginnt mit sichtbarer Vorbereitung. Beschleunigung, Kontakt und gedämpfter Nachlauf wechseln sich ab. Bewegliche Teile folgen der Hauptbewegung versetzt. Beim Rückweg schließen sie sich wieder zur ursprünglichen Schachfigur. Die Kamera berücksichtigt Wände und Öffnungen und sucht bei Verdeckung eine freie Perspektive.

Die Klangfolgen verwenden Materialgeräusche, kurze Ruhe vor dem Kontakt und getrennte Anteile für Anschlag, Körper und Ausklang. Jede Welt erhält eigene Rhythmen. Die Kontaktzeitpunkte bleiben mit dem Bild abgestimmt.

Als gestalterische Grundlagen dienen die [Animationsprinzipien für Spiele](https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games), [Klangschichtung](https://www.gameaudiolearning.com/knowledgebase/how-to-process-and-edit-audio-for-games) und Godots Hinweise zu [Kamerakollisionen](https://docs.godotengine.org/en/4.7/tutorials/3d/spring_arm.html) sowie [Shader-Aufwärmung](https://docs.godotengine.org/en/4.7/tutorials/performance/pipeline_compilations.html).

## Aktion und Verwandlung in Filmräumen

Die Ausgangsfigur erhält zu Beginn einen klaren Blick. Die Themenform behält die Merkmale ihrer Schachrolle, etwa Pferdehals und Mähne beim Springer, Zinnen beim Turm oder den Fächermantel der Dame. Eine kleine Anzeige nennt Ausgangsfigur, Gestalt und beteiligte Figur.

Bei Schlägen bleibt der Angreifer während der Hauptaktion weitgehend am Ausgangspunkt. Die thematische Bewegung erreicht das Ziel zuerst. Danach folgt der Angreifer und verwandelt sich zurück. In der Steinwelt läuft ein Bruch über den Boden und hebt am Ziel eine gegliederte Faust zum Schlag. Wald nutzt verzweigte Wurzeln und Uhrwerk bewegliche Schlitten und Räder. Die übrigen Welten verwenden eigene räumliche Formen.

Die tatsächliche Brettfigur bleibt am Anfang an ihrer Silhouette erkennbar. Sie wechselt in den Filmraum und entfaltet sich in mehreren versetzten Bewegungen zu einer Wächterform. Nach der Aktion schließen sich die Teile zur Schachfigur. Bei einer Umwandlung endet die Szene mit dem gewählten Figurentyp. Die Modelle auf dem eigentlichen Brett bleiben unverändert.

Die Bewegung nutzt sichtbares Ausholen, einen kurzen entschlossenen Höhepunkt und nachlaufende Details. Die Welten verändern ihre Geschwindigkeit zwischen diesen Momenten unterschiedlich. Kameraführung und gerichtetes Licht betonen die jeweilige Hauptaktion. Rochade, Umwandlung, Matt und Schläge erhalten eigene Bewegungsabläufe.

Die Gestaltung stützt sich auf [Prinzipien der Spielanimation](https://www.gamedeveloper.com/game-platforms/12-principles-for-game-animation). Für die Lade- und Renderstrategie dient Godots Anleitung zu [Rucklern](https://docs.godotengine.org/en/4.7/tutorials/rendering/jitter_stutter.html) und [Hintergrundladen](https://docs.godotengine.org/en/4.7/tutorials/io/background_loading.html) als Grundlage.

## Besondere Züge in verwandelten Räumen

Besondere Züge öffnen für kurze Zeit einen eigenständigen Raum. Die Originalfiguren wechseln in deutlich veränderte Wächterformen und falten sich anschließend zurück. Die Kamera begleitet die Handlung und kehrt zur Partie zurück. Die Inszenierung bleibt jederzeit überspringbar. Bewegliche Konstruktionen reagieren auf die Hauptaktion und klingen je Welt unterschiedlich aus.

| Welt | Raum und Verwandlung |
| --- | --- |
| Stein | Gebrochene Felsgewölbe, geschichtete Masken und sich verschiebende Widerlager |
| Verwunschener Wald | Wurzelgewölbe, Blattwächter und aufbrechende Triebe |
| Vulkanschmiede | Kippkessel, Pressen, glühende Gussplatten und Schwungräder |
| Wintergarten | Frostglas, sich auffächernde Eisskulpturen und schwingende Gewächshausstreben |
| Uhrwerk | Bewegliche Kurbeln, Zahnradpaare, teleskopierende Kronen und ein mechanischer Verschluss |
| Korallenriff | Gebogene Koralliten, Polypen, Strömung und aufsteigende Blasen |
| Sternenobservatorium | Armillarringe, Sternkarten, Lichtfilamente und ein sich schließendes Sternfeld |
| Kaiserporzellan | Glasierte Kraniche, gefaltete Flügel, Laternen und bewegliche Schirme |
| Jadepalast | Reliefierte Siegel, Jadeschichten, Gong und schwingende Palasttore |
| Polarlicht | Gefaltete Eisfächer, Schneerippen, Risse und bewegte Lichtvorhänge |

Die Beleuchtung nutzt lokale HDR-Umgebungen für Reflexionen, strukturierte Oberflächen, gerichtete Schatten und weich auslaufende Lichtschächte. Forward+ ergänzt Umgebungsverdeckung. Intensive Lichter lassen sich reduzieren. Die [Teststrategie](TESTING.md) trennt Bildprüfung und Regeltests.

## Frühere Uhrwerk-Zuginszenierung

Die frühere Uhrwerk-Sequenz öffnete mechanische Brettklappen. In lokalen Partien übernimmt inzwischen der eigenständige Filmraum die besonderen Züge. Die frühere Sequenz bleibt für bestehende Einzelprüfungen erhalten.

## Visuelle Identität

Das Brett ist der Mittelpunkt. Schwere, klar erkennbare Schachfiguren, atmosphärische Räume und inszenierte Züge geben dem Spiel seine Handschrift. Figurenfarben, Felder, Auswahl und Ziele müssen auch bei bewegter Kamera und intensiven Effekten lesbar bleiben.

## Gestaltung der Skins

Jedes Thema verbindet eigene Figurenformen, Brettornamente, Architektur, Farbwelt und Materialien. König, Dame, Turm, Läufer, Springer und Bauer behalten ihre eindeutigen Silhouetten. Details sollen aus der Spielansicht erkennbar sein und in Nahaufnahmen zusätzliche Tiefe bieten.

| Thema | Visuelle Merkmale |
| --- | --- |
| Stein | Geschnittener Stein, Messing, Königshalle und freistehende Kronenleuchten |
| Verwunschener Wald | Holz, Wurzeln, Moose, Pilze und Blütengruppen auf der Lichtung |
| Vulkanschmiede | Eisen, Obsidian, Glutkanäle und Ambosse |
| Wintergarten | Porzellan, Frostglas, Gewächshaus und bepflanzte Beete |
| Uhrwerk | Mechanische Metallformen, Zahnräder und kleine Maschinen auf dem Boden |
| Korallenriff | Verzweigte Korallenskulpturen mit Röhrenschwämmen, Schalenmotive und türkisfarbene Räume |
| Sternenobservatorium | Armillarsphären auf Sockeln, Sternkarten, Meridianringe und dunkle, goldakzentuierte Räume |
| Kaiserporzellan | Porzellanvasen, glasierte Oberflächen, gestufte Dächer und Blütenornamente |
| Jadepalast | Kantige Siegel, räumliche Palasttore, Jade und gestufte Palastarchitektur |
| Polarlicht | Schräge Kristallgruppen, kühle Oberflächen und wellenförmige Reliefs |

Freistehende Modelle und Bodenornamente führen das jeweilige Thema bis in die normale Spielansicht. Sie stehen seitlich oder hinter dem Brett und lassen Figuren und Eingabefläche frei. Die Nahaufnahmen dürfen zusätzliche Details zeigen. Die Vorschauclips verwenden dieselben Arenen und Effekte wie das Spiel.

Die fünf Skulpturengruppen unter `arena_models/` entstehen lokal mit `tools/build_arena_dressings.py` in Blender 4.5. Jede Gruppe bündelt ihre Geometrie in höchstens vier Materialien. Der Hauptboden verwendet versetzte Ornamentfelder mit ruhigen Zwischenflächen. Die Gestaltung benötigt keine zusätzlichen Lichtquellen.

## Themenplattformen und Bewegung

Die fünf neuen Welten besitzen eigene Brettplattformen. Das Korallenriff trägt das Brett auf verzweigten Riffstützen, das Sternenobservatorium auf einer Messingkonstruktion mit Meridianringen. Kaiserporzellan nutzt gestufte, glasierte Dachformen, der Jadepalast kantige Siegelstufen und Polarlicht schräge Eisfacetten. Die Modelle entstehen mit `tools/build_theme_platforms.py` und liegen als `arena_models/platform_*.glb` vor.

Neben den Hauptskulpturen stehen kleinere thematische 3D-Gruppen auf dem Hallenboden. Korallenpolypen öffnen sich, Instrumentenringe drehen sich, Porzellanlaternen pendeln, Jadesiegel schweben und drehen sich, Kristallsplitter bewegen sich im Polarlicht. Leuchtmaterialien und vorhandene Lichtquellen pulsieren dezent. Reduzierte Bewegung hält die Animationen an, intensive Lichteffekte lassen sich getrennt dämpfen.

Im Korallenriff zieht gebrochenes Wasserlicht über den Hallenboden. Die Sternenhalle erhält wandernde Meridianbögen, Kaiserporzellan warme Blütenschatten, der Jadepalast kantige Lichtkonturen und Polarlicht breite, bewegte Bänder. Die Lichtmuster bleiben außerhalb der Spielfläche und nutzen die vorhandene Beleuchtung.

Bodenobjekte erscheinen beim Aufbau gruppenweise mit kurzem Rückfedern. Brett, Figuren und Plattform bleiben direkt nutzbar. Bei reduzierter Bewegung erscheinen fertige Gruppen ohne Aufpoppen. Kontakt und Bruch erhalten für jede Welt und jede geschlagene Figurenart eigene Klänge.

Bei länger niedriger Bildrate reduziert die Darstellung Lichtprojektionen, Hintergrundpartikel und dekorative Schatten. Sobald die Bildrate stabil steigt, kehren die Effekte zurück. Brett, Figuren und Spielzustand bleiben erhalten. Die persönlichen Einstellungen für Bewegung und Licht gelten weiterhin.

Auch die ursprünglichen fünf Figurensätze tragen eigene räumliche Reliefs. Stein verwendet Quader, Wald Blätter, Schmiede gefalzte Metallformen, Wintergarten Eiskristalle und Uhrwerk Zahnräder. Die Reliefs erhalten die Silhouetten und beweglichen Figurenteile.

Der Startbildschirm zeigt die Krone, Spielen und Einstellungen sowie bei vorhandenem Spielstand Fortsetzen. Spielen wechselt zur bildschirmfüllenden Spielwelt-Auswahl. Ein responsives Raster zeigt die Figurenkarten mit Namen und Auswahlmarkierung. Erst Partie starten beginnt eine neue Partie. Zurück führt zum Startbildschirm. Die Menüansichten zeigen kein Schachbrettbild.

In schmalen Fenstern passen sich die Karten der verfügbaren Breite an. Weitere Spielwelten sind durch vertikales Scrollen erreichbar.

Die Karten unter `menu_previews/cards/` werden mit `tools/bake_menu_skin_cards.gd` aus den vorhandenen Figuren gerendert. `tools/bake_menu_rail.gd` erzeugt die Steinstruktur des Menü-Hintergrunds. Die Menüansicht verwendet die fertigen Texturen und benötigt keinen 3D-Viewport.

Die Figurenkarten nutzen warme und kühle Beleuchtung sowie die Akzentfarben der jeweiligen Spielwelt. Die Auswahl erhält kurze Übergänge, Fokusfeedback und einen gedämpften Klang. Bei reduzierter Bewegung bleiben Bild und Text ohne Zoom sichtbar. `tools/bake_menu_buttons.gd` erzeugt die kleinen Texturen der goldenen Aktionsschaltfläche.

Auswahlmarkierung, Schachfiguren in der Partieübersicht und Pausenzeichen verwenden gezeichnete Symbole. Ihre Darstellung hängt dadurch nicht von den Schachzeichen der Schrift des Browsers ab.

## Licht, Bewegung und Komposition

- Nutze konsistente Lichtführung, Materialkontrast und sichtbare Schatten. Begrenze intensive Lichteffekte entsprechend den Einstellungen.
- Synchronisiere Bewegung, Treffer, Bruch und Klang mit dem gültigen Spielzustand. Damen- und Turmschlag, Umwandlung und Matt erhalten passende Inszenierungen.
- Halte Spielfläche und Figuren frei sichtbar. Prüfe Brettansicht, Kameradrehung und Nahaufnahmen im laufenden Spiel sowie kleine Fenster und reduzierte Bewegung.
- Nutze vorhandene Godot-Funktionen und wiederverwendbare Ressourcen. Miss bei relevanten Änderungen Bildzeiten und Renderingkosten. Kennzeichne nicht geprüfte Renderer und Hardware.

Der Technical Artist stimmt gemeinsame Schnittstellen mit dem Entwickler ab. Schachregeln und Spielzustand bleiben im Regelkern. [Projektvision](PROJECT_VISION.md) · [Teststrategie](TESTING.md)

## Klangwelten

Die Umgebung läuft während der Partie in einer eigenen Schleife. Eine ruhige Grundkulisse trägt zeitlich versetzte Einzelgeräusche. Die Atmosphären-Lautstärke regelt die gesamte Kulisse.

| Welt | Umgebung |
| --- | --- |
| Korallenriff | Fließendes Wasser und unregelmäßig aufsteigende Blasengruppen |
| Sternenobservatorium | Durchlaufendes Getriebe, abwechselnde Hemmungstakte und kurze Instrumentenfahrten |
| Kaiserporzellan | Hofwind, trockene Keramikkontakte und einzelne fallende Wassertropfen |
| Jadepalast | Wechselndes Blätterrascheln, hohle Bambusschläge und weit auseinanderliegende tiefe Gongs |
| Polarlicht | Anschwellende Böen, kurze Eisknistergruppen und langsam gleitende Kristalltöne |

Zug, Schaben, Rochade, Umwandlung, Schach, Matt und weitere Ereignisse erhalten eigene Klangfolgen je Welt. Kontakt und Bruch bleiben zusätzlich nach Figurenart abgestuft.

## Beginn einer Partie

Das Kreisportal öffnet langsam, beschleunigt und klingt weich aus. Große Szeneriegruppen landen vor kleinen Details. Figuren fallen mit sichtbarem Gewicht auf ihre Felder. Beide Farben landen gemeinsam, die Bauern paarweise nacheinander. Läufer, Springer, Türme, Damen und Könige folgen. Materialtypische Splitter, Funken, Blätter oder Blasen und kurze Kontaktlichter begleiten die Landung. Zum Abschluss wandern feine Lichtwellen über das Brett und die Bedienung blendet ein. Klick, Touch, Leertaste, Enter oder Escape können den Aufbau überspringen. Bei reduzierter Bewegung bleibt die Partie unmittelbar spielbar.
