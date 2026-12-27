# Integration · STUDIO-042

- Status **Abgeschlossen**, unabhängig geprüft
- Git-Stand **master ohne ersten Commit**, Arbeitsdateien unversioniert
- Umfang **Projektkonfiguration und Dokumentation**, keine Spielcode- oder Mechanikänderungen

## Änderungen

- [Integrationsübersicht](../docs/CODEX_GAME_STUDIO.md) mit Herkunft, Rollenabbildung, Bestandsaufnahme und offenen Meilensteinen ergänzt.
- [AGENTS.md](../AGENTS.md) und [Manager](../agents/MANAGER.md) um projektbezogene Studio-Abläufe ergänzt.
- Sechs bestehende Rollen unter `.codex/agents/` um passende Workflow-Hinweise ergänzt. Modell und Denkstufe blieben unverändert.
- Sieben projektlokale Skills unter `.agents/skills/studio-*/` ergänzt. Die bisherigen elf Skills bleiben erhalten.
- MIT-Lizenz unter [docs/licenses](../docs/licenses/codex-game-studio-MIT.txt) abgelegt. Vorherige Konfiguration unter [Backups](backups/STUDIO-042/) mit SHA-256 verglichen.

## Prüfungen

- Codex CLI 0.180.0-alpha.5.1 mit isoliertem `CODEX_HOME` und projektbezogener Testfreigabe. Strikter App-Server-Start erfolgreich.
- `skills/list` erkannte 18 projektlokale Skills, alle sieben neuen aktiviert, keine Skill-Fehler.
- `debug prompt-input` führte alle sechs Rollen mit Luna und hoher Denkstufe auf. `config/read` bestätigte die Projektkonfiguration. Ein kostenpflichtiger Modellaufruf wurde nicht getestet.
- Godot 4.7.1, Headless mit getrennten Benutzerdaten. Schachregression inklusive Perft 20/400/8902, Spielstandregression und Menüführung bestanden. Keine Fehler- oder Warnzeilen in den drei Testprotokollen.
- Rollen und Workflows wurden anhand der Studio-Referenzen geprüft. Upstream-Hooks wurden nicht ausgeführt.
- Der Prüfer bestätigte die neun Sicherungen, unveränderte Modell- und Berechtigungseinstellungen sowie die Konsistenz der sieben neuen Skills. Keine blockierenden Befunde.

## Grenzen

Die lokale Codex-Prüfung belegt Erkennung und Konfiguration. Die tatsächliche Modellverfügbarkeit und ein vollständiger Subagentenlauf wurden nicht separat geprüft. Der laufende Chat kann für neue Skills einen Neustart benötigen. Visuelle Spieltests und Exporte wurden bei dieser reinen Konfigurationsänderung nicht wiederholt.
