# Architektur und Projektbestand

Die statischen Uhrwerk-Hallflächen werden aus geprüften, vorberechneten Mesh-Ressourcen geladen. Fehlt ein passender Satz, baut das Weltskript die Flächen prozedural auf. [Erzeugung](../tools/bake_clockwork_hall.gd) und [Vorbereitungsmessung](../tests/cinematics/film_cold_stages_cin038.gd) stehen für die lokale Entwicklung bereit.

## Filmzeit und Szenenlabor CIN-038

[Filmzeit](../cinematics/film_timeline.gd) ordnet der Tonzeit eine stetige Szenenzeit zu. Die Welt und das Ereignis bestimmen die Zwischenposen. Kontakt und Klanganker bleiben synchron. Die Weltskripte werten ihre Posen aus absoluter Zeit aus.

[Filmidentität](../cinematics/film_identity.gd) übernimmt und restituiert die tatsächlichen Brettfiguren. [Uhrwerk-Details](../cinematics/clockwork_film_detail.gd) und [Welt-Details](../cinematics/world_film_details.gd) ergänzen die Filmformen. Die Geometrie wird je Welt und Rolle wiederverwendet. [Kontaktfragmente](../cinematics/fragment_trajectory.gd) lassen sich anhand ihrer Zeitposition ohne laufende Simulation berechnen.

Das separate [Szenenlabor](CINEMATIC_STUDIO.md) verwendet dieselben Filmressourcen und bietet Zeitsteuerung und Einzelbilder. Der Spielzustand bleibt beim Regelkern. Der [Entwicklungsplan](CINEMATIC_ROADMAP.md) enthält Gestaltung und Prüfmatrix.

## Filmräume für besondere Züge

[Wächterformen](../cinematics/guardian_forms.gd) bündeln die sichtbare Geometrie nach Gelenk und Material. Sie unterscheiden Welt und Schachrolle. [Wächteraktionen](../cinematics/guardian_actions.gd) setzen die thematischen Bewegungen aus dem absoluten Filmfortschritt zusammen. [Filmhinweise](../cinematics/film_caption.gd) benennen Ausgangsfigur, Gestalt und Partner.

WorldBase hält den Angreifer bei Schlägen bis zum Kontakt nahe seinem Ausgangspunkt. Die Aktion erreicht zuerst das Ziel. Bei Matt durch Schlag wird das tatsächliche Opfer übernommen. Bei gleichzeitiger Umwandlung übernimmt eine dritte Filmidentität die gewählte Figur.

[Der Filmdirektor](../cinematics/director.gd) zeigt bei Rochade, Umwandlung, Matt und Schlägen gegen Dame oder Turm einen eigenen 3D-Raum im SubViewport. Die Übergänge verwenden zehn thematische Masken. Während der vollständig sichtbaren Filmmitte wird die Brettkamera vorübergehend ausgeblendet. Beim Überspringen und beim Wechsel der Einstellungen werden Kamera, HUD und Ton wiederhergestellt.

Die zehn `cinematics/world_*.gd`-Skripte gestalten Räume, Figuren, Kamera und Bewegung unabhängig. [WorldBase](../cinematics/world_base.gd) stellt Geometrie, Materialien, Schatten und Beleuchtung sowie die zeitliche Abstimmung und Kameraführung bereit. [Raumluft](../cinematics/room_air.gd) ergänzt thematisch bewegte Partikel und räumliche Lichtschächte. [FilmAudio](../cinematics/film_audio.gd) spielt die zur Welt und zum Ereignis passende Stereoaufnahme ab. Der Regelkern behält die alleinige Zuständigkeit für Stellung und Zugprotokoll. Reduzierte Bewegung verwendet weiterhin den kurzen Zugablauf.

[Filmidentität](../cinematics/film_identity.gd) übernimmt beim Spielstart der Szene die tatsächlichen beteiligten Brettfiguren und bewegt ihre thematischen 3D-Teile. Während der kurzen Öffnung bleiben rein visuelle Brettproxies sichtbar. Beim Schließen, Überspringen und Abbruch gibt der Direktor die Originale vor dem Freigeben des Filmraums zurück. Die Zugauflösung setzt ihre endgültigen Brettpositionen. Bei einer Umwandlung übernimmt die gewählte neue Figur die Rückkehr. [Filmvorbereitung](../cinematics/film_preparation.gd) lädt Skripte gestaffelt auf dem Hauptthread und Ton asynchron. Sie bereitet einen Raum für die Zugart vor. Bei Umwandlungen wird die Zielgestalt bei der Übergabe angepasst. Unterscheiden sich die möglichen Zugarten durch Matt, kann der offene Dialog einen zweiten Raum vorbereiten. Der ungewählte Raum wird freigegeben. Die Geometrie wird auf dem Hauptthread aufgebaut. Bei einem grafischen Renderer werden Anfangs- und Verwandlungszustände vorab gezeichnet. Der vorbereitete Viewport hat unabhängig vom Vorbereitungsdienst einen Besitzer, bis ihn der Direktor übernimmt.

