---
name: game-ui-ux
description: Gestalte und prüfe Menüs, HUD und Eingabeführung des Godot-Schachspiels Stein & Krone.
---

# Game UI und UX

Der UI Designer verantwortet zugewiesene Control-Oberflächen und visuelle Zustände. Der Entwickler verantwortet die Anbindung an Spielzustand und Eingabelogik.

- Lies docs/ART_DIRECTION.md und untersuche menu_front.gd sowie art_ui.gd. Die Spielwelt-Auswahl zeigt vollständige Namen, Szenenvorschauen und einen sichtbaren Auswahlstatus.
- Lege Hierarchie und Fokusführung für Maus, Tastatur und Touch fest. Der Fokus darf bei Dialogen, Fortsetzen und Rückkehr ins Spiel nicht verloren gehen.
- Prüfe 360 × 540, 390 × 720, 640 × 480, 800 × 600 und 1280 × 800. Ermittle Spalten anhand tatsächlicher Schriftbreite und kontrolliere Scrollen und Aktionsgrenzen.
- Prüfe reduzierte Bewegung und lesbare Rückmeldungen. Halte das Brett während einer Partie frei und wichtige Informationen sichtbar.
- Verifiziere die UI im laufenden Godot und mit gezielten Eingabetests. Isoliere Spielstände und Einstellungen bei automatisierten Tests.
- Bekannte Fehlerquellen sind abgeschnittene Skin-Namen bei mittleren Fensterbreiten und Fokusverlust nach Dialogen. Prüfe diese Pfade mit den genannten Größen erneut.
