# Teststrategie

## Kameraführung und Umwandlungswahl

Die Kamera- und Dialogprüfungen benötigen einen grafischen Renderer. Die Umwandlungsmodelle lassen sich auch ohne Fenster prüfen.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/promotion_warm_fix036.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/camera_continuity_fix036.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/camera_visibility_fix036.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/promotion_choices_fix036.gd
```

Für Forward+ lässt sich `gl_compatibility` durch `forward_plus` ersetzen. Die Sichtprüfung umfasst zehn Welten, fünf Ereignisse, sechs Figuren und drei Fenstergrößen. Für lokale Prüfungen getrennte `APPDATA`- und `LOCALAPPDATA`-Ordner verwenden.

## Filmaktionen, Kamera und Klang

Für die Sichtprüfung und die Bewegungs- und Instanzdaten ist ein grafischer Renderer erforderlich. Der Headless-Renderer speichert keine MultiMesh-Transformationen. Die übrigen Prüfungen können ohne Fenster laufen.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/review_action033_audio.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_warm_reuse_test.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/review_action033_motion.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/review_action033_camera.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/film_camera_batch_test.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/film_framing_test.gd
```

Der Bildausschnitttest kann mit `-- --world=stone` auf eine Welt begrenzt werden. Der Klangtest prüft PCM-Pegel und Kontaktverlauf. Die Wirkung beim Hören erfordert eine Hörprobe. Die Galerie lässt sich mit `tests/cinematics/guardian_gallery_render.gd` grafisch erzeugen. Leistungsmessungen sollten warmen und kalten Start getrennt erfassen.

## Filmfiguren und Bewegungsabläufe

Die Prüfungen kontrollieren Figurenidentität, zeitlichen Verlauf, Vorbereitung, Überspringen und Rückkehr zur Partie. Die grafische Prüfung misst zusätzlich den direkten Start und den Start nach einer Auswahlvorschau.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_identity_model_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/review_action_rhythm.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_preparation_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/review_action_factory.gd
& $godotExe --path . --rendering-method forward_plus --audio-driver Dummy --resolution 1280x800 --script res://tests/cinematics/review_action_render.gd -- --all --preview
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x800 --script res://tests/cinematics/review_action_render.gd -- --all --no-images
```

Die Grafikprüfung schreibt Bildproben in den Projektcache. Für den direkten Start entfällt `--preview`. Die gemessenen Zeiten hängen von Gerät, Treiber und bereits geladenen Shadern ab.

## Filmräume und besondere Züge

Die folgenden Prüfungen verwenden getrennte Testspielstände. Godot 4.7.1 unterstützt die projektseitigen Renderpfade Forward+ und Compatibility.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --max-fps 120 --script res://tests/cinematics/review_worlds.gd
& $godotExe --headless --path . --audio-driver Dummy --max-fps 120 --script res://tests/cinematics/review_director.gd
& $godotExe --headless --path . --audio-driver Dummy --max-fps 120 --script res://tests/cinematics/review_game.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/review_audio.gd
& $godotExe --headless --path . --script res://tests/cinematics/room_surface_test.gd
& $godotExe --headless --path . --script res://tests/cinematics/review_room_air.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/review_room_air.gd
& $godotExe --path . --rendering-method forward_plus --resolution 1280x800 --audio-driver Dummy --disable-vsync --script res://tests/cinematics/room_gpu_benchmark.gd
& $godotExe --path . --rendering-method forward_plus --resolution 1280x800 --audio-driver Dummy --disable-vsync --script res://tests/cinematics/room_gpu_benchmark.gd -- --no-ssao
```

Die Raumluftprüfung liest Instanztransformationen nur mit einem grafischen Renderer zurück. Die Bildprüfung benötigt ebenfalls einen grafischen Renderer. Der GPU-Vergleich verwendet je Welt 20 Aufwärm- und 40 Messbilder mit ausgeschaltetem VSync. Die Werte erfassen den isolierten Filmraum.