Oberflächen, Normalmaps, HDR-Reflexionen und Klangfolgen entstehen lokal aus den Werkzeugen unter `tools/`. Die Grafik nutzt Forward+ für Umgebungsverdeckung und weiterhin Compatibility im Web. Geometrie und Effekte werden anhand eines absoluten Fortschritts ausgewertet. Wiederholtes Abtasten ergibt dieselbe Pose.

## Frühere Uhrwerk-Zuginszenierung

Für lokale Partien verwendet das Spiel inzwischen den oben beschriebenen Filmraum. Die folgenden Bausteine bleiben für bestehende Einzelprüfungen erhalten.

[Die Uhrwerk-Sequenz](../clockwork_sequence.gd) erhält vom Spielkoordinator bereits geprüfte Zugdaten und verändert ausschließlich die Darstellung. Sie sichert die Posen vorhandener Figuren, setzt vorübergehend mechanische Wächter ein und stellt alle Posen beim Abschluss oder Überspringen wieder her. [Wächtermodelle](../clockwork_guardians.gd) verwenden gemeinsam genutzte Geometrie und bewegliche Gelenke. [Brett und Kulisse](../clockwork_sequence_effects.gd) liefern zeitlich abgestimmte Mechanik und gebündelte Fragmente. [Klangsignale](../clockwork_cue_audio.gd) wählen Varianten nach Zug und Figur, nutzen die vorhandene Effektlautstärke und begrenzen gleichzeitige Stimmen. [Klanggenerator](../tools/synthesize_clockwork_cues.mjs) Der Spielkoordinator steuert Kamera, Zugabschluss und Verlauf.

Bestandsaufnahme BASELINE-001 vom 17. Dezember 2026. Befunde, Messungen und Prüfnachweise stehen im [Entwicklungsbericht](../reports/DEVELOPMENT_REPORT.md).

## Laufzeit und Struktur

Die Projekteinstellungen deklarieren Godot 4.7 und Forward+. Der lokal ausgeführte Windows-Editor meldet `4.7.1.stable.official.a13da4feb`. Das Projekt nutzt GDScript und Godots Shader-Sprache. Das Hauptfenster ist initial auf 1280 × 800 eingestellt. Forward+ ist der Desktop-Standard. Für Mobile und Web ist der Compatibility-Renderer konfiguriert. [Projektkonfiguration](../project.godot)

Der Großteil der Implementierung liegt im Projektstamm. Der Bestand umfasst 52 GDScript-Dateien, 27 Shader, einen Shader-Include, zwei gespeicherte Szenen, 12 `.tres`- und 54 `.res`-Dateien. Typisierte Präsentations-, Bewegungs-, Sound- und Effektressourcen liegen als `.tres` vor. Die gebackenen Menüvorschauen belegen rund 33,1 MiB und die vorbereiteten Audioressourcen rund 3,8 MiB auf der Festplatte. Das sind Dateigrößen. Der Bestandscheck fand keine externen Paketmanifeste, Plug-ins oder GDExtensions. Der lokale Godot-Editor ist die Voraussetzung zum Öffnen und Ausführen des Projekts.

| Szene oder Verzeichnis | Aufgabe |
| --- | --- |
| [main.tscn](../main.tscn) | Projekteinstieg, instanziiert den Spielkoordinator. Menü, Brett und HUD werden programmatisch aufgebaut. |
| [visual_lab.tscn](../visual_lab.tscn) | Separates Labor für Materialien, Posen, Effekte und Arena-Ausschnitte. Der Schlagversuch übergibt das gewählte Opfersymbol an das gemeinsame Abdrucksystem. [Teststrategie](TESTING.md) |
| [menu_previews/](../menu_previews/) | Zehn gebackene Portraits und zehn Beispielclips. Das Menü spielt die Clips für die fokussierte Spielwelt ab. |
| [tools/bake_menu_examples.gd](../tools/bake_menu_examples.gd) | Entwicklerwerkzeug zum Erzeugen der Menüclips aus dem 3D-Setup. |

