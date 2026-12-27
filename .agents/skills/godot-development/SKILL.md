---
name: godot-development
description: Implementiere und prüfe Gameplay und Godot-Integration für Stein & Krone.
---

# godot-development

Zuständig ist Entwickler.

+- Prüfe project.godot und docs/ARCHITECTURE.md. Lokal verifiziert ist Godot 4.7.1. Verfolge Eingaben von game.gd bis zum Regelkern chess_rules.gd.
- Halte Spielzustand und Darstellung getrennt. Prüfe nach Änderungen legale Züge, Eingabesperren, Speicherwiederaufnahme und Szenenwechsel. Nutze Godot headless mit getrennten Testspielständen und die Anleitungen in docs/TESTING.md.
- Achte auf Zugverarbeitung vor Animationen, Wiederherstellung nach Abbruch und Ressourcenfreigabe. Prüfe visuelle Änderungen im laufenden Editor oder kennzeichne fehlende Sichtprüfung.
