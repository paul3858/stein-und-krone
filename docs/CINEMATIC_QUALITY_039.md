# Filmgestaltung CIN-039

## Ziel

Die Filmszenen zeigen bei Rochade, Umwandlung, Turmschlag, Damenschlag und Matt zuerst die beteiligten Brettfiguren. Die Figuren entfalten ihre Weltgestalt, führen die Aktion aus und kehren sichtbar zurück. Geometrie, Materialien, Größe und Ausrichtung an den Filmrändern entsprechen den Brettfiguren. Die Brettmodelle und die Schachregeln bleiben unverändert.

## Gestaltung und Umsetzung

- [Figuren A](../cinematics/film_guardian_sculpture_a.gd) und [Figuren B](../cinematics/film_guardian_sculpture_b.gd) enthalten die bearbeitbaren Modellquellen. Daraus entstehen 60 gebackene Filmfiguren für zehn Welten und sechs Rollen. Gelenke, Reliefs und Materialflächen bleiben getrennt. Die sichtbaren Modelle werden nur im Film verwendet.
- Die [Regiespur](../cinematics/shot_choreography.gd) legt für jede Welt und jedes Ereignis eigene Körper-, Dreh-, Kamera- und Lichtverläufe fest. Die [Zeitsteuerung](../cinematics/film_timeline.gd) verbindet die Bildhandlung mit dem Klangkontakt. Alle Posen können in beliebiger Reihenfolge abgetastet werden.
- [Materialreaktionen](../cinematics/film_physical_events.gd) ergänzen die Raumreaktion um gebackene, welt- und ereignisbezogene Flächen. Uhrwerk erhält ineinandergreifende Zahnräder mit abgestimmter Drehung. Die [Filmbeleuchtung](../cinematics/film_hero_lighting.gd) setzt ein weiches, farblich abgestimmtes Licht auf die Figuren. Bei deaktivierten intensiven Lichteffekten entfällt dieses Licht.
- Der [Foley-Generator](../tools/synthesize_film_foley.mjs) erzeugt lokale Materialstimmen. Die [Klangsteuerung](../cinematics/film_foley.gd) ordnet sie den Ereignissen zu und platziert sie zwischen den beteiligten Figuren. Die vorhandene Musik und die Trefferaufnahmen bleiben erhalten.
- Die [Vorbereitung](../cinematics/film_preparation.gd) lädt die für den Film benötigten Modelle, Oberflächen, Materialreaktionen und Klangdateien. Bei einer Umwandlung bleiben die vier möglichen Zielmodelle bis zur Auswahl verfügbar. Der Filmviewport hält die vorbereiteten Ressourcen bis zur Freigabe. Gemeinsame Material- und Texturcaches bleiben für spätere Szenen erhalten. Die Steinwelt lädt ihre gebackenen Felsflächen ebenfalls vor dem Aufbau.
- Die [Steinwände](../cinematics/stone_cliffs_039/bake_cliffs.gd) bestehen aus gebackenen Felsflächen und Schutt. Das [Material](../cinematics/stone_cliffs_039/cliff_surface.gdshader) verbindet zwei unterschiedlich große Mineralprojektionen. Jade und Polarlicht verwenden bei Ausgang und Rückkehr die lokale Bodenhöhe. Während der Verwandlung bleiben ihre eigenen Bewegungsbahnen erhalten.
- Die [Filmidentität](../cinematics/film_identity.gd) übernimmt die sichtbare Brettfigur ohne Austausch ihrer Modellteile oder Materialien. Für das Szenenlabor und die Bildprüfung erstellt die [Brettvorschau](../cinematics/film_board_models.gd) die passende Stage mit ihrer Palette. Der Blickwinkel der Figur gleitet während der Vorbereitung in die Aktionsrichtung und am Ende zurück.

## Gestaltungsgrundlagen

Antizipation, klar lesbare Bildgestaltung, Timing und nachlaufende Bewegung helfen dabei, die Handlung verständlich zu inszenieren. Die einzelnen Zeitverläufe setzen diese Prinzipien mit unterschiedlichen Pausen, Bögen und Rückbewegungen um. Die [Animationsübersicht von Walt Disney Animation Studios](https://disneyanimation.com/process/animation/) beschreibt diese Grundlagen.

Die [Godot-Dokumentation zu Rucklern](https://docs.godotengine.org/en/4.7/tutorials/rendering/jitter_stutter.html) beschreibt das Aufwärmen erstmals verwendeter Darstellungselemente. Die Vorbereitung zeichnet mehrere Filmposen vor der Wiedergabe. Die tatsächliche Startzeit hängt weiterhin vom Gerät und dem Zustand des Treibercaches ab.

## Lokale Sichtprüfung

Das [Szenenlabor](CINEMATIC_STUDIO.md) erlaubt das Abspielen und Abtasten der Filme. Die Figurenansicht startet mit `--script res://tools/film_sculpture_gallery.gd`. Mit `-- --skin=clockwork --view=three_quarter` lässt sich eine einzelne Welt ausgeben. Die Ausgabe liegt standardmäßig unter `.godot/film-gallery-039`.

Der [Szenenbildgenerator](../tools/render_cinematic_quality_cin039.gd) erzeugt pro Welt einen Bildbogen. Seine Zeilen zeigen Rochade, Umwandlung, Turmschlag, Damenschlag und Matt. Die Spalten zeigen Original, Verwandlung, Kontakt, Erholung und Rückkehr. Die Ausgabe liegt standardmäßig unter `.godot/cinematic-quality-039`.

Die [Bewegungsansicht](../tools/render_film_motion_study_cin039.gd) tastet eine Szene in 16 gleichmäßigen Wiedergabeschritten ab. Für eine andere Welt oder Szene lassen sich `--skin=clockwork` und `--event=promotion` nach `--` übergeben. Die [lokalen Bildbögen](../reports/evidence/CIN-039-scenes-final/) zeigen die geprüften Ansichten.

Die Modelle entstehen aus eigenständig gestalteten, reproduzierbaren Geometriequellen. Sie sind gebacken und bleiben über diese Quellen bearbeitbar. Bild- und Hörwirkung hängen auch von der Darstellung und dem Ausgabegerät ab.
