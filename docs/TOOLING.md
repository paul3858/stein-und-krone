# Werkzeuge und Rollen · SETUP-002

Der neuere Verbindungs- und Einrichtungsstand steht in [Agent Tooling](AGENT_TOOLING.md). Dieser Bericht bewahrt die Ergebnisse von SETUP-002.

## Lokale Werkzeuge

| Werkzeug | Nachweis und Einsatz |
| --- | --- |
| Godot 4.7.1 | Konsolen- und GUI-Programm unter `C:/Users/<Benutzer>/Downloads/Godot_v4.7.1-stable_win64.exe (1)/`. Versionsaufruf erfolgreich. Projektentwicklung, Headless-Tests und gerenderte Prüfung. |
| Blender 4.5.2 LTS | `C:/Program Files/Blender Foundation/Blender 4.5/blender.exe`. Versionsaufruf erfolgreich. Modellierung und glTF-Export bei Bedarf. |
| Git 2.56.0 | Im PATH. `master` hat noch keinen Commit. Lokale Dateien sind untracked. |
| Codex CLI 0.179.0-alpha.5.1 | Im PATH. Skill-Erkennung mit `codex debug prompt-input` geprüft. |
| Node 24.24.0 | Im PATH. Vorhandene Werkzeuge unter `tools/` können Node verwenden. |
| Python 3.11.11 | Mit Blender ausgeliefert. Für TOML-Prüfung verwendet. `python` im PATH verweist hier auf einen nicht nutzbaren Windows-Store-Alias. |

Die Pfade gelten für diesen Rechner. Verwende auf anderen Rechnern die dort installierten Programme. Keine Programme oder externen Dienste wurden für dieses Setup installiert.

## Skills und MCP

Die Projektkonfiguration enthält keine neuen `mcp_servers`. In dieser Sitzung waren Figma-, MagicPath- und Notion-Tools über die Host-Plugins sichtbar. Für Godot und Blender wurden lokale Programme verwendet, keine speziellen MCP-Server. Die Sichtbarkeit der Host-Tools kann je nach Sitzung abweichen.

Der Host bietet zusätzlich Skills wie `game-studio:game-playtest`, `game-studio:game-ui-frontend`, `game-studio:web-3d-asset-pipeline`, Figma-Designskills und `imagegen`. Die Web-Skills gelten für ihre jeweiligen Web-Werkzeuge. Die elf projektbezogenen Godot- und Schachskills liegen unter `.agents/skills/` und wurden vom lokalen Codex-CLI erkannt.

## Plugins

Der Katalog wurde für jeden genannten Namen abgefragt. Sichtbare Tools und erfolgreiche Verbindungsproben werden getrennt erfasst. Katalogverfügbarkeit bestätigt keine Anmeldung. Es wurden keine Projektdateien übertragen und keine kostenpflichtigen Vorgänge gestartet.

| Plugin | Vorgesehene Rolle und Nutzen | Beobachtung | Einrichtung bei Bedarf und lokale Alternative |
| --- | --- | --- | --- |
| Figma | UI Designer für Layoutreferenzen | Installiert laut Katalog, Tools sichtbar. Dateizugriff ungeprüft. | Konkrete freigegebene Datei und Berechtigungen prüfen. Godot-Control-Vorschau nutzen. |
| MagicPath | UI Designer für Entwürfe | Installiert, Kontextabfrage in drei gestarteten Rollen erfolgreich. | Bei fehlendem Zugriff Verbindung prüfen. Lokal in Godot gestalten. |
| Notion | Manager und Game Designer für genehmigte Planung | Installiert. Leseprobe bei Entwickler und Technical Artist meldete Fehler, beim Prüfer erfolgreich. | Verbindung und Berechtigungen bei Bedarf prüfen. Lokale Projektdokumente nutzen. |
| Meshy 3D | Asset Creator für optionale Modellgenerierung | Im Katalog verfügbar, nicht installiert, hier kein Tool exponiert. | Nach Freigabe installieren, Konto und Kosten prüfen. Blender oder prozedurale Geometrie nutzen. |
| Superpowers | Entwickler und Prüfer für Planungs- und Testabläufe | Im Katalog verfügbar, nicht installiert, hier kein Tool exponiert. | Bei Bedarf installieren. Projekt-Skills und Godot-Tests nutzen. |
| GitHub | Manager und Entwickler für Issues und Pull Requests | Im Katalog verfügbar, nicht installiert, hier kein Tool exponiert. | Nach Freigabe installieren und Repository-Zugriff verbinden. Lokales Git nutzen. |
| Linear | Manager für Aufgabenverfolgung | Im Katalog verfügbar, nicht installiert, hier kein Tool exponiert. | Bei Bedarf installieren und Workspace verbinden. Lokale Roadmap nutzen. |
| Mobbin | UI Designer für Bedienreferenzen | Im Katalog verfügbar, nicht installiert, hier kein Tool exponiert. | Bei Bedarf installieren und Zugriff prüfen. Vorhandenes UI und Godot nutzen. |
| fal | Asset Creator für optionale Mediengenerierung | Im Katalog verfügbar, nicht installiert, hier kein Tool exponiert. | Nur nach Freigabe verbinden und Kosten prüfen. Lokale Materialien und Modelle erstellen. |
| Runway | Technical Artist für optionale Medienreferenzen | Im Katalog verfügbar, nicht installiert, hier kein Tool exponiert. | Bei Bedarf installieren, Konto und Credits prüfen. Godot und Blender lokal nutzen. |

## Rollenproben

| Rolle | Native Ausführung in diesem Chat | Plugin-Probe |
| --- | --- | --- |
| Entwickler | Erfolgreich | Figma sichtbar, MagicPath erfolgreich, Notion-Toolfehler |
| Prüfer | Erfolgreich | Figma sichtbar, MagicPath und Notion erfolgreich |
| Technical Artist | Erfolgreich | Figma sichtbar, MagicPath erfolgreich, Notion-Toolfehler |
| Game Designer, UI Designer, Asset Creator | Native Rollennamen in diesem Chat unbekannt, auch nach Installation | Nicht einzeln prüfbar, bis die Rollen geladen sind |

Figma benötigt eine konkrete Datei für eine Zugriffsprüfung. Die Proben belegen keine Schreibrechte oder Kontingente. Nach einem neuen Manager-Chat die drei neuen Rollen erneut aufrufen und deren tatsächliche Tool-Sichtbarkeit prüfen. Projektlokale Rollen erben Berechtigungen und MCP-Zugriff der übergeordneten Sitzung.

## Konfiguration

Die sechs Rollen und elf Skills sind projektlokal unter `.codex/agents/` und `.agents/skills/` eingerichtet. Modell und Denkstufe sind auf `gpt-6-luna` und `high` gesetzt. Die Projektgrenze erlaubt sechs gleichzeitig offene Subagenten. Der Client kann weitere Grenzen setzen. Der Manager startet nur benötigte Rollen.

Die isolierte strikte Prüfung der Projektkonfiguration bestand. Der strikte Test mit der bestehenden globalen Konfiguration scheiterte am unbekannten Feld `computer_use.windows.always_allowed_app_ids`. Die globale Konfiguration und Sicherheitsregeln blieben unverändert. Die lokale Codex-Skill-Erkennung zeigte alle elf Skills.

[Codex-Subagenten](https://learn.chatgpt.com/docs/agent-configuration/subagents) · [Konfigurationsreferenz](https://learn.chatgpt.com/docs/config-file/config-reference)
