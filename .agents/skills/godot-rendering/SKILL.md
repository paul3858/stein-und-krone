---
name: godot-rendering
description: Prüfe und gestalte die Godot-3D-Darstellung von Stein & Krone, insbesondere Figuren, Arenen, Licht und visuelle Effekte.
---

# Godot-Rendering

Zuständig ist der Technical Artist. Lies AGENTS.md und docs/ART_DIRECTION.md. Godot 4.7.1 ist der lokal geprüfte Editorstand. Forward+ ist der Desktop-Pfad, Compatibility ist für Web und Mobil konfiguriert.

- Ermittle die betroffenen Ressourcen und deren Aufrufer. chess_stage.gd baut Brett und Figuren, die Skin- und Arena-Skripte ergänzen Materialien, Räume und Ereignisse. Halte Darstellung und Regelkern getrennt.
- Prüfe sechs Figurensilhouetten, beide Seiten und Brettmarkierungen aus der normalen Kamera sowie bei Schlag, Umwandlung und Matt. Kontrolliere Licht- und Bewegungseinstellungen einzeln.
- Nutze den lokalen Godot-Editor für gerenderte Ansichten. Headless eignet sich für Lade- und Zustandsprüfungen, liefert aber keinen Bildnachweis. Prüfe bei Renderpfad-Änderungen auch Compatibility.
- Achte bei Änderungen an Geometrie auf piece_mesh_batches.gd, lokale Shaderkoordinaten, Schatten und animierte Pivots. Verborgene Quellknoten werden bei der Umwandlung vorübergehend sichtbar.
- Vergleiche bei Mehrkosten dieselbe Szene vor und nach der Änderung. Halte Auflösung, Renderer und Frame-Limit fest. Vermerke fehlende Hardware- oder Sichtprüfung.
- Nutze für Material-, Licht-, Shader- und Szenenarbeit docs/GODOT_VISUAL_WORKFLOW.md und prüfe GLB-Übergaben mit tools/validate_glb.gd.
