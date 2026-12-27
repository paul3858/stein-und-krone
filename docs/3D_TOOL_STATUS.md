# 3D-Werkzeuge · STUDIO-043

Stand 24.12.2026, lokale Prüfung unter Windows. Die Ergebnisse gelten für diese Umgebung.

| Werkzeug | Ergebnis |
| --- | --- |
| Blender | **Lokal ausgeführt**. `C:\Program Files\Blender Foundation\Blender 4.5\blender.exe`, Version 4.5.2 LTS. Der GLB-Funktionstest ist im [Asset-Ablauf](ASSET_PIPELINE.md#blender-python-und-glb) beschrieben. |
| Godot | **Lokal ausgeführt**. `C:\Users\<Benutzer>\Downloads\Godot_v4.7.1-stable_win64.exe (1)\Godot_v4.7.1-stable_win64_console.exe`, Version 4.7.1 stable. Der Desktop nutzt Forward+, Web und Mobil Compatibility. |
| Material Maker | **Optional, lokal nicht gefunden**. Kein Treffer im PATH, in üblichen Installationsordnern oder den geprüften Windows-Deinstallationseinträgen. Portable Kopien an anderen Orten bleiben möglich. Nicht installiert. Das Werkzeug kann PBR-Texturen prozedural erzeugen und für Godot exportieren. [Projektseite](https://www.materialmaker.org/) · [Godot-Übersicht](https://godotengine.org/showcase/material-maker/). |
| Meshy | **Plugin-Werkzeuge sichtbar**, Kontoprüfung war in einer früheren Einrichtung erfolgreich. Für diese lokale Einrichtung wurde kein Konto erneut geprüft und keine Generierung gestartet. |
| Figma | **Plugin-Werkzeuge sichtbar**, frühere Kontoprüfung erfolgreich. Für den lokalen GLB-Test nicht benötigt. |
| fal | Frühere Kontoprüfung meldete einen Block. Kein neuer Kontotest oder Generierungsaufruf in dieser Einrichtung. |

Die lokalen Pfade sind Beispiele für diesen Rechner. Bei einem anderen Rechner die tatsächlich installierten ausführbaren Dateien verwenden. Es wurden keine kostenpflichtigen Dienste installiert, keine Projektdateien an Generatoren übertragen und keine kostenpflichtigen Vorgänge ausgelöst. Externe Dienste erfordern vor Nutzung Freigabe und Kostenprüfung.

## Material Maker als Option

Der Technical Artist kann bei Bedarf Albedo, Normalen, Rauheit, Metallanteil und Emission als Texturen exportieren und in Godot prüfen. Vor einer Installation die offizielle Bezugsquelle und die gewünschte Version klären. Der bestehende Godot-Shader- und Blender-Workflow funktioniert ohne Material Maker. Texturauflösung, Farbräume und Importkosten bleiben Teil der Abnahme. [Exportdokumentation](https://rodzill4.github.io/material-maker/doc/export.html).
