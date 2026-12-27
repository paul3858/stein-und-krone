---
name: chess-engine
description: Bearbeite die maßgebliche Schachlogik und Zugerzeugung.
---

# chess-engine

Zuständig ist Entwickler.

+- Lies chess_rules.gd und die Aufrufer in game.gd. Prüfe Kandidaten in _candidate_moves und die Königssicherheit in legal_moves_at. play() erwartet einen geprüften Zug, play_notation() prüft Eingaben.
- Erhalte Rochaderechte, legales En passant, Umwandlungswahl und position_key für Wiederholungen. Prüfe automatische und beanspruchbare Remisfälle sowie die dokumentierten Grenzen der Matt-Suche.
- Nutze Godot headless mit FEN-Referenzstellungen und docs/TESTING.md. Typische Fehlerquellen sind gefesselte Figuren, angegriffene Rochadefelder und ein unzulässig nutzbares En-passant-Feld.
