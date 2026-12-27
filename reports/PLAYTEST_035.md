# Spieltest · PLAYTEST-035

- Status **Prüfung abgeschlossen, zwei Befunde zur Freigabe**
- Git-Stand **master ohne ersten Commit**, Arbeitsdateien unversioniert
- Godot 4.7.1 unter Windows, RTX 4060, 1280 × 800
- Umfang Besondere Szenen in zehn Welten, Eingabe, Pause, Bildzeiten und Klang
- Es wurde kein produktiver Spielcode geändert.

## Prüfungen

- Die unabhängige Prüfung bestand acht vorhandene Tests und einen zusätzlichen Pausentest. Darunter waren Integration, Figurenidentität, räumlicher Klang, Kontaktlicht, Vorbereitung, Wiederverwendung, Überspringen und reduzierte Bewegung.
- 50 Welt-Ereignis-Kombinationen liefen im echten Spiel mit Forward+ und nochmals mit Compatibility. Alle 100 Durchläufe endeten ohne gemeldete Godot-Fehler oder Skriptwarnungen.
- Bei ausgeschaltetem VSync und ohne Bildratenlimit lag das 95. Perzentil der Bildzeiten je Fall bei Forward+ zwischen 7,07 und 11,09 ms, bei Compatibility zwischen 3,54 und 16,43 ms. Die Mediane über die Fälle lagen bei 8,5 und 4,64 ms. Die Stichproben umfassen die vorbereitete Darstellung. Einzelne Start- und Vorbereitungsspitzen fallen deutlich höher aus.
- Die Vorschau benötigte in diesem Versuch bei Forward+ zwischen 334 und 5857 ms und bei Compatibility zwischen 234 und 7038 ms. Kalte Erststarts und Treibercaches beeinflussen diese Werte. Die Messung gilt für diesen Rechner und liefert keine reine GPU-Zeit.

## Befunde

### P2 · Kamera kann innerhalb eines Bildes die Seite wechseln

Eine Abtastung mit 401 Positionen pro Szene fand in 19 von 50 Fällen mindestens einen Positionsschritt über zwei Welteinheiten. In elf Fällen lag ein Schritt über fünf, in fünf Fällen über zehn Einheiten. Diese Grenzwerte dienen der Fehlersuche. Nicht jeder auffällige Schritt ist zwangsläufig im Bild störend.

Im laufenden Spiel mit 60 FPS wurde der Sprung bestätigt. Beim Uhrwerk-Turmschlag e4–d5 betrug der größte Schritt 20,25 Einheiten, beim Wald-Damenschlag f4–d5 11,69 und bei der Uhrwerk-Umwandlung a7–a8 10,76. Bei der untersuchten Uhrwerk-Szene fließt ein teilweise versenktes Bauteil noch stark in die Bildanpassung ein. Die anschließende Kamerakorrektur wechselt abrupt die Seite. Eine frühere Prüfung der Kontaktpose erfasst diese Übergänge nicht. Bei einer Bildprobe verdeckt zudem ein großes Vordergrund-Zahnrad einen erheblichen Teil der Aktion.

### P2 · Unterverwandlung kann die Vorbereitung erneut auslösen

Bei der Uhrwerk-Umwandlung wurde zunächst die Dame vorbereitet. Bei Wahl von Turm, Läufer oder Springer passte der Vorschauschlüssel nicht zur gewählten Figur. Die Szene wurde erneut vorbereitet. Im fokussierten Versuch wartete Forward+ dabei ungefähr 683–709 ms, Compatibility 121–166 ms. Die Damenwahl war bereits vorbereitet. Die Werte hängen vom Cache und vom Rechner ab.

## Klang

Eine Messung am Audiobus bestätigte die Links-Rechts-Verschiebung räumlicher Treffer. Die getrennte räumliche Spur lag in den untersuchten ersten 0,6 Sekunden vor der Wiedergabemischung je nach Szene etwa 13–24 dB unter der Stereo-Filmspur. Das kann die räumliche Wirkung subtil machen. Eine subjektive Hörprüfung mit Lautsprechern oder Kopfhörern war in dieser Umgebung nicht möglich. Klangqualität und tatsächliche Verständlichkeit bleiben deshalb offen.

## Belege und Wiederholung

Die [Messdatei](evidence/PLAYTEST-035/kamera_sweep.csv) enthält alle 50 Kamerafälle. Die Bildproben zeigen die [Uhrwerk-Umwandlung mit Verdeckung](evidence/PLAYTEST-035/uhrwerk-umwandlung-verdeckung.png), einen [Ausschnitt](evidence/PLAYTEST-035/uhrwerk-umwandlung-ausschnitt.png) und den [Wald-Damenschlag](evidence/PLAYTEST-035/wald-damenschlag.png).

Die Diagnoseprogramme liegen in [evidence/PLAYTEST-035](evidence/PLAYTEST-035/). Beispielaufrufe mit einem lokalen Godot-Konsolenprogramm

```powershell
& $godot --path . --rendering-method gl_compatibility --resolution 1280x800 --audio-driver Dummy --script res://reports/evidence/PLAYTEST-035/kamera_sweep.gd -- --all --event=promotion --preview --no-images
& $godot --path . --rendering-method gl_compatibility --resolution 1280x800 --audio-driver Dummy --script res://reports/evidence/PLAYTEST-035/kamera_ursache.gd -- --skin=clockwork --event=capture_rook --preview --no-images
& $godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://reports/evidence/PLAYTEST-035/umwandlungs_cache.gd
& $godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://reports/evidence/PLAYTEST-035/live_wiedergabe.gd
& $godot --headless --path . --audio-driver Dummy --script res://reports/evidence/PLAYTEST-035/klangmessung.gd
```

Für getrennte lokale Einstellungen kann vor dem Aufruf ein eigener `APPDATA`- und `LOCALAPPDATA`-Ordner verwendet werden. Die Diagnoseprogramme für Auswahl und Live-Wiedergabe verwenden eigene Spielstandsdateien unter `.godot`.

## Empfohlene Korrektur nach Freigabe

Die Kamera über den gesamten Verlauf auf kontinuierliche Bewegung und freie Sicht prüfen. Verdeckte oder versenkte Bauteile bei der Bildanpassung passend gewichten. Bei der Umwandlung die gewählte Variante vorbereiten oder eine sichere Wiederverwendung ermöglichen. Beide Änderungen anschließend in den betroffenen Szenen und Renderpfaden erneut prüfen.
