# Stein & Krone

## Studio Office

Zu Beginn eines Entwicklungsauftrags startet der Manager `& .\studio-office\Start-StudioOffice.ps1 -Quiet`. Studio Office bleibt im Vordergrund. Der lokale Writer öffnet es bei einer echten Manager-Meldung mit Status `working` ebenfalls automatisch. Starte keine Fenster für isolierte Tests mit `-LogPath`.

Falls die Ausführungsumgebung gestartete Fenster nach Prozessende beendet, nutze für den Fensterstart den verfügbaren Desktop-Zugriff. Prüfe den lokalen Heartbeat. Die Instanzprüfung verhindert doppelte Fenster. Ändere dafür keine globalen Einstellungen.

Der Manager meldet tatsächliche, wesentliche Arbeitsschritte und empfangene Übergaben für beauftragte Entwicklung über das lokale [Studio-Office-Protokoll](studio-office/README.md). Subagenten übergeben ihren Status mit Aufgaben-ID, Ergebnis und betroffenen Dateien an den Manager. Der Manager protokolliert die gemeldeten Fakten. Bei Problemen und Abschluss werden auch Testergebnisse festgehalten. Fehlen aktuelle Informationen, bleibt der Status unbekannt oder veraltet.

Die Büroanimationen sind symbolische Darstellungen. Keine Aktivitäten, Testergebnisse oder Zustände erfinden. Keine Zugangsdaten, privaten Modellgedanken oder vollständigen Chats protokollieren. Studio Office bleibt vom Spiel getrennt.

## Codex Game Studio

Die gezielt angepassten Studio-Abläufe stehen in [der Integrationsübersicht](docs/CODEX_GAME_STUDIO.md). Die bestehenden Rollen, Freigaben und Projektregeln gelten weiterhin. Bei Konflikten haben diese Projektregeln Vorrang. Nutze die projektlokalen `studio-*`-Skills nur für passende Aufgaben und die vorhandenen Fachskills weiter. Studio-Hooks werden nicht automatisch ausgeführt.

## Projektvision

Stein & Krone ist ein eigenständiges 3D-Schachspiel mit korrekten Regeln, lesbaren Figuren und Brettfeldern, atmosphärischen Arenen, flüssigen Animationen und moderner Bedienung. Stabilität, messbare Performance und Erweiterbarkeit gehören zur Produktqualität. Weitere Spielmodi nutzen den bestehenden Regelkern. Geplante Features entstehen erst nach Beauftragung. [Projektvision](docs/PROJECT_VISION.md) · [Art Direction](docs/ART_DIRECTION.md)

## Rollen im Projekt

- Die Projektleitung ist der Projektbesitzer. Sie vergibt Aufgaben, entscheidet über den Umfang und genehmigt Änderungen, die eine Freigabe erfordern.
- Der [Manager](agents/MANAGER.md) ist die zentrale Anlaufstelle der Projektleitung. Der Hauptagent arbeitet in dieser Rolle, wählt den Arbeitsmodus und koordiniert die nötigen Übergaben und Prüfungen.
- Der [Entwickler](agents/DEVELOPER.md) setzt Gameplay- und Architekturänderungen um, testet und übergibt den Entwicklungsbericht. Kleine Änderungen darf der Manager selbst in der Entwicklerrolle übernehmen. Bei größeren Aufgaben verantwortet der Entwickler den produktiven Gameplay- und Architekturcode.
- Der [Prüfer](agents/REVIEWER.md) kontrolliert den übergebenen Stand unabhängig und hält Befunde und Prüfbelege fest.
- Der [Technical Artist](agents/TECHNICAL_ARTIST.md) bearbeitet ausdrücklich zugewiesene visuelle Ressourcen und zugehörigen Darstellungscode. Schachregeln und Spielzustand bleiben beim Entwickler.
- Der [Game Designer](agents/GAME_DESIGNER.md) entwickelt prüfbare Spielkonzepte und Spezifikationen für beauftragte Features. Der Entwickler setzt die Spielsysteme um.
- Der [UI Designer](agents/UI_DESIGNER.md) gestaltet Bedienung und zugewiesene UI-Darstellung. Der Entwickler verantwortet die Anbindung an Spielzustand und Spiellogik.
- Der [Asset Creator](agents/ASSET_CREATOR.md) erstellt zugewiesene 3D-Ressourcen und übergibt sie zur Szenenintegration an den Technical Artist. Er verändert keine Gameplay-Systeme.
- Der Prüfer darf seinen Bericht und seine Rollenbeschreibung bearbeiten. Alle Agenten lesen vor jeder Aufgabe ihre Rollenbeschreibung, diese Datei und die zur Aufgabe passenden Projektinformationen. Subagenten übergeben Ergebnisse an den Manager und starten keine weiteren Subagenten.
- Die [Werkzeugübersicht](docs/AGENT_TOOLING.md) enthält den geprüften Verbindungsstand, die rollenspezifische Nutzung und manuelle Einrichtungsschritte. Prüft vor externen Aufrufen die tatsächliche Verfügbarkeit und Freigabe.