## Uhrwerk-Zuginszenierung

Die folgenden Prüfungen verwenden getrennte Testspielstände. Sie kontrollieren Modelle, Sequenzen, Sonderzüge, Überspringen und Einstellungen.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/animation/guardian_models.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/animation/clockwork_cue_audio_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/animation/artist_clockwork_sequence.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/animation/developer_clockwork_policy.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/animation/review_clock_sequence.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/animation/review_clock_game.gd
& $godotExe --path . --audio-driver Dummy --rendering-method forward_plus --resolution 1280x800 --script res://tests/performance/clockwork_animation_benchmark.gd
```

Der grafische Benchmark misst dieselbe Brettstellung in Ruhe und während eines Damenschlags. Für den zweiten Renderpfad `--rendering-method gl_compatibility` verwenden. Die Ausgabe trennt Bildintervalle, Renderzeiten, Zeichenaufrufe und den Aufbau des ersten Zugs.

## Licht, Schlagwirkung und Szenerie

```powershell
& $godotExe --path . --headless --script res://tests/visual/scenery_reveal_test.gd
& $godotExe --path . --headless --script res://tests/visual/static_merge_test.gd
& $godotExe --path . --headless --script res://tests/visual/background_quality_test.gd
& $godotExe --path . --headless --script res://tests/audio/piece_sound_test.gd
& $godotExe --path . --headless --max-fps 120 --script res://tests/visual/piece_capture_test.gd
& $godotExe --path . --headless --max-fps 120 --script res://tests/visual/piece_capture_test.gd -- --reduced
& $godotExe --path . --audio-driver Dummy --resolution 1280x800 --script res://tests/visual/arena_themes_test.gd -- --capture=res://.godot/arena-check --motion-frames --benchmark
```

Die Szenerieprüfung kontrolliert Gruppen, Abbruch und reduzierte Bewegung. Der Bündelungstest prüft Geometrie, Material und Transformationen. Der Schlagtest verwendet getrennte Spielstände und prüft Kontakt, Bruch und Ausblenden der Opfer. Die Grafikprüfung benötigt einen sichtbaren Renderer.

Die Hintergrundprüfung simuliert niedrige und hohe Bildraten sowie die Wiederherstellung von Schatten und manuellen Einstellungen. Für die Prüfung mit gerenderten Bildern wird die Bildrate zeitweise begrenzt und anschließend erhöht.

```powershell
& $godotExe --path . --audio-driver Dummy --resolution 1280x800 --script res://tests/visual/background_quality_render_test.gd
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x800 --script res://tests/visual/background_quality_render_test.gd
```

## Klangwelten

Der Test prüft die fünf neuen Umgebungen und Ereignisklänge, die Wiederholung der Schleifen sowie Lautstärke und Stummschaltung. Die bestehenden Figurentreffer bleiben ebenfalls abgedeckt.

```powershell
& $godotExe --path . --headless --script res://tests/audio/theme_sound_test.gd
& $godotExe --path . --headless --script res://tests/audio/piece_sound_test.gd
node tests/audio/ambience_character_test.mjs
node tests/audio/event_character_test.mjs
& node tools/link_themes.mjs --check
```

Die Node-Tests prüfen Pegel, Übergänge und zeitliche Unterschiede der Umgebungen sowie die Trennung von Sieg und Umwandlung. Die Klangdateien lassen sich mit `node tools/synthesize_themes.mjs` lokal neu erzeugen. Der Schalter `--sieg-only` erzeugt nur die fünf Siegdateien. Danach Godot die WAV-Dateien erneut importieren lassen. Die fünf Atmosphären benötigen die Importoption für Vorwärtswiederholung. Die Figurenbänke der neuen Welten erzeugt der folgende Befehl, ohne die alten Bänke zu überschreiben.

```powershell
& $godotExe --path . --headless --script res://tools/bake_piece_sounds.gd -- --new-only
```

## Aufbau neuer Partien

Die Startprüfungen kontrollieren Reihenfolge, Farbpaare, Überspringen, Eingabesperre, Spielstand und reduzierte Bewegung. Der unabhängige Test prüft außerdem Brettprojektion und mehrere Fenstergrößen. Für den sichtbaren Portal- und Fallverlauf ist eine Grafikprüfung im Fenster nötig.

```powershell
& $godotExe --path . --headless --audio-driver Dummy --max-fps 120 --script res://tests/intro/developer_start_flow.gd
& $godotExe --path . --headless --audio-driver Dummy --max-fps 120 --script res://tests/intro/review_intro.gd -- --all-full
& $godotExe --path . --headless --audio-driver Dummy --max-fps 120 --script res://tests/intro/review_intro.gd
```

## Schachregeln, Spielstände und Export

```powershell
& $godotExe --path . --headless --script res://tests/gameplay/chess_rules_regression_test.gd
& $godotExe --path . --headless --script res://tests/gameplay/local_save_regression_test.gd
& $godotExe --path . --headless --script res://tests/gameplay/local_save_regression_test.gd -- --workspace-fixture
& $godotExe --path . --headless --editor --export-release "Windows Desktop" "<Windows-Ausgabe>/SteinUndKrone.exe"
& $godotExe --path . --headless --editor --export-release "Web" "<Web-Ausgabe>/index.html"
```

Für den Export müssen die zu Godot 4.7.1 passenden Vorlagen installiert sein. Web verwendet die Variante ohne Threads. Den Browserexport über einen lokalen Webserver öffnen und Start, Auswahl und Partie prüfen. Die Exporte schließen Berichte, Tests und Werkzeuge aus.

Bei eingeschränktem Zugriff auf `user://` verwendet `--workspace-fixture` für die Spielstandsprüfung den Projektcache. Ohne den Schalter prüft sie den üblichen Benutzerpfad.

