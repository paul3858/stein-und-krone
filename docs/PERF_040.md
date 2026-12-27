# PERF-040 – Filmvorbereitung

## Messung

Godot 4.7.1, Windows, Compatibility, 1280 × 800, MSAA 4×. Der Test
`tests/cinematics/film_reflection_profile_perf040.gd` verwendet dieselbe
Brett-Fabrik wie das Spiel und alle vier Warmup-Posen. Jede Welt wurde in
einem frischen Prozess gemessen, jeweils mit einer zweiten Vorbereitung
im selben Prozess. Die Messung vor und nach der Änderung verwendet denselben
Test. Treiber- und Shader-Caches können die Startzeiten stark beeinflussen.

| Welt | Erster Start vorher | Erster Start nachher | Zweiter Start vorher | Zweiter Start nachher |
| --- | ---: | ---: | ---: | ---: |
| Stein | 841 ms | 938 ms | 121 ms | 151 ms |
| Uhrwerk | 2553 ms | 570 ms | 79 ms | 93 ms |
| Wald | 4452 ms | 773 ms | 154 ms | 160 ms |

Die Startwerte streuen erheblich. Die Vorladung verlagert das Laden der
jeweiligen Reflexionskarte in die Ressourcenphase. Sie verkürzt die gesamte
Vorbereitung in diesen Einzelmessungen nicht zuverlässig. Die Warmups bleiben
unverändert, da die erste Darstellung den größten Zeitanteil ausmachen kann.
Bei reduzierter Beleuchtung wird die Karte nicht angefordert. Die vorbereitete
Viewport hält geladene Ressourcen bis zur Freigabe. Der vorhandene Himmel-Cache
in `world_base.gd` kann die Reflexionskarte darüber hinaus im Prozess halten.
Der Web-Pfad lädt ohne Hintergrundthread schrittweise über den vorhandenen Fallback.

`tests/cinematics/film_reflection_prefetch_test_perf040.gd` prüft Web-Fallback,
reduzierte Beleuchtung, Abbruch und Ressourcenbesitz. Für eine saubere
Rendering-Prüfung mit einem aktiven Renderer ausführen. Godots Dummy-Renderer
meldet beim Erzeugen der Meshes RID-Fehler, obwohl die Besitzprüfungen bestehen.
Die optionale Geometrieanalyse in
`tests/cinematics/film_stone_geometry_profile_perf040.gd` misst zusätzlich
Monolithen und Relief. Der dritte Stein-Monolith blieb außerhalb der
Umwandlung unsichtbar und benötigte vor der Änderung etwa 3–4 ms CPU samt
Relief. Jetzt entstehen bei diesen Ereignissen nur zwei vollständige Rigs.
Die Umwandlung erzeugt weiterhin drei. Die gesamte Configure-Zeit schwankte
zwischen den Testläufen und belegt keinen entsprechenden Gesamtzeitgewinn.
`tests/cinematics/film_stone_geometry_test_perf040.gd` prüft 64 Fälle mit
Ereignissen, Figuren, Seiten, Umwandlungswahl und Standalone-Fallback.

## Compatibility-Shadervergleich

`tests/cinematics/compat_shader_ab_perf040.gd` prüft die unveränderte
Darstellung gegen eine experimentelle Texturvereinfachung. Zwei frische
Prozesse je Variante liefen in umgekehrter Reihenfolge mit vier Warmup-Posen
und der Live-Brettfabrik. Die Treiber-Caches blieben aktiv.

| Welt | Original | Vereinfachung |
| --- | ---: | ---: |
| Stein | 626 / 139 ms | 937 / 136 ms |
| Wald | 701 / 176 ms | 1057 / 166 ms |

Die Startwerte erlauben wegen der Cache-Streuung keinen verlässlichen Vergleich
kalter Treiber. Die Vereinfachung zeigte keinen belastbaren Gewinn und verlor
sichtbares Relief sowie Waldstruktur. Die Shader im Spiel bleiben unverändert.

## Abschlussmessung

Der grafische Profiltest lief über alle zehn Welten mit 60 Filmposen je Welt,
1280 × 800, MSAA 4× und deaktiviertem VSync auf einer RTX 4060. Die Werte
stammen aus einzelnen Durchläufen mit aktivem Treibercache.

| Renderer | Median der Bildzeiten | 95. Perzentil | Längstes Vorbereitungsbild je Welt |
| --- | ---: | ---: | ---: |
| Forward+ | 1,24–2,24 ms | 7,91–9,05 ms | 192–656 ms |
| Compatibility | 1,44–2,70 ms | 5,52–9,99 ms | 196–497 ms |

Die Warmup-Zeit lag bei Forward+ bei 24–97 ms und bei Compatibility bei
119–643 ms. Die frühere Messung mit mehreren Sekunden Wartezeit zeigt,
wie stark der kalte Treibercache das Ergebnis beeinflusst. Eine zuverlässig
kürzere Kaltstartzeit ist bislang nicht belegt. Schwächere Geräte wurden
nicht gemessen. Die Protokolle stehen in `reports/evidence/QUALITY-040/`.