## Verantwortlichkeiten

| Bereich | Aktuelle Verantwortlichkeit |
| --- | --- |
| Schachregeln | [chess_rules.gd](../chess_rules.gd) verwaltet Stellung, Zugseite, legalen Zugraum, FEN, Sonderzüge, Zughistorie, Schach und Ergebnisregeln. |
| Spielablauf und Eingaben | [game.gd](../game.gd) koordiniert Menü, Demo und lokale Partie. Es übersetzt Zeiger- und Zieheingaben in Felder, befragt die Regeln, führt gültige Züge aus und stellt Reihenfolge von Effekten, Speicherung und HUD sicher. |
| Verlauf | [match_history.gd](../match_history.gd) baut aus dem Zugprotokoll unabhängige Stellungs-Snapshots auf. Live und Wiederaufbau verwenden dieselbe Eintragsklasse für die Notation. [match_overview.gd](../match_overview.gd) zeigt Verlauf, geschlagene Figuren und das Vorschaubrett. |
| Speicherung | [local_save.gd](../local_save.gd) schreibt einen lokalen JSON-Spielstand in `user://lokale-partie.json`. [visual_preferences.gd](../visual_preferences.gd) speichert Darstellung in `user://darstellung.cfg`. [stone_audio.gd](../stone_audio.gd) verwaltet Sound und speichert Einstellungen in `user://ton.cfg`. |
| Oberfläche | [menu_front.gd](../menu_front.gd) steuert Startmenü und Skin-Wahl. [demo_hud.gd](../demo_hud.gd) enthält die Partie- und Demooberfläche, Pause, Einstellungen und Dialoge. [art_ui.gd](../art_ui.gd) bündelt UI-Stile. |
| Modell und Arena | [presentation_pack.gd](../presentation_pack.gd) beschreibt ein Skin-Paket. [arena_set.gd](../arena_set.gd) stellt die Selektion von Arena-Szenen für normale Ansicht und Nahaufnahmen bereit. Die vorhandenen Stage- und Hallen-Skripte erzeugen Brett, Kulissen, Licht und Geometrie, unter anderem [chess_stage.gd](../chess_stage.gd), [forest_stage.gd](../forest_stage.gd) und [craft_stage.gd](../craft_stage.gd). |
| Bewegung und Effekte | Die Skin-Implementierungen [Stein](../stone_skin.gd), [Wald](../forest_skin.gd) und [Handwerk](../craft_skin.gd) treiben Figurenbewegung und VFX. [stone_camera.gd](../stone_camera.gd) hält die Auswahl und Auswertung der Kameraereignisse. [polish_profile.tres](../polish_profile.tres) enthält Werte für Spielgefühl und Übergänge. |

## Zug und Speicherung

Bei einer Zielauswahl prüft der Koordinator die legalen Züge und löst bei Bedarf die Umwandlungsauswahl aus. Er schreibt einen bestätigten Zug über `Rules.play()` in die Stellung. Die Darstellung erhält anschließend bereits ermittelte Daten wie Figur, Opfer, Schach, Kameratyp und Ergebnis. Die nächste Auswahl wird nach dem Zugübergang freigegeben.

Die Regelengine erzeugt Kandidaten, kopiert für die Legalisierung jeweils die Stellung und verwirft Züge, die den eigenen König im Schach lassen. Der Wiederholungsschlüssel enthält Brett, Zugseite, Rochaderechte und ein gegebenenfalls legal nutzbares En-passant-Feld. `play()` erwartet intern bereits geprüfte Züge. `play_notation()` prüft die Koordinaten-Notation über die legalen Züge. Ein Ergebnistyp mit Grund und Siegerfarbe steuert die lokale Anzeige, die Aktivmarkierung beim Speichern und die Mattinszenierung. Der FEN-Parser dient eingebauten Stellungen und Testaufbauten. Eine robuste Validierung beliebiger Feldinhalte und eine öffentliche Importoberfläche fehlen.

Spielstandversion 1 speichert das Zugprotokoll ab der Grundstellung, den Aktivstatus, die Skin-ID und die Farbzuordnung. Der Lader prüft die Grundstellung sowie Legalität und automatisches Partieende bei jedem Halbzug. Ein aktiver Spielstand mit Ende in der Zugfolge bleibt beim Ablehnen auf dem Datenträger. Ein regulärer aktiver Altstand ohne kosmetische Angaben nutzt Stein und Weiß für die erste Person. Die Speicherung schreibt zunächst eine temporäre Datei und ersetzt danach die Zieldatei.

