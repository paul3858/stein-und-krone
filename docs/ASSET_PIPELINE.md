# Asset-Pipeline · Stein & Krone

## Übergabe

Der Asset Creator erstellt zugewiesene Modelle. Der Technical Artist integriert sie in Materialien, Szenen und Effekte. Der Entwickler hält Regelkern und Spielzustand getrennt.

## Blender-Python und GLB

Der lokale Ablauf erzeugt ein editierbares Kalibrierungsmodell mit zwei PBR-Materialien, eine `.blend`-Quelle, einen GLB-Export und einen JSON-Bericht. [Blender-Skript](../tools/blender_asset_pipeline.py) · [Godot-Importprüfung](../tools/validate_glb.gd)

Beispiel für PowerShell im Projektordner. Für jeden Lauf einen neuen Ausgabeordner wählen. Die Skripte überschreiben bestehende Ausgaben nicht.

```powershell
$blender = 'C:\Program Files\Blender Foundation\Blender 4.5\blender.exe'
$godot = 'C:\Users\<Benutzer>\Downloads\Godot_v4.7.1-stable_win64.exe (1)\Godot_v4.7.1-stable_win64_console.exe'
$output = Join-Path (Get-Location) ('.godot/asset-check-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
& $blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python tools/blender_asset_pipeline.py -- --output-dir $output
if ($LASTEXITCODE -ne 0) { throw 'Blender-Export fehlgeschlagen' }
& $godot --headless --path . --script res://tools/validate_glb.gd -- --file (Join-Path $output 'asset.glb')
if ($LASTEXITCODE -ne 0) { throw 'Godot-Importprüfung fehlgeschlagen' }
```

Für eine vorhandene lokale Blender-Datei kann nach `--` zusätzlich `--source-blend <Datei.blend>` angegeben werden. Das Skript exportiert Meshes und ihre Eltern. Prüfe bei komplexen Quellen Auswahl, Texturpfade, Modifier, Maße und Pivot im Ergebnis. Die Importprüfung verlangt Flächen mit Normalen, UVs und Materialien und meldet Geometrieumfang sowie Grenzen. Sie prüft keine Bildqualität.

Der Testinhalt bleibt im gewählten Ausgabeordner und wird nicht automatisch in die Partie eingebunden. Für produktive Assets mit dem Technical Artist Zielpfad, Budget, Quellen und Lizenz abstimmen. [Godot-Visual-Workflow](GODOT_VISUAL_WORKFLOW.md) · [Werkzeugstatus](3D_TOOL_STATUS.md)

## Ablauf

1. Stil, Maßstab, Ausrichtung, Ursprung, Materialbedarf und erwartete Laufzeitkosten mit dem Technical Artist abstimmen.
2. Vorhandene prozedurale Geometrie in den Stage- und Arena-Skripten prüfen. Für externe Modellierung ist lokal Blender 4.5.2 verfügbar. Bei Bedarf editierbare Quellen und einen kompatiblen glTF- oder GLB-Export bewahren.
3. Normalen, UVs bei texturierten Modellen, Materialzuordnung, Polygonzahl und Import in Godot 4.7.1 prüfen. Bewegliche Teile und lokale Shaderkoordinaten erhalten.
4. Figuren aus der Spielkamera und in Nahaufnahmen beider Seiten prüfen. Bodenmodelle außerhalb der Spielfläche halten. Bei Änderungen an Geometrie Zeichenaufrufe und Bildzeiten messen.
5. Betroffene Menüportraits und Clips mit [bake_menu_examples.gd](../tools/bake_menu_examples.gd) neu erzeugen, wenn sich die sichtbare Darstellung ändert. Ereignisse und reduzierte Bewegung im Spiel prüfen.

Für externe Ressourcen Herkunft, Lizenz und Nutzungsbedingungen dokumentieren. Projektdateien und kostenpflichtige Generierungen brauchen vor einer Übermittlung die Freigabe der Projektleitung.
