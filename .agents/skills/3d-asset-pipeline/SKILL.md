---
name: 3d-asset-pipeline
description: Erstelle und prüfe 3D-Ressourcen für Schachfiguren und Arenen von Stein & Krone.
---

# 3D-Asset-Pipeline

Der Asset Creator erstellt zugewiesene Modelle und Ressourcen. Der Technical Artist übernimmt die Integration in Godot. Lies docs/ART_DIRECTION.md und stimme Maße, Ursprung und Materialbedarf vorab ab.

- Prüfe vorhandene prozedurale Geometrie in chess_stage.gd, theme_stage.gd und den Arena-Skripten. Erhalte Figurenprofile, Pivot-Pfade und Ausrichtung.
- Nutze lokal Blender 4.5, wenn Modellierung nötig ist. Für Austausch bevorzuge glTF oder GLB und bewahre editierbare Quelldateien. Prüfe Normalen, UVs, Maßstab, Polygonzahl und Materialien nach dem Import.
- Halte Bodendetails außerhalb der Spielfläche und Kamerabahn. Prüfe Silhouetten aus der Startkamera und in Nahaufnahmen beider Spielerfarben.
- Nutze wiederverwendbare Materialien und prüfe Zeichenaufrufe. Batches dürfen bewegliche Teile und lokale Shaderkoordinaten nicht verändern.
- Dokumentiere Herkunft und Lizenz externer Ressourcen. Übermittle keine Projektdateien an externe Generatoren und starte keine kostenpflichtige Generierung ohne Freigabe.
- Bei sichtbaren Änderungen prüfe Ereignisse und aktualisiere betroffene Menüvorschauen mit tools/bake_menu_examples.gd. Prüfe auch reduzierte Bewegung.
- Nutze für lokale Blender-Python-Exporte tools/blender_asset_pipeline.py und tools/validate_glb.gd gemäß docs/ASSET_PIPELINE.md. Bewahre .blend, GLB und Prüfbericht.
