# Agenten und Werkzeuge · INTEGRATION-003

Für den aktuellen lokalen Blender-/Godot-Stand und die optionale Material-Maker-Prüfung siehe [3D-Werkzeuge](3D_TOOL_STATUS.md). Die früheren Kontoprüfungen unten gelten für den jeweils dokumentierten Zeitpunkt.

Stand 18.12.2026. Lokaler Arbeitsstand ohne Git-Commit. Die Einrichtung betrifft Rollen, Skills, Dokumentation und Codex-MCP-Konfiguration. Der Spielcode blieb unverändert.

## Statusangaben

- **AKTIV UND GETESTET** bedeutet, dass die jeweils genannte Funktion erfolgreich geprüft wurde.
- **VERFÜGBAR, ABER NICHT GETESTET** bedeutet, dass das Werkzeug sichtbar ist, die genannte Funktion aber keinen erfolgreichen Funktionstest hat.
- **VERBINDUNG ERFORDERLICH** bedeutet, dass die Anmeldung oder Verbindung noch aussteht.
- **NICHT VERFÜGBAR** kennzeichnet eine aktuell blockierte oder nicht ausführbare Funktion.
- **NICHT BENÖTIGT** kennzeichnet eine für den aktuellen Aufbau bewusst nicht zusätzlich eingerichtete Alternative.

Die Host-Plugins und der lokale Codex-CLI nutzen unterschiedliche Konfigurationen. Sichtbarkeit in einer Sitzung belegt keine Schreibrechte, Dateifreigabe oder verfügbaren Credits.

## Werkzeuge und Nachweise

| Werkzeug | Status | Prüfung, Einsatz und offene Schritte |
| --- | --- | --- |
| Notion | AKTIV UND GETESTET | Host-Plugin vorhanden. Kontobezogene Leseprobe erfolgreich. Projektdokumentation nur nach Freigabe teilen. |
| Superpowers | AKTIV UND GETESTET | Im lokalen Codex als `superpowers@superpowers-dev` 7.1.0 aus dem offiziellen Repository installiert und aktiviert. Codex erkennt die Skills, darunter `systematic-debugging`. Im Host-Plugin-Katalog weiterhin nicht installiert. Projektregeln haben Vorrang. |
| Linear | VERBINDUNG ERFORDERLICH | Offizieller MCP-Endpunkt projektlokal eingetragen. Anonyme Protokollanfrage ergab HTTP 401. OAuth mit `codex mcp login linear` abschließen. Host-Plugin ist eine Alternative. |
| GitHub | VERBINDUNG ERFORDERLICH | Offizieller MCP-Endpunkt projektlokal eingetragen. Anonyme Protokollanfrage ergab HTTP 401. Codex erwartet für diesen Endpunkt eine Token-Umgebungsvariable. Siehe Einrichtung unten. Host-Plugin ist eine Alternative. |
| Git | AKTIV UND GETESTET | `git --version` meldete 2.56.0.windows.4. Der Arbeitsstand hat noch keinen Commit. |
| Godot CLI | AKTIV UND GETESTET | 4.7.1 stable. Zwei vorhandene Headless-Tests bestanden mit isoliertem Benutzerverzeichnis. |
| Godot Profiler | VERFÜGBAR, ABER NICHT GETESTET | CLI meldet `--profiling`, `--gpu-profile` und `--print-fps`. Keine GPU- oder Framezeitmessung durchgeführt. |
| Godot Debugger | VERFÜGBAR, ABER NICHT GETESTET | `--debug` in der CLI-Hilfe bestätigt. Interaktive Haltepunkte und Remote-Debugging bleiben ungeprüft. |
| Vorhandene Tests | AKTIV UND GETESTET | `tests/visual/batch_pose.gd` bestand mit 1.124 Teilen und 0 Fehlern. `tests/visual/promotion_reset.gd` bestand mit 480 Zyklen und 0 Fehlern. |
| Figma | AKTIV UND GETESTET | Host-Plugin sichtbar, kontobezogene Profilabfrage erfolgreich. Zugriff auf konkrete Dateien und Schreibrechte bleiben ungeprüft. |
| FigJam | VERFÜGBAR, ABER NICHT GETESTET | Über Figma sichtbar. Für eine Board-Prüfung wird ein freigegebenes FigJam-Board benötigt. |
| Meshy 3D | AKTIV UND GETESTET | Host-Plugin verbunden, Kontoprüfung erfolgreich. Keine Modellgenerierung oder Uploads getestet. |
| Blender | AKTIV UND GETESTET | 4.5.2 LTS. Hintergrundstart mit Werkseinstellungen und Verfügbarkeit des glTF-Exportoperators geprüft. Kein Export ausgeführt. |
| Godot Rendering | VERFÜGBAR, ABER NICHT GETESTET | Forward+ ist konfiguriert. Gerenderte Bildqualität und GPU-Leistung bleiben offen. Die Headless-Tests prüfen keine Bildqualität. |
| MagicPath | AKTIV UND GETESTET | Host-Kontextabfrage erfolgreich. Keine Entwürfe erstellt und keine Credits verbraucht. |
| Mobbin | VERBINDUNG ERFORDERLICH | Plugin ist sichtbar und installiert. Die Abfrage der Sammlungen meldete fehlende Verbindung. Konto in der Plugin-Verwaltung verbinden. |
| ImageGen | VERFÜGBAR, ABER NICHT GETESTET | Natives Werkzeug sichtbar. Keine Generierung ausgelöst. Lokale Blender- und Godot-Ressourcen bleiben die Alternative. |
| fal | NICHT VERFÜGBAR | Plugin verbunden und Skills sichtbar. Die frühere Kontoprüfung meldete `blocked`. Die Ursache wurde bei dieser Prüfung nicht erfasst. Kontostatus und Einschränkungen beim Anbieter prüfen. Keine Generierung gestartet. |
| Runway | NICHT BENÖTIGT | Im Katalog verfügbar, nicht verbunden. Mediengenerierung überschneidet sich für den aktuellen Bedarf mit fal und ImageGen. Bei einem konkreten Bedarf kann Runway nach Freigabe verbunden werden. |

