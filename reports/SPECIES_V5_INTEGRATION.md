# Filmfiguren V5

Aufgabe SPECIES-V5 · Status integriert · Git-Stand siehe lokalen Arbeitsbaum.

## Umsetzung

60 Filmformen für zehn Welten wurden mit fünf Subagenten neu aufgebaut.
Die editierbaren Quellen und Vorschaubilder liegen unter
[art_review/species_v5](../art_review/species_v5/README.md). Die 60 GLBs
ersetzen die bisherigen Filmformen in `cinematics/species_models`.
Die Brettmodelle und Schachregeln bleiben unverändert.

Die Gelenkgruppen erhalten welt- und rollenabhängige Bewegungen. Die
Kamera berücksichtigt den größeren Bewegungsraum. Bei Stein wird die
zusätzliche Faust für nicht humanoide Angreifer ausgeblendet, damit deren
Körper sichtbar bleibt. Die bisherigen GLBs wurden vor dem Austausch
lokal unter `.godot/species-v4-backup` gesichert.

## Prüfung

- Blender 4.5.2 hat alle 60 Formen erzeugt und als GLB exportiert.
- Godot 4.7.1 hat 120 Figuren-Seiten-Fälle, 422 Meshes und
  302 bewegliche Gelenke einschließlich Rücksprung geprüft.
- 1.350 Kameraproben über zehn Welten bestanden nach Anpassung des
  Kamerabereichs.
- Identität, Vorbereitung, Filmablauf, Schachregression, reduzierte
  Bewegung, Schwertvarianten und Laufzeitqualität bestanden.
- Zehn Filmszenen wurden mit Compatibility gerendert und stichprobenartig
  angesehen. Der Grafiklauf meldete verweigertes Shader-Cache-Schreiben
  und Ressourcen beim Beenden des Testprozesses. Die Bilder wurden erstellt.

Die visuelle Prüfung deckt keine vollständige Wiedergabe aller
Aktionsvarianten ab. Die endgültige Beurteilung der Gestaltung bleibt
bei der Projektleitung.