## Szenerien der fünf neuen Skins

Der Test prüft die importierten 3D-Modelle, ihre Größe und Materialgruppen sowie alle fünf Hauptarenen und jeweils vier Nahaufnahmen. Er prüft auch reduzierte Bewegung und gedämpftes Licht. Spielstände und Einstellungen werden getrennt angelegt.

```powershell
& $godotExe --path . --headless --script res://tests/visual/arena_themes_test.gd
& $godotExe --path . --audio-driver Dummy --resolution 1280x800 --script res://tests/visual/arena_themes_test.gd -- --capture=res://.godot/arena-captures --benchmark
& $godotExe --path . --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x800 --script res://tests/visual/arena_themes_test.gd -- --capture=res://.godot/arena-compat-captures
```

Für die Bildzeitmessung VSync und FPS-Limit ausgeschaltet lassen. Der Test verwendet 45 Aufwärmbilder und 90 Messbilder je Skin. Die Ergebnisse hängen von Grafikgerät und Treiber ab. Die lokalen Modelle lassen sich mit Blender 4.5 über `tools/build_arena_dressings.py` neu erzeugen.

Für die Themenplattformen prüft ein zusätzlicher Test Maße, Materialgruppen und Auflagepunkte. Der Grafiktest erfasst mit `--motion-frames` zwei Zeitpunkte je Welt und prüft die bewegten Instanzen. Der Headless-Renderer liefert für diese Instanzen keine verlässlichen Transformationswerte.

```powershell
& $godotExe --path . --headless --script res://tests/visual/world_plinth_test.gd
& $godotExe --path . --audio-driver Dummy --resolution 1280x800 --script res://tests/visual/arena_themes_test.gd -- --capture=res://.godot/world-motion --motion-frames --benchmark
```

## Hauptmenü und Skin-Auswahl

Der isolierte Menütest prüft Navigation, Auswahl, Fortsetzen, Größenwechsel und Vorschauoptionen.