Die erste Headless-Prüfung scheiterte am offenbar eingeschränkten regulären Godot-Benutzerverzeichnis. Mit ausschließlich für den Test gesetzten `APPDATA`- und `LOCALAPPDATA`-Pfaden bestanden beide Prüfungen. Die Tests ersetzen keine gerenderte Prüfung.

## Rollen

### Manager

- Notion für freigegebene Projektdokumentation, Linear für Aufgaben und Roadmap, GitHub für Issues und Pull Requests. Superpowers für Planung und Übergaben. Notion-Leseprobe und lokale Superpowers-Skill-Erkennung waren erfolgreich. GitHub und Linear warten auf Anmeldung.
- Skill `agent-orchestration`. Lokale Dokumentation und Git bleiben nutzbar. Der Manager prüft vor jeder externen Nutzung Freigabe und Sichtbarkeit.

### Entwickler

- Godot CLI und Git sind lokal geprüft. GitHub ist projektlokal vorbereitet. Superpowers ist in der lokalen CLI installiert und für Planung, Tests und Debugging vorgesehen.
- Skills `godot-development`, `chess-engine`, `chess-testing`, `game-playtesting`. Die native Entwicklerprobe bestätigte lokale Werkzeuge und sichtbare Projektskills. GitHub, Linear und Superpowers waren dort nicht als Host-Tools sichtbar.

### Prüfer

- Godot CLI, Debugger, Profiler, vorhandene Tests und Git. GitHub für freigegebene Reviews nach Anmeldung. Superpowers unterstützt lokale Review- und Debugging-Abläufe.
- Skills `chess-testing`, `game-playtesting`, `godot-performance`. Die unabhängige Probe bestand mit den beiden Headless-Tests. GPU-Messung und interaktiver Debugger bleiben offen.

### Technical Artist

- Figma, Blender und Godot-Rendering wurden wie oben geprüft. Meshy-Konto ist geprüft und für freigegebene Modelle vorgesehen.
- Skills `godot-rendering`, `shader-development`, `godot-performance`, `3d-asset-pipeline`. Bei fehlender Verbindung lokal modellieren, Shader prüfen und Szenen rendern.
- `meshy:meshy-3d-generation` und `fal:fal-regenerate-3d` unterstützen freigegebene Asset-Übergaben. Blender und Godot prüfen die Integration.

### Game Designer

- Notion für Entscheidungen, Figma und FigJam für zugängliche Konzepte. Werkzeuge waren in der Rollenprobe sichtbar. Notion und Figma wurden über Kontofunktionen geprüft, ein FigJam-Board blieb ungeprüft.
- Skills `game-design`, `game-playtesting`. Lokale Dokumente und textbasierte Diagramme dienen als Alternative.

### UI Designer

- Figma und MagicPath sind kontobezogen geprüft. Mobbin war sichtbar, die Sammlungsabfrage meldete fehlende Verbindung.
- Skills `game-ui-ux`, `godot-development`. Godot-Controls dienen als lokale Alternative für Prototypen und Navigationstests.

### Asset Creator

- Blender und Meshy-Konto wurden geprüft. ImageGen ist sichtbar. fal ist sichtbar, seine Kontoprüfung meldete `blocked`. Runway wurde wegen Überschneidungen nicht zusätzlich verbunden.
- Skill `3d-asset-pipeline`. Blender und Godot dienen als lokale Alternative. Vor externen Generierungen Lizenz, Kosten und Freigabe prüfen.
- `meshy:meshy-3d-generation` für Modelle, `fal:fal-regenerate-3d` für 3D-Medien und `fal:fal-gamedev` für 2D-Sprites. `fal:model-routing` und `fal:fal-models-catalog` unterstützen die Werkzeugwahl. Die Skill-Sichtbarkeit bestätigt keine Generierungsfreigabe.

