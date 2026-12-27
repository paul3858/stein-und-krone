# Codex Game Studio · Projektintegration

Aufgabe STUDIO-042. Arbeitsstand `master` ohne ersten Commit, Dateien unversioniert. Diese Integration ändert keine Spielskripte, Szenen, Assets oder Projekteinstellungen.

## Herkunft und Umfang

Geprüft wurde [Codex Game Studio](https://github.com/criticaldeveloper/codex-game-studio) am Commit `1452f7a7240db07cd3cb9decda062da54d3d3438`. Das Repository enthält 49 Rollenreferenzen, 72 Workflows, 11 Regeldateien und 12 manuell ausführbare Hooks. Die Lizenz ist MIT. Die [Lizenz](licenses/codex-game-studio-MIT.txt) enthält den Urheberhinweis.

Sieben an das Projekt angepasste Workflows liegen unter `.agents/skills/`. Sie übernehmen die jeweiligen Prüf- und Planungsprinzipien, ohne fremde Verzeichnisstrukturen einzuführen. Die 11 bisherigen Fachskills bleiben bestehen. Die Studio-Hooks, Vorlagen und globalen Einstellungen werden nicht installiert. Projektregeln und Freigaben haben Vorrang. Skripte des Studios wurden nicht ausgeführt.

| Studio-Referenzen | Projektworkflow |
| --- | --- |
| adopt, project-stage-detect | `studio-projektaufnahme` |
| architecture-review | `studio-architekturpruefung` |
| dev-story | `studio-aufgabenplanung` |
| regression-suite, qa-plan | `studio-regression` |
| perf-profile | `studio-performance` |
| art-bible, asset-spec | `studio-artpruefung` |
| gate-check | `studio-abschlusspruefung` |

Die vorhandenen Fachskills decken Godot, Schachregeln, UI/UX, Shader und Asset-Produktion ab. Die Studio-Workflows ergänzen die Prüfung und Übergabe. Sie erzwingen keine GDD-, Story- oder ADR-Formate.

## Rollen und Zuständigkeiten

| Projektrolle | Studio-Vorbild |
| --- | --- |
| Manager als Hauptagent | technical-director, producer |
| Entwickler | godot-gdscript-specialist, gameplay-programmer |
| Prüfer | qa-lead, performance-analyst |
| Technical Artist | technical-artist, godot-shader-specialist |
| Game Designer | game-designer, systems-designer |
| UI Designer | ux-designer, ui-programmer |
| Asset Creator | art-director, technical-artist, asset-spec |

Die sechs bestehenden nativen Rollen bleiben unter `.codex/agents/` erhalten. Ihre Anweisungen verweisen zusätzlich auf die passenden Workflows. Der Manager bleibt Hauptagent und alleinige Anlaufstelle. Alle Rollen behalten Modell und Denkstufe. Es wurden keine globalen Einstellungen oder Berechtigungen verändert.

Codex verwendet projektlokale TOML-Rollen und `SKILL.md` unter `.agents/skills/`. Siehe [Subagenten](https://developers.openai.com/codex/subagents/), [Skills](https://developers.openai.com/codex/skills/) und [Konfigurationsreferenz](https://developers.openai.com/codex/config-reference/). Die Erkennung neuer Skills und Rollen in einer bereits laufenden Sitzung kann einen neuen Chat erfordern. Die tatsächliche Modellverfügbarkeit hängt vom Client und Konto ab.

## Bestand und offene Arbeit

Godot-Projekt mit GDScript und Shadern, laut Projektdatei 4.7 und laut lokalem Architekturbericht Editor 4.7.1. Der Regelkern in `chess_rules.gd` liefert den maßgeblichen Spielzustand. `game.gd` koordiniert Eingaben, Darstellung und Speicherung. Präsentationspakete trennen zehn Welten vom Regelkern. Einstieg, Details und Entscheidungen stehen in [Architektur](ARCHITECTURE.md) und [Entscheidungen](DECISIONS.md).

Implementiert sind lokale Partien für zwei Personen, Sonderzüge, Spielstand und Verlauf, zehn Spielwelten, Menüauswahl, thematische Animationen und Klänge sowie Darstellungseinstellungen. Das Visual Lab und automatisierte Tests unterstützen die Prüfung. Zusätzliche Spielmodi und Onlinepartien sind geplant und benötigen einen Auftrag.

Teilweise abgesichert sind kalte Startzeiten, schwächere Hardware, subjektive Hörqualität und grafische Browserprüfungen. Der letzte Bericht belegt einzelne Optimierungen und Tests, aber keinen stabilen Gewinn für den gesamten Kaltstart. Weitere Grenzen stehen in [Bekannte Probleme](KNOWN_ISSUES.md) und [Prüfbericht](../reports/REVIEW_REPORT.md). Frühere Angaben zu Exportvorlagen und Profilen sind teilweise historisch und müssen vor einem Export erneut geprüft werden.

Als nächste Meilensteine bieten sich reproduzierbare Kaltstartmessungen, Hör- und Hardwaretests sowie Windows- und Browser-Abnahmen an. Neue Spielmodi bleiben von einer Freigabe abhängig.

## Sicherung

Die vorherigen Fassungen von AGENTS.md, Manager und den projektlokalen TOML-Dateien liegen unter [STUDIO-042](../reports/backups/STUDIO-042/). Die Sicherung wurde per SHA-256 mit den Originalen verglichen.
