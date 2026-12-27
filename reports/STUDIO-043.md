# 3D-Werkzeuge · STUDIO-043

- Status **Abgeschlossen**, unabhängig geprüft
- Git-Stand **master ohne ersten Commit**, Arbeitsdateien unversioniert
- Umfang **Werkzeuge, Rollen, Skills und Dokumentation**. Keine Spielmechanik geändert.

## Ergebnis

- [Blender-Pipeline](../tools/blender_asset_pipeline.py) erzeugt editierbare Quellen, GLB und JSON-Bericht. [Godot-Prüfer](../tools/validate_glb.gd) prüft Import, Geometrie, Normalen, UVs und Materialien.
- [Asset-Ablauf](../docs/ASSET_PIPELINE.md) enthält Aufrufbeispiele. [Godot-Visual-Workflow](../docs/GODOT_VISUAL_WORKFLOW.md) beschreibt Materialien, Licht, Shader, Szenen und Sichtprüfung.
- Rollen und zwei bestehende Skills verweisen auf die neuen Abläufe. Vier geschützte Dateien wurden vor der Änderung unter [Backups](backups/STUDIO-043/) gesichert.
- [Werkzeugstatus](../docs/3D_TOOL_STATUS.md) dokumentiert lokale Programme und Plugin-Grenzen. Material Maker wurde als optionale Möglichkeit geprüft und lokal nicht gefunden.

## Prüfungen

- Blender 4.5.2 exportierte ein Kalibrierungsmodell. Godot 4.7.1 importierte drei Meshes mit 1.268 Vertices und ohne fehlende Normalen, UVs oder Materialien.
- Überschreibschutz und unveränderter GLB-Hash bei erneutem Aufruf bestätigt. Leerer Materialplatz einer Quelldatei wird im JSON-Bericht erfasst.
- Codex erkannte 18 Projekt-Skills ohne Fehler. Rollen und Modellkonfiguration blieben erhalten.
- Der Prüfer bestätigte die Einrichtung. Ein kleiner Befund zu leeren Materialplätzen wurde korrigiert und gezielt nachgeprüft.

## Grenzen

Die GLB-Prüfung ist eine technische Importprüfung. Eine gerenderte Qualitätsabnahme produktiver Modelle und Messungen auf Zielhardware erfolgen beim jeweiligen Asset-Auftrag. Es wurden keine kostenpflichtigen Dienste oder externen Generierungen verwendet.
