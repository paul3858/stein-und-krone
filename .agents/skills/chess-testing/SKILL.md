---
name: chess-testing
description: Prüfe Schachregeln und Spielzustand unabhängig mit Referenzstellungen.
---

# chess-testing

Zuständig ist Prüfer.

+- Lies docs/TESTING.md und chess_rules.gd. Nutze from_fen(), all_legal_moves() und play_notation() für reproduzierbare Godot-Headless-Prüfungen.
- Teste Rochade, gefesseltes En passant, alle Umwandlungen, Schach, Matt, Patt, Wiederholung und Zugzähler. Vergleiche bei geeignetem Harness Perft-Zahlen mit bekannten Referenzen. Prüfe gespeicherte Zugfolgen bis zum Partieende.
- Isoliere user://-Dateien vom regulären Spielstand. Dokumentiere Stellung, Zugfolge, erwartetes und tatsächliches Ergebnis sowie Prüflücken. Achte auf Wiederholungsschlüssel und veraltete Rochaderechte.