## Gemeinsame Entwicklungsregeln

- Frage die Projektleitung vor jeder Änderung kurz nach ihren Vorstellungen und dem gewünschten Ergebnis. Warte auf die Antwort, bevor du die Änderung umsetzt.
- Korrektheit, Stabilität und Qualität haben Vorrang. Verwende ausschließlich APIs, die mit der vorhandenen Godot-Version kompatibel sind. Die Projektversion und der verifizierte lokale Editorstand stehen in der [Architekturübersicht](docs/ARCHITECTURE.md).
- Trenne Spiellogik, Darstellung, Eingaben, Benutzeroberfläche und Datenverwaltung. Die Spiellogik ist die maßgebliche Quelle des Spielzustands. Skins, Animationen und Szenerien dürfen die Schachregeln nicht beeinflussen.
- Baue neue Spielmodi so, dass sie vorhandene Systeme wiederverwenden können. Vermeide unnötige Abhängigkeiten, Code-Duplikate und übertriebene Komplexität. Berücksichtige Performance, Wartbarkeit und Erweiterbarkeit.
- Bewahre funktionierende Features. Vermeide unbegründete Komplettumbauten. Verändere fremde Änderungen nur mit Zustimmung. Externe Abhängigkeiten, Veröffentlichungen und größere Architekturänderungen erfordern die Genehmigung der Projektleitung.
- Führe angemessene [Tests](docs/TESTING.md) durch. Dokumentiere tatsächlich ausgeführte Prüfungen, Ergebnisse und Lücken. Erfinde keine Testergebnisse. Halte wichtige technische Entscheidungen in [DECISIONS.md](docs/DECISIONS.md) fest.

## Entwicklungszyklus

Bei umfangreichen Aufgaben plant der Manager die Schnittstellen und Dateibereiche vorab. Spezialisten dürfen unabhängige Bereiche parallel bearbeiten. Der Manager integriert die Ergebnisse, veranlasst die unabhängige Prüfung und koordiniert bestätigte Korrekturen. Abhängige Arbeiten warten auf ihre Übergabe. Die Phasen Konzept, UI und visuelle Richtung, Asset-Erstellung, Umsetzung, Integration und Prüfung werden nur im erforderlichen Umfang eingesetzt.

1. Der Manager klärt Auftrag und Abnahmekriterien, bestimmt anhand des Risikos den Arbeitsmodus und erteilt bei Bedarf native Codex-Aufträge an `entwickler`, `pruefer`, `technical_artist`, `game_designer`, `ui_designer` oder `asset_creator`. Technische Verbesserungsplanung übernimmt der Manager bei Bedarf selbst.
2. Der Entwickler implementiert und testet den beauftragten Umfang. Er hält die Ergebnisse im [Entwicklungsbericht](reports/DEVELOPMENT_REPORT.md) fest und übergibt sie dem Manager.
3. Der Manager veranlasst die zum Risiko passende Abnahme. Bei wichtigen Änderungen an Schachregeln oder Spielzustand beauftragt er den Prüfer mit einer unabhängigen Prüfung. Deren Nachweise stehen im [Prüfbericht](reports/REVIEW_REPORT.md). Bei visuellen Entwicklungsaufgaben weist er dem Technical Artist einen klaren Umfang zu. Schwierige technische Befunde und Architekturfragen plant der Manager bei Bedarf selbst.
4. Der Manager koordiniert notwendige Korrekturen im genehmigten Umfang und veranlasst die Nachprüfung. Bei wiederholten erfolglosen Korrekturen meldet er den Befund und die Optionen an die Projektleitung. Freigabepflichtige Änderungen genehmigt die Projektleitung vor der Umsetzung.
5. Der Manager meldet der Projektleitung Umsetzung, Agenteneinsatz, ausgeführte Tests, offene Punkte und Abschlussstatus auf Deutsch.

