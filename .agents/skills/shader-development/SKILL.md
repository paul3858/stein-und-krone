---
name: shader-development
description: Entwickle und prüfe Godot-Shader für Materialien, Boden und Effekte in Stein & Krone.
---

# Shader-Entwicklung

Der Technical Artist verantwortet Shader und Materialdarstellung. Lies docs/ART_DIRECTION.md und die betroffenen Material-Erzeuger, bevor du Shaderparameter änderst.

- Suche die Verbraucher der .gdshader- und .gdshaderinc-Dateien. theme_surface.gdshader und theme_close_floor.gdshader gehören zu den neueren Themen, arena_surface.gdshaderinc wird von Arenamaterialien genutzt.
- Prüfe, ob VERTEX und MODEL_MATRIX lokale Koordinaten voraussetzen. piece_mesh_batches.gd fasst Shader-Meshes nur bei lokaler Identitätstransformation zusammen.
- Behalte die Parameter der Aufrufer und die Abstufung für reduzierte Lichteffekte bei. Prüfe Glanz, Schatten, Transparenz und Lesbarkeit bei Bewegung.
- Lade die betroffenen Szenen in Godot 4.7.1 und vergleiche gerenderte Ansichten in Forward+ und bei relevanten Unterschieden in Compatibility. Ein erfolgreicher Headless-Start bestätigt keine Shaderoptik.
- Achte auf flächig überstrahlende Splitter, Z-Fighting und Parameter, die nur in einem Renderer funktionieren. Dokumentiere beobachtete Unterschiede.