```powershell
& $godotExe --path . --headless --script res://tests/ui/menu_studio_test.gd
& $godotExe --path . --headless --script res://tests/ui/menu_juice_test.gd --max-fps 120
& $godotExe --path . --headless --script res://tests/ui/menu_audio_test.gd
& $godotExe --path . --headless --script res://tests/ui/chess_symbols_test.gd
& $godotExe --path . --headless --script res://tests/ui/menu_integration_test.gd
```

Die Bildwirkung zusätzlich mit einem Grafikrenderer prüfen. Die Skin-Karten lassen sich bei Bedarf mit `--script res://tools/bake_menu_skin_cards.gd` neu rendern.

Der grafische Menü-Benchmark misst die statische Vorschau und einen erzwungenen kontinuierlichen Renderlauf. Auflösung, Renderer, Aufwärmphase und Stichprobengröße werden protokolliert.

Der Starttest erfasst die erste spielbare Ansicht, den vollständigen Hintergrundaufbau und die längste Bildpause bei erneutem Start und Skin-Wechsel. Der erste Lauf eines neuen Prozesses kann weiterhin auf vorhandene Treiber- und Dateicaches zugreifen.

```powershell
& $godotExe --path . --audio-driver Dummy --resolution 1280x800 --script res://tests/performance/arena_start_benchmark.gd
& $godotExe --path . --audio-driver Dummy --resolution 1280x800 --script res://tests/performance/background_effect_benchmark.gd
```

```powershell
& $godotExe --path . --audio-driver Dummy --script res://tests/performance/menu_render_benchmark.gd
& $godotExe --path . --audio-driver Dummy --script res://tests/visual/menu_preview_render_test.gd --max-fps 60
```

## Figuren-Batches und Umwandlungsreset

Der Geometrietest vergleicht Dreiecksanzahl und Oberfläche vor und nach dem Zusammenfassen der Figuren in den fünf neuen Spielwelten. Für die Sichtprüfung zusätzlich einen Springerzug und einen Springerschlag im laufenden Spiel prüfen.

Die versionierbaren Headless-Tests prüfen die statischen Figurenteile in mehreren Posen und wiederholte oder abgebrochene Umwandlungen aller Skins. Sie verwenden getrennte Testspielstände und Einstellungen unter `user://` und melden Fehler über den Exitcode.

```powershell
& $godotExe --path . --headless --script res://tests/visual/piece_geometry_batch_test.gd
& $godotExe --path . --headless --script res://tests/visual/batch_pose.gd
& $godotExe --path . --headless --script res://tests/visual/promotion_reset.gd
```

Die grafische Sichtprüfung und die Messung der Zeichenaufrufe bleiben bei Änderungen an Materialien oder Geometrie erforderlich.

## Reduzierte Bewegung während eines Zuges

Der Test schaltet während des Figurenzuges und des Seitenwechsels über die Einstellungen um. Er prüft den einmaligen Abschluss, das Fortsetzen und das Überspringen einer langen Mattanimation mit getrennten Testspielständen.

```powershell
& $godotExe --path . --headless --max-fps 120 --script res://tests/gameplay/reduced_motion_test.gd
& $godotExe --path . --audio-driver Dummy --resolution 1280x800 --script res://tests/gameplay/reduced_motion_test.gd
```

Die folgenden Prüfungen sind ein Arbeitsplan für die Rollen. Tatsächlich ausgeführte Prüfungen gehören mit Version, Arbeitsstand und Ergebnis in den jeweiligen Bericht. Die Prüfschritte werden nach dem Umfang der Änderung ausgewählt. Änderungen an Darstellung, Eingabe oder Animation werden zusätzlich im laufenden Spiel beurteilt.

## Projekt starten

Das Projekt im Godot-4.7-Editor über `project.godot` öffnen und über die Hauptszene starten. Der geprüfte lokale Windows-Patchstand ist 4.7.1. Für einen CLI-Lauf mit PowerShell kann der vollständige Pfad zur installierten Konsolenvariante verwendet werden.

```powershell
$godotExe = '<Pfad zur Godot-4.7-Konsolenanwendung>'
& $godotExe --version
& $godotExe --path .
```