## Darstellung und Kosten

- [chess_stage.gd](../chess_stage.gd) baut Figur, Brett, Boden und Beleuchtung aus Meshes und Materialien. Instanzgruppen bündeln unter anderem Brettdetails und Waldvegetation. Forward+ verwendet im Hauptsetup zusätzliche Beleuchtungsfunktionen. Einzelne Nahlichtquellen aktivieren Schatten abhängig vom Renderer. [Waldgeometrie](../forest_arena_geometry.gd) · [Hallenlicht](../stone_hall.gd)
- Neue Partie, Fortsetzen und Revanche verwenden denselben abbrechbaren Startablauf für alle zehn Skins. [game.gd](../game.gd) bereitet beim Skin-Wechsel Raumkern und Bühne in Arbeitsschritten vor. Die Bühne entsteht in einem ausgeblendeten SubViewport. Figuren und Verlauf werden vor der sichtbaren Übernahme vorbereitet. Das Ersetzen der gespeicherten Partie beginnt nach der Vorbereitung. Beim Abbruch bleibt der Dialog bis zur Bereinigung modal. Ausrangierte Darstellungsknoten werden nach Freigabe des Bretts schrittweise abgebaut.
- [stone_hall.gd](../stone_hall.gd) lädt zusätzliche Dekoration und Ereignisräume nach, solange das Brett bereitsteht und kein Zug animiert wird. Die geschlossene Steinhülle gehört zum Raumkern. Früh ausgelöste Spezialzüge verwenden den Brett-Ausschnitt, bis ihr Raum bereitsteht. `ArenaSet` unterstützt weiter projektierte `PackedScene`-Räume.
- [menu_crown.gd](../menu_crown.gd) rendert die Krone in einem eigenen SubViewport. [menu_example_player.gd](../menu_example_player.gd) dekodiert gebackene WebP-Einzelbilder der Vorschau bei einem Bildwechsel und aktualisiert die GPU-Textur. [Bake-Werkzeug](../tools/bake_menu_examples.gd)
- [stone_audio.gd](../stone_audio.gd) steuert materialtypische Sounds und Atmosphäre. Körpergesten, Treffer und Umgebungseffekte werden über Kurven, Tweens, Shader, Partikel, getaktete Audios und skinabhängige Kameraprofile zusammengesetzt.
- Neue Partien zeigen nach der Vorbereitung ein Kreisportal und einen gestaffelten Aufbau. [Portal](../match_intro_portal.gd) hält einmalig das Menübild fest und öffnet es über einen Shader. [Fallanimation](../match_intro_drops.gd) übernimmt vorübergehend die Szeneriegruppen und die bereits positionierten Figuren. [Spielkoordinator](../game.gd) beendet den Aufbau beim Überspringen und gibt dann die Eingabe frei. Fortsetzen und reduzierte Bewegung zeigen die Stellung unmittelbar.
- Im Compatibility-Renderer erhält ausschließlich das Bodenmaterial des Wurzelgewölbes eine an die vorhandene Texturzeichnung gekoppelte Aufhellung. [Waldgeometrie](../forest_arena_geometry.gd) · [Boden-Shader](../forest_ground.gdshader)

## Grenzen der aktuellen Trennung

Die Regeln und das Speichern besitzen eigene Module. Eingaben, Spielfluss und visuelle Taktung laufen weiterhin im Hauptkoordinator zusammen. Ein neuer Modus muss an die Entscheidungspunkte für Zugberechtigung, Zustandswechsel und HUD andocken. Der aktuelle Verlauf und der Spielstand rekonstruieren aus der klassischen Grundstellung. Für Varianten mit anderer Startstellung oder andere Spielarten müsste der Ausgangszustand explizit mitgeführt werden. [Entscheidungen](DECISIONS.md)

## Darstellung des Partieaufbaus

Der Partieaufbau verwendet [Fallbewegung](../match_intro_drops.gd) und [gebündelte Effekte](../match_intro_effects.gd) ausschließlich zur Darstellung. Der Koordinator stellt Kamera und HUD nach Abschluss oder Überspringen wieder her. [Uhrwerk](../clock_arena.gd) erhält während des Aufbaus einen vorübergehenden Geschwindigkeitsfaktor.

