---
name: agent-orchestration
description: Koordiniere Rollen, Übergaben und Abnahmen für Stein & Krone.
---

# agent-orchestration

Zuständig ist Manager.

- Lies AGENTS.md und agents/MANAGER.md. Verwende Codex-Subagenten für voneinander unabhängige Bereiche. Prüfe Rollenverfügbarkeit im Client, bevor du Arbeit zuweist.
- Definiere Aufgaben-ID, Git-Stand, Dateizuständigkeit, Schnittstellen und messbare Kriterien. Route Konzepte an game_designer, UI an ui_designer, Assets an asset_creator, Integration an technical_artist, Gameplay an entwickler und unabhängige Prüfung an pruefer.
- Sammle tatsächliche Testbelege, löse bestätigte Befunde und dokumentiere Status in reports/. Ohne Commit den lokalen Stand angeben. Vermeide parallele Änderungen derselben Datei und unbelegte Freigaben.