Entwicklertests mit isolierter Spielstandsdatei ausführen, wenn Laden, Ersetzen oder Löschen von Daten zur Prüfung gehört. So wird die reguläre lokale Partie geschützt.

## Bestätigten Visual-Lab-Fehler reproduzieren

Ausführung im Projektstamm mit der oben gesetzten Variable. Der frühere Baseline-Stand meldet einen Aufruf von `capture_imprint()` mit vier statt fünf Argumenten. Im korrigierten Stand soll die Prüfung mit Exitcode 0 enden. [Bekannte Probleme](KNOWN_ISSUES.md)

```powershell
& $godotExe --path . --headless --check-only --script res://visual_lab.gd
```

Die Szene `visual_lab.tscn` im Editor direkt starten. Einen hellen und einen dunklen Schlag mit verschiedenen Opfern prüfen. Die Sequenz neu starten und danach Arena-Auswahl und reduzierte Bewegung ausprobieren. Der Abdruck übernimmt die Form des gewählten Opfers.

## Funktionsprüfung

| Bereich | Prüfpunkte |
| --- | --- |
| Lokale Partie | Neu starten, legale Zielmarkierungen, Klickzug, gültiges und ungültiges Ablegen, Seitenwechsel, Touch. |
| Schachregeln | Schach und Matt, Patt, Rochade auf beiden Seiten, En passant, Umwandlung mit allen vier Figuren, Remis nach Zugzahl oder Wiederholung, Fälle ohne Mattmaterial und tote Stellungen. |
| Zugverlauf | Frühere Stellung öffnen, aktuelle Stellung wieder anwählen und direkt weiterspielen. Geschlagene Figuren und Mattzeichen im Live-Verlauf und nach Wiederaufbau prüfen. Für Matt die Folge `f2f3 e7e5 g2g4 d8h4` verwenden. Der letzte Zug lautet `d8–h4#`. |
| Daten | Nach mehreren Zügen schließen und fortsetzen. Skin, Zugseite, Farbzuordnung und Verlauf prüfen. Altes Format ohne kosmetische Felder, beschädigte Daten, bestätigtes Ersetzen und Revanche berücksichtigen. |
| Menü und Einstellungen | Skin-Auswahl per Maus und Tastatur, ganze Bretter in den fünf Kreisen, große Vorschau mit Fokuswechsel und Schleife, Lautstärke und gespeicherte Optionen. Escape, Pause und Rückkehr in die Partie prüfen. |

## Grafische Abnahme

- Relevante Fenstergrößen sind 360 × 540, 390 × 720, 640 × 480, 800 × 600 und 1280 × 800. Beim Öffnen und Schließen der Partieübersicht Brettgröße, Eingabefläche und Rückkehr des Fokus prüfen.
- Pro betroffenem Skin mindestens Normalzug, Schlag und ein Spezialereignis mit Originaltempo ansehen. Bei Änderungen an Räumen zusätzlich Eintritt und Austritt der Nahaufnahmen sowie Zwischenbilder des Seitenwechsels kontrollieren.
- Längere Sequenzen pausieren und überspringen. Reduzierte Bewegung, deaktiviertes Kamerawackeln und deaktivierte intensive Lichteffekte getrennt prüfen. Zug, Treffer und Ergebnis müssen erkennbar bleiben.
- Bildzeiten für Vorher und Nachher möglichst mit derselben Stellung, Fenstergröße, Kamera, Hardware und demselben Renderer erheben. Bei Releaseprüfungen Forward+ auf Windows und den konfigurierten Compatibility-Pfad der Zielgeräte separat prüfen.

Der [archivierte Einrichtungsbericht](../reports/archive/SK-SETUP-001/DEVELOPMENT_REPORT.md) enthält den ersten Smoke-Test. Der aktuelle Entwicklungsbericht dokumentiert die breitere Produkt-Baseline.

## Ausgeführte Produkt-Baseline

