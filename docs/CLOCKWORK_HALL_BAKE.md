# Uhrwerk-Hallflächen

Die unveränderlichen Hallflächen werden als 16 `ArrayMesh`-Ressourcen geladen. Materialzuordnung, bewegliche Gruppen und deren Animationen entstehen weiterhin im Uhrwerk-Code. Die Ressourcen tragen Versions-, Gruppen- und Finish-Metadaten. Bei fehlenden, unpassenden oder unvollständigen Ressourcen entsteht die gesamte Halle aus der ursprünglichen Geometrie. Ein nicht passendes Gruppenlayout löst ebenfalls den vollständigen Neuaufbau aus.

## Erzeugen und prüfen

Nach Änderungen an der Hallgeometrie `HALL_BAKE_VERSION` erhöhen und gegebenenfalls `HALL_BAKE_LAYOUT` in `cinematics/world_clockwork.gd` anpassen. Dann aus dem Projektverzeichnis ausführen

```powershell
& $godotExe --headless --path . --audio-driver Dummy --script res://tools/bake_clockwork_hall.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/clockwork_hall_bake_cin038_test.gd
& $godotExe --headless --path . --audio-driver Dummy --script res://tests/cinematics/film_export_resources.gd
```

Der Baker schreibt nach `cinematics/baked/clockwork_hall` und meldet das tatsächliche Layout. Bei einer Layoutänderung müssen die Konstante und die erzeugten Dateien gemeinsam aktualisiert werden. Der Vergleich prüft Geometrie, Material und Schatten in 50 Posen sowie fehlende, unvollständige, inkompatible und veraltete Ressourcen. Die Exportvorgaben enthalten alle Ressourcen. Die Exportprüfung lädt auch die 16 dynamischen Mesh-Pfade.

## Messung und Grenzen

`tests/cinematics/film_cold_stages_cin038.gd` misst Ressourcen, Instanziierung, Szenenaufbau und Render-Aufwärmung getrennt. Mit `-- --runs=2` werden zwei Durchläufe im selben Prozess ausgeführt. Die Renderzeiten enthalten Frame-Pacing und Synchronisation. Die optionalen globalen Pipeline-Zähler können durch andere Viewports beeinflusst werden. Die GPU-Zeit ist verzögert verfügbar.

Auf RTX 4060 mit Forward+ und 1280 × 800 dauerte der integrierte Uhrwerk-Aufbau in zwei Durchläufen 458 bzw. 229 ms. Der Warmup dauerte 228 bzw. 23 ms. Der Treibercache war bei dieser Nachprüfung bereits verwendet worden. Ein vollständig kalter Treiber kann weiterhin mehrere Sekunden für die erste Pipeline-Initialisierung benötigen. Der Bake reduziert den Aufbau der Hallgeometrie und ersetzt keine Shader-Kompilierung.