## Konfiguration und Grenzen

Die sechs TOML-Rollen unter `.codex/agents/` behalten `gpt-6-luna` und `high`. Die Rollenbeschreibungen steuern die Werkzeugwahl. Codex stellt in dieser Umgebung keine durch diese Hinweise erzwungenen, getrennten Werkzeugrechte bereit. Die projektlokale Konfiguration enthält die offiziellen Streamable-HTTP-Endpunkte für GitHub und Linear. Codex listete beide als aktiviert auf. Eine Anmeldung und echte Repository- oder Workspace-Abfragen wurden nicht durchgeführt.

Die sechs Rollen sind lokal definiert. Im aktuellen Host konnten `entwickler`, `pruefer` und `technical_artist` direkt gestartet werden. `game_designer`, `ui_designer` und `asset_creator` meldete der Host als unbekannt. Die drei Fachrollen wurden deshalb zusätzlich über begrenzte Worker-Aufträge auf sichtbare Werkzeuge und Skills geprüft. Die lokale Codex-Konfiguration enthält die Rollendateien im dokumentierten Format. Die Erkennung der drei Namen durch einen lokalen Codex-Subagentenstart bleibt zu prüfen.

Alle elf Projekt-Skills unter `.agents/skills/` sind vorhanden. Codex meldete über `skills/list` 11 von 11 Projekt-Skills ohne Erkennungsfehler. Die TOML-Dateien wurden mit Python `tomllib` geprüft. Die strikte Startprüfung bestand mit einem isolierten Codex-Benutzerverzeichnis und geladenem Projekt. Mit der bestehenden globalen Konfiguration meldete die strikte Prüfung das unbekannte Feld `computer_use.windows.always_allowed_app_ids`. Die globale Sicherheitskonfiguration blieb unverändert.

## Manuelle Schritte

1. Für Linear im Projektverzeichnis `codex mcp login linear` ausführen und die Anmeldung beim gewünschten Workspace abschließen. Danach `codex mcp list` prüfen.
2. Für GitHub einen fein begrenzten, möglichst nur lesenden Token für das benötigte Repository erstellen. Vor dem Start von Codex die Variable `CODEX_GITHUB_PERSONAL_ACCESS_TOKEN` in der startenden Umgebung setzen. Der Prozess benötigt die Variable beim Start. Den Token weder in Projektdateien noch im Chat ablegen. Alternativ das GitHub-Host-Plugin verbinden.
3. Mobbin in der Plugin-Verwaltung mit dem gewünschten Konto verbinden. Bei fal den gemeldeten Kontoblock im Dienst prüfen und bestehende Einschränkungen beachten. Keine kostenpflichtigen Vorgänge starten.
4. Bei Bedarf Linear und GitHub als Host-Plugins verbinden. Das ist eine Alternative zu den projektlokalen MCP-Verbindungen. Die Projektkonfiguration wird nur in vertrauenswürdigen lokalen Codex-Projekten geladen.
5. In einer neuen lokalen Codex-Sitzung die drei bislang im Host unbekannten Rollennamen prüfen. Für FigJam und Figma bei Bedarf einen freigegebenen Dateilink bereitstellen.

Die lokale Codex-Plugin-Installation gilt für diesen Benutzer. Es wurden keine API-Schlüssel gespeichert, keine Projektdateien an externe Dienste übertragen und keine Käufe oder Generierungen ausgelöst.

Für eine lokale PowerShell-Sitzung lässt sich der Token verdeckt einlesen. Codex anschließend aus derselben Sitzung starten und die Variable nach dem Beenden entfernen.

```powershell
$token = Read-Host "GitHub-Token" -AsSecureString
$env:CODEX_GITHUB_PERSONAL_ACCESS_TOKEN = [System.Net.NetworkCredential]::new("", $token).Password
codex
Remove-Item Env:\CODEX_GITHUB_PERSONAL_ACCESS_TOKEN
Remove-Variable token
```

## Offizielle Einrichtung

- [Codex MCP](https://learn.chatgpt.com/docs/extend/mcp)
- [Linear MCP](https://linear.app/docs/mcp)
- [GitHub MCP](https://docs.github.com/en/copilot/how-tos/copilot-in-your-ide/customize-copilot/extend-copilot-with-tools-and-context/set-up-the-github-mcp-server)
- [Codex GitHub-Anmeldehinweis](https://github.com/openai/codex/blob/main/codex-rs/codex-mcp/src/connection_manager/startup.rs)
- [Superpowers](https://github.com/obra/superpowers)
- [Codex-Subagenten](https://learn.chatgpt.com/docs/agent-configuration/subagents)