Die Baseline verwendet externe GDScript-Prüfdateien und temporäre Spielstände. Der Nachweisordner und das Archiv sind in der Übergabe verlinkt. Aus dem Projektstamm lassen sich die Läufe nach Entpacken der Prüfdateien wiederholen. Als `$baselineDir` einen beschreibbaren Ordner mit den Prüfskripten angeben. Die Skripte legen dort die Testspielstände und grafischen Referenzbilder an.

```powershell
& $godotExe --path . --headless --script "$baselineDir/skriptpruefung.gd"
& $godotExe --path . --headless --script "$baselineDir/regeln.gd"
& $godotExe --path . --headless --resolution 1280x800 --script "$baselineDir/integration.gd"
& $godotExe --path . --headless --script "$baselineDir/kamera.gd"
& $godotExe --path . --script "$baselineDir/grafik-ungekappt.gd" --audio-driver Dummy --resolution 1280x800 --disable-vsync --max-fps 0
& $godotExe --path . --script "$baselineDir/grafik-ungekappt.gd" --audio-driver Dummy --resolution 1280x800 --disable-vsync --max-fps 0 --rendering-method gl_compatibility --rendering-driver opengl3
```

Der archivierte Baseline-Ladescan meldet wegen SKI-001 Exitcode 1. Im korrigierten Stand sind 52 Skripte ladbar. Der Kameratest tastet 25 Folgen in Schritten von 1/30 Sekunde ab und verwendet die vorhandene Hallengrenzen-Prüfung. Das misst Kamerageometrie, während grafische Referenzaufnahmen die tatsächlich gerenderten Ausschnitte stichprobenartig belegen.

## Regressionen der Pflichtkorrekturen

Die Prüfskripte im aktuellen Nachweisarchiv testen die beiden FIDE-Stellungen aus BASELINE-001, den abgewiesenen Wiederholungsspielstand, reguläres Fortsetzen, den frühen Kamerafallback und das Schließen während der Vorbereitung. Die 20 Skinwechsel erfassen an denselben Endpunkten Node-, Objekt-, Ressourcen- und Speicherzähler. Die grafischen Prüfungen verwenden Windows-Forward+ und OpenGL-Compatibility.

```powershell
& $godotExe --path . --headless --resolution 1280x800 --script "$baselineDir/abnahme.gd"
& $godotExe --path . --headless --script "$baselineDir/wechsel.gd" -- stress
& $godotExe --path . --headless --script "$baselineDir/wechsel.gd" -- close
& $godotExe --path . --script "$baselineDir/wald.gd" --resolution 1280x800 --audio-driver Dummy --max-fps 60
& $godotExe --path . --script "$baselineDir/wald.gd" --resolution 1280x800 --audio-driver Dummy --max-fps 60 --rendering-method gl_compatibility --rendering-driver opengl3
& $godotExe --path . --script "$baselineDir/start-messreihe.gd" --resolution 1280x800 --audio-driver Dummy --disable-vsync --max-fps 60 -- winter 2
```

`start-messreihe.gd` protokolliert je Prozess die erste präsentierte Rückmeldung, die spielbare Brettansicht und das längste Intervall dazwischen. Die lokale Reihe verwendet einen separaten Prozess je Wiederholungspaar. GPU- und Treiberkosten stecken in den Frame-Intervallen. Die getrennten Profilprotokolle ordnen die CPU-Aufbauphasen zu.

Für tieferes Profiling stehen der Script-Debugger und die in der lokalen Godot-Hilfe bestätigten Optionen `--profiling` und `--gpu-profile` zur Verfügung. Die Baseline erfasst präsentierte Frame-Intervalle, GPU-Zeiten des Viewports, Spitzenwerte der Renderzähler und den synchronen Skin-Aufbau. Die GPU-Zeit ist eine separate Engine-Messung mit anderem Umfang als das Frame-Intervall. [Ergebnisse](../reports/DEVELOPMENT_REPORT.md)

