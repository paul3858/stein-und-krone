# PERF-041 – Filmstart und Startpausen

## Befund

Der teure Teil des ersten Filmstarts liegt auf Compatibility überwiegend in
der ersten Darstellung der Aufwärmposen. In getrennten Prozessen auf einer
RTX 4060 mit Godot 4.7.1, 1280 × 800 und MSAA 4× ergab der bestehende
Vorbereitungsdienst diese Werte. Die Lade- und Treibercaches waren aktiv.

| Welt | Erste Vorbereitung | Längster Aufwärmframe | Wiederholung |
| --- | ---: | ---: | ---: |
| Stein | 8.588 ms | 3.922 ms | 111 ms |
| Wald | 4.848 ms | 3.551 ms | 158 ms |
| Uhrwerk | 2.613 ms | 2.398 ms | 92 ms |

Jede Welt lief in einem eigenen Prozess, die Wiederholung im selben Prozess.
Die Godot-Benutzerdaten lagen unter `.godot/perf041`. Der Cache des Grafiktreibers
blieb gemeinsam und wurde nicht geleert. Die Erstwerte sind deshalb keine
garantierten Kaltstartzeiten eines frisch installierten Rechners. Die
Aufwärmframes messen die Wartezeit bis `frame_post_draw` und enthalten auch
Synchronisation und Frame-Pacing.

## Geprüfte Alternative

`tests/cinematics/film_warmup_groups_perf041.gd` vergleicht vier vollständige
Posen mit einer Aufteilung der Geometrie in vier Materialgruppen. Die Gruppen
werden nur im Versuch über die Layer-Masken ausgeblendet und anschließend
wiederhergestellt. Die fertigen Bilder und Produktionsressourcen werden nicht
verändert. Der Versuch baut die Szene direkt auf und misst den Aufwärmteil.

| Versuch | Gesamt | Längster Frame |
| --- | ---: | ---: |
| Stein, vollständig, erster Versuch | 8.966 ms | 4.006 ms |
| Stein, gruppiert, danach | 359 ms | 95 ms |
| Wald, gruppiert, zuerst | 4.891 ms | 1.780 ms |
| Wald, vollständig, danach | 430 ms | 250 ms |
| Uhrwerk, gruppiert, zuerst | 8.302 ms | 2.376 ms |
| Uhrwerk, vollständig, danach | 330 ms | 182 ms |
| Stein, gruppiert, später | 2.602 ms | 1.409 ms |
| Stein, vollständig, später | 293 ms | 140 ms |

Die Reihenfolge beeinflusste die Ergebnisse stark. Materialgruppen und
Shader-Varianten sind im Versuch nur näherungsweise zugeordnet. Ein Vergleich
mit identischem kaltem Treibercache war nicht möglich. Die zusätzliche Zahl
an Renderframes und die fehlende belastbare Verbesserung sprechen gegen die
Übernahme des Versuchs. Die vier vorhandenen Aufwärmposen, die Bildqualität
und der Ladehinweis bleiben erhalten.

## Wiederholung

Der bestehende Dienst lässt sich mit
`tests/cinematics/film_reflection_profile_perf040.gd` messen. Der Versuch
akzeptiert die Argumente `--skin=stone` und `--mode=full` oder `--mode=groups`
nach `--`. Für jeden Prozess getrennte `APPDATA`- und `LOCALAPPDATA`-Pfade
verwenden. Bei Vergleichen die Reihenfolge wechseln und den Zustand des
Treibercaches mitprotokollieren.

## Gemeinsame Oberflächen-Shader

Wald und Koralle erzeugten für drei Oberflächen jeweils drei Shader mit
identischem Quelltext. Nun besitzt jeder Raum für diese Oberflächen einen
Shader. Farben und Modus bleiben in den einzelnen Shader-Materialien.
Der Cache endet mit der Lebensdauer des Raums.

`tests/cinematics/film_surface_shader_perf041.gd` vergleicht die bisherige
Erzeugung mit der gemeinsamen Ressource. Vier wechselnd angeordnete Runden
mit je 30 Räumen ergaben auf der RTX 4060 folgende CPU-Zeiten.

| Oberfläche | Bisher | Gemeinsam |
| --- | ---: | ---: |
| Wald | 52,6–69,8 ms | 18,2–24,8 ms |
| Koralle | 49,1–61,0 ms | 17,4–19,3 ms |

Diese Messung umfasst nur die Erzeugung der Oberflächen. Bei der vollständigen
Raumkonfiguration mit drei Räumen je Runde war nach dem ersten Durchlauf
kein stabiler Gesamtzeitgewinn nachweisbar. Die Einsparung pro Raum liegt
bei der Oberflächenerzeugung ungefähr bei 1–1,5 ms und zwei Shader-Ressourcen.
Eine Verbesserung der mehrsekündigen Kaltstartpausen ist damit nicht belegt.

Der grafische Vergleich auf Compatibility prüfte vier Posen pro Welt bei
640 × 400 und MSAA 4×. Je Bild wichen 1–16 von 256.000 Pixeln um mehr als
zwei Kanalstufen ab. Alle acht Bildpaare lagen unter der Testgrenze von 0,1 %.
Der Test prüft außerdem die gemeinsame Shader-Identität und getrennte
Materialparameter. Mit `-- --scene-only` misst er zusätzlich die vollständige
CPU-Konfiguration ohne Bildvergleich. Die Rohwerte sind in
`.godot/perf041/shader-compare.log` und `.godot/perf041/shader-scene.log` lokal
abgelegt. Kopien der Messprotokolle stehen unter
`reports/evidence/PLAY-041/`.
