# Godot-Visual-Workflow · Stein & Krone

Der Technical Artist gestaltet zugewiesene Materialien, Beleuchtung, Shader und Szenen. Der Asset Creator liefert editierbare Quellen und geprüfte Exporte. Schachregeln und Spielzustand bleiben beim Entwickler. Grundlage sind [Art Direction](ART_DIRECTION.md), [Asset-Pipeline](ASSET_PIPELINE.md) und [Architektur](ARCHITECTURE.md).

## Übergabe und Gestaltung

1. Mit dem Asset Creator Thema, Maße, Ausrichtung, Ursprung, bewegliche Teile, Materialplätze und Laufzeitbudget abstimmen. Die importierte Figur neben einer vorhandenen Brettfigur vergleichen. GLB-Achsen und Skalierung am tatsächlichen Godot-Import prüfen. Der [GLB-Prüfer](../tools/validate_glb.gd) unterstützt die technische Vorprüfung.
2. Materialquellen und Lizenz festhalten. In Godot `StandardMaterial3D` für einfache PBR-Oberflächen nutzen. Albedo, Rauheit, Metallanteil und Normalen getrennt beurteilen. Farbtexturen und Datentexturen korrekt importieren. Bei eigenen Shadern die Verbraucher in [theme_surface.gdshader](../theme_surface.gdshader), [arena_surface.gdshaderinc](../arena_surface.gdshaderinc) und den jeweiligen Stage-Skripten prüfen.
3. Hauptlicht, Aufhellung und Akzentlicht anhand der Silhouette abstimmen. Schatten und Reflexionen aus Spielkamera sowie Nahaufnahme kontrollieren. Lichtmuster und Dekoration außerhalb der Eingabefläche halten. Vorhandene Lichtquellen und Materialparameter wiederverwenden, wenn die Bildwirkung erhalten bleibt.
4. Szenen über die bestehenden Präsentationspakete und Arena-Skripte integrieren. [chess_stage.gd](../chess_stage.gd), [arena_set.gd](../arena_set.gd) und [piece_mesh_batches.gd](../piece_mesh_batches.gd) berücksichtigen. Lokale Shaderkoordinaten, Pivots und getrennt bewegliche Teile beim Batching erhalten. [Shader-Skill](../.agents/skills/shader-development/SKILL.md) bei Änderungen nutzen.

## Sicht- und Leistungskontrolle

- In Godot dieselbe Stellung, Kamera, Fenstergröße und Beleuchtung vor und nach der Änderung aufnehmen. Alle sechs Figurentypen beider Seiten, Feldmarkierungen und Auswahl prüfen. Schlag, Umwandlung und Matt aus der tatsächlichen Spielkamera ansehen. Auf verdeckende Wände, Z-Fighting, abgeschnittene Silhouetten und überstrahlende Flächen achten.
- Forward+ für Desktop und bei betroffenen Materialien oder Renderpfaden Compatibility für Web/Mobil getrennt prüfen. Schatten, Transparenz, Emission und Kontrast können abweichen. Reduzierte Bewegung, Kamerawackeln und intensive Lichter einzeln testen.
- Bildzeiten, Zeichenaufrufe und Aufbauzeit bei identischen Einstellungen messen. Kalte und warme Starts sowie wiederholte Skin-Wechsel getrennt erfassen. Bei längeren niedrigen Bildraten dürfen Hintergrundeffekte sinken, Brett und Figuren bleiben lesbar. [Performance-Ziele](PERFORMANCE_TARGETS.md) und [Messbericht](PERF_041.md) dienen als Vergleich.
- [Teststrategie](TESTING.md) enthält vorhandene Godot-Prüfungen und grafische Befehle. Headless-Ladetests belegen keine Bildqualität. Bei sichtbaren Änderungen betroffene [Menüvorschauen](../tools/bake_menu_examples.gd) prüfen und bei Bedarf neu erzeugen.

## Übergabe

Dateien, Material- und Lichtentscheidungen, Renderer, Auflösung, Messwerte und Bildbelege an den Manager übergeben. Fehlende GPU- oder Sichtprüfung ausdrücklich nennen. Spielzustand und Regelkern bleiben unverändert.