## Zweite Korrekturrunde BASELINE-001

Das Nachweisarchiv enthält die aktuellen Prüfskripte. `start.gd` klickt die sichtbaren Schaltflächen und misst ab der Bestätigung zum Ersetzen, wenn ein Spielstand vorhanden ist. Es prüft die erste gerenderte Rückmeldung, das freigegebene Brett mit allen Figuren und einen tatsächlich angenommenen Klickzug. Jede Wiederholung startet einen eigenen Prozess und enthält einen echten Rückwechsel zu Stein. `abbruch.gd` prüft den Fokus und den nächsten Klick im ersten gerenderten Bild nach der Bereinigung. `wege-optionen.gd` prüft Fortsetzen, Revanche, vollständige Damenschlagsequenzen, die drei Darstellungsoptionen einzeln und die abgelehnte Datei.

```powershell
& $godotExe --path . --script "$baselineDir/start.gd" --resolution 1280x800 --audio-driver Dummy --disable-vsync --max-fps 60 -- winter
& $godotExe --path . --script "$baselineDir/start.gd" --resolution 1280x800 --audio-driver Dummy --max-fps 60 --rendering-method gl_compatibility -- clockwork
& $godotExe --path . --script "$baselineDir/abbruch.gd" --resolution 1280x800 --audio-driver Dummy --max-fps 60
& $godotExe --path . --script "$baselineDir/wege-optionen.gd" --resolution 1280x800 --audio-driver Dummy --max-fps 60
```

In einer Umgebung ohne Schreibzugriff auf den Standardprotokollordner kann `--log-file` auf eine beschreibbare Datei zeigen. Grafische Vergleichsläufe einzeln ausführen und Cache-Zustand, Renderer, VSync und Auflösung mitprotokollieren. Prozessstart, sichtbare Frame-Intervalle und Renderzeiten des Viewports sind getrennte Messgrößen. [Aktuelle Ergebnisse und Nachweise](../reports/DEVELOPMENT_REPORT.md)

## Physik und Effekte beim Partieaufbau

Die folgenden Prüfungen laufen mit Godot 4.7. Für isolierte Testspielstände ein eigenes Benutzerverzeichnis verwenden. Der grafische Benchmark benötigt ein sichtbares Fenster und misst Bildintervalle, Viewport-GPU-Zeit und Zeichenaufrufe getrennt.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --max-fps 120 --script res://tests/intro/review_physics_trajectory.gd
& $godotExe --headless --path . --audio-driver Dummy --max-fps 120 --script res://tests/intro/review_physics_effects.gd
& $godotExe --headless --path . --audio-driver Dummy --max-fps 120 --script res://tests/intro/review_physics_settings.gd
& $godotExe --headless --path . --audio-driver Dummy --max-fps 120 --script res://tests/intro/developer_physics_flow.gd
& $godotExe --headless --path . --audio-driver Dummy --max-fps 120 --script res://tests/intro/review_intro.gd -- --all-full
& $godotExe --path . --rendering-method gl_compatibility --resolution 1280x800 --audio-driver Dummy --script res://tests/performance/intro_physics_benchmark.gd -- --skin=clockwork
```

Die Trajektorienprüfung kontrolliert Fallzeit, Kontakt und Rückfedern. Die Effektprüfung prüft Grenzen, Kollisionen und Lichtoptionen. Der Integrationstest prüft Kamera, HUD, Uhrwerkanlauf und Überspringen. Für die Bildwirkung zusätzlich Forward+ und Compatibility im laufenden Spiel ansehen.

## Materialreaktionen in Filmszenen

Die folgenden Prüfungen decken Zeitverlauf, Klangspuren, Kontaktformen und räumliche Wiedergabe ab. Für die Audioprüfung genügt der Dummy-Treiber. Die Sichtprüfung benötigt ein grafisches Fenster, da der Dummy-Renderer Instanztransformationen nicht speichert.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/impact_timing_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/impact_audio_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/impact_flash_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/impact_spatial_seek_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_spatial_audio_test.gd
foreach ($renderer in @('forward_plus', 'gl_compatibility')) {
    & $godotExe --path . --rendering-method $renderer --audio-driver Dummy --script res://tests/cinematics/impact_presentation_test.gd
    & $godotExe --path . --rendering-method $renderer --audio-driver Dummy --script res://tests/cinematics/impact_integration_test.gd
}
& $godotExe --path . --rendering-method gl_compatibility --resolution 1280x800 --audio-driver Dummy --script res://tests/cinematics/review_action_render.gd -- --skin=clockwork --impact-samples --preview
& $godotExe --path . --rendering-method forward_plus --resolution 1280x800 --audio-driver Dummy --disable-vsync --script res://tests/cinematics/review_action_render.gd -- --all --preview --no-images
```