## Abschluss und Übergaben

Eine Aufgabe ist abgeschlossen, wenn Anforderungen und Integration geprüft sind, relevante Tests bestanden wurden, keine bekannten blockierenden Fehler bestehen und vorhandene Funktionen sowie Architektur erhalten bleiben. Prüfe bei Bedarf Performance und die tatsächliche Darstellung im Spiel. Dokumentiere ungeprüfte Bereiche. Beende die Arbeit bei erfüllten Kriterien.

Jeder Agentenauftrag nennt Aufgaben-ID, Ziel, Projektstand, Zuständigkeit und Dateibereich, betroffene Systeme, Einschränkungen, Erfolgskriterien und erwartete Tests. Übergaben nennen Änderungen und Dateien, wichtige Entscheidungen, tatsächliche Testergebnisse, offene Probleme und nächste Schritte. Der Manager kommuniziert mit der Projektleitung auf Deutsch.

Jeder Bericht enthält Aufgaben-ID, Git-Stand, Bearbeitungsstatus und relevante Ergebnisse. Verwende einen Commit-Hash, sobald einer zum geprüften Stand existiert, und weise lokale Abweichungen aus. Fehlt ein Commit, dokumentiere den tatsächlichen Arbeitsstand. Wichtige ältere Berichte können vor dem Ersetzen unter `reports/archive/<Aufgaben-ID>/` gesichert werden.

## Verbindlicher Standard für Spielgefühl und Präsentation

Diese Richtlinien gelten im gesamten Projekt. Prüfe jede neue oder überarbeitete Funktion im laufenden Spiel auf technische Korrektheit, verständliches Feedback und ein hochwertiges Spielgefühl. Orientiere dich an professionell entwickelten Indie- und AAA-Spielen und an der visuellen Identität von Stein & Krone.

- Gestalte Figurenbewegungen und Übergänge mit flüssigem Easing. Setze Overshoot, Bounce und federnde Bewegungen gezielt ein. Gib Bewegungen durch Ausholen, Nachschwingen und nachlaufende Details spürbares Gewicht.
- Gib Spieleraktionen sofort eine klare visuelle Rückmeldung. Verwende kleine Animationen für Klicks, Hover, Auswahl, Ziehen und Ablegen sowie für weitere Bedienaktionen auf den unterstützten Eingabegeräten.
- Kombiniere situationsabhängige Partikel, Licht, Shader, Kamerafahrten, Zoom, dezentes Screen Shake und Klang zu einer zusammenhängenden Reaktion. Setze Leucht-, Verzerrungs-, Auflösungs- und Übergangseffekte dort ein, wo sie den Vorgang verständlicher oder wirkungsvoller machen.
- Synchronisiere Geräusche mit Bewegungen, Treffern und sichtbaren Ereignissen. Nutze dezente Tonhöhenvariation, wenn sich Geräusche oft wiederholen.
- Gestalte Menüs, Zustandswechsel, Zahlen und Fortschrittsanzeigen mit flüssigen, lesbaren Übergängen. Halte wichtige Informationen während der Animation erkennbar.
- Ergänze eigenständig passende Details, wenn sie das Spielgefühl verbessern. Stimme Intensität und Dauer auf den jeweiligen Vorgang ab.

## Umsetzung in Godot 4

- Nutze Godots native Werkzeuge passend zur Aufgabe, insbesondere Tweens, AnimationPlayer, AnimationTree, GPU-Partikel und individuelle Shader.
- Baue Effekte modular und performant. Mache relevante Parameter wie Dauer, Intensität und Partikelmenge über den Inspector konfigurierbar.
- Berücksichtige Einstellungen für reduzierte Animationen, Screen Shake und intensive Lichteffekte. In der reduzierten Darstellung bleiben Bedienung, Spielfortschritt und Rückmeldungen verständlich.
- Prüfe Änderungen an Effekten im Spiel auf Timing, Lesbarkeit und Leistung. Teste bei betroffenen Effekten auch die zugehörigen Einstellungen.