Die Grafikprüfung tastet die Kontaktposen ab. Die Bildaufnahmen liegen unter `.godot/action-review/impact-034/`. Für eine Hörprobe die Partie mit einem tatsächlichen Audiogerät starten und die Effektlautstärke sowie Kamerabewegung prüfen.

## Astral-Kamera und Umwandlungsvorbereitung

Die Kameraprüfung mit einem grafischen Renderer ausführen, damit die Instanztransformationen verfügbar sind. Der Vorbereitungstest prüft zusätzlich den gestaffelten Ablauf und den Abbruch ohne Grafik. Beide Renderverfahren eignen sich für die Sicht- und Ladeprüfung.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/promotion_preparation_fix037.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/promotion_turn_fix037.gd
foreach ($renderer in @('forward_plus', 'gl_compatibility')) {
    & $godotExe --path . --rendering-method $renderer --resolution 1280x800 --audio-driver Dummy --script res://tests/cinematics/astral_camera_fix037.gd
    & $godotExe --path . --rendering-method $renderer --resolution 1280x800 --audio-driver Dummy --script res://tests/cinematics/promotion_turn_fix037.gd
    & $godotExe --path . --rendering-method $renderer --resolution 1280x800 --audio-driver Dummy --script res://tests/cinematics/promotion_latency_fix037.gd -- --select-ms=600 --dialog-ms=0
}
```

Für die Ladezeit Auswahlzeit, Wartezeit nach der Wahl und längstes Bildintervall getrennt betrachten. Treibercaches beeinflussen den ersten Lauf. Die unabhängigen Prüfprogramme und Messungen stehen unter [FIX-037](../reports/evidence/FIX-037-qa/).

## Filmszenen CIN-038

Die Zeitprüfung deckt alle zehn Welten und fünf Ereignisse ab. Die Lebenszyklusprüfung wiederholt alle Räume und vergleicht Knoten, verwaiste Knoten und Ressourcen nach der Freigabe. Die Exportprüfung lädt auch die dynamisch ausgewählten Klangspuren und Uhrwerk-Hallflächen.

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_timeline_worlds_cin038.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_lifetime_cin038.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_export_resources.gd
& $godotExe --path . --rendering-method forward_plus --audio-driver Dummy --script res://tests/cinematics/film_cold_stages_cin038.gd
```

Für einen exportierten Web-Ordner kann ein lokaler Browserstart mit Node 24 und einem installierten Chromium-Browser geprüft werden. Der Test startet einen Server ausschließlich auf der lokalen Schnittstelle. `--play-flow` öffnet zusätzlich die Weltauswahl und eine Uhrwerk-Partie. Die erzeugten Bilder dienen der Sichtprüfung. Die Bildschirmkoordinaten setzen die Standardfenstergröße voraus.

```powershell
node tests/exports/web_smoke_cin038.mjs .godot/cin-038-exports/web 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe' .godot/cin-038-exports/web-smoke.png --play-flow
```

Die [CIN-038-Prüfbelege](../reports/DEVELOPMENT_REPORT.md) enthalten die ausgeführten Exporte und die Grenzen der lokalen Messungen.
