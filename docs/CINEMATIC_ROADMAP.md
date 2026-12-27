# Filmszenen · Entwicklungsplan CIN-038

Die anschließende Qualitätsüberarbeitung für Figuren, Regie, Licht, Materialreaktionen, Klang und Vorbereitung ist in [CIN-039](CINEMATIC_QUALITY_039.md) dokumentiert.

## Auftrag und Ausgangspunkt

Die Projektleitung hat die Umsetzung des großen Filmszenenplans beauftragt. Die zehn Welten, fünf besonderen Ereignisse und sechs Figurenrollen bilden den Gestaltungsrahmen. Die Schachregeln, gespeicherten Partien und Brettmodelle bleiben maßgeblich. Ausgangspunkt ist FIX-037 auf dem lokalen, noch nicht eingecheckten Stand.

Die Inszenierung verwendet die tatsächlichen beteiligten Brettfiguren. Anfang und Rückkehr zeigen die Herkunft. Bei einer Umwandlung endet die Szene mit der gewählten Figur. Kontakt, Klang und Bild bleiben zeitlich verbunden. Überspringen und reduzierte Bewegung müssen jederzeit funktionieren.

## Arbeitsweise

Der Manager koordiniert getrennte Dateibereiche. Der Entwickler verantwortet Zeitsteuerung und Werkzeuge. Der Technical Artist integriert visuelle Ressourcen und Szenen. Der Asset Creator erstellt die Filmgeometrie. Der Prüfer untersucht den integrierten Stand unabhängig. Der Manager prüft Übergaben und führt gezielte Korrekturen zusammen.

Die Uhrwerk-Welt dient als erste Referenz. Jede weitere Welt erhält eigene Bewegungsformen und Raumreaktionen. Die Umsetzung wird in überprüfbaren Paketen übergeben. Neue externe Dienste und Veröffentlichungen sind nicht Bestandteil dieses Auftrags.

## Arbeitspakete

| Paket | Ergebnis und Abnahme | Stand |
| --- | --- | --- |
| 1 · Bestandsaufnahme | Ereignisse, Figurenbindung, Zeitanker, Kamera und vorhandene Messungen erfassen | Ausgangsberichte ausgewertet |
| 2 · Zeitgestaltung | Alle Welten erhalten je Ereignis einen eigenen stetigen Zeitverlauf. Kontakt- und Klanganker bleiben exakt | Implementiert, 50 Zeitverläufe geprüft |
| 3 · Figuren | Uhrwerk-Filmformen erhalten bewegliche Details für sechs Rollen. Originale werden sicher zurückgegeben | Implementiert, Identitätsprüfung bestanden |
| 4 · Filmraum | Uhrwerk erhält ereignisabhängige, sichtbare Raumreaktionen | Implementiert, Bildstichproben bestanden |
| 5 · Weltgestaltung | Die übrigen neun Welten erhalten eigene räumliche Reaktionen für die fünf Ereignisse | Implementiert, 90 Kopflos-Konfigurationen bestanden |
| 6 · Weitere Figuren | Eigenständige räumliche Details für neun Welten und sechs Rollen | Implementiert, 108 Detailfälle bestanden |
| 7 · Klang | Welt- und ereignisbezogene Klangverläufe mit abgestimmtem Kontakt | 100 WAV-Dateien technisch geprüft, Hörabnahme offen |
| 8 · Kamera und Licht | Freie, ruhige Sicht auf Handlung und Rückkehr. Lichtoptionen bleiben wirksam | Framing und Bildstichproben geprüft, Sichtlinien für Uhrwerk und Astral geprüft |
| 9 · Szenenlabor | Separate Vorschau mit Zeitsteuerung, Welt- und Ereigniswahl sowie Bildaufnahme | Implementiert, Kopflos-Prüfung bestanden |
| 10 · Integration | Prüfen der Originalfiguren, Umwandlung, Abbruch, Menüs und gespeicherten Partien | Regressionen und wiederholte Freigabe bestanden |
| 11 · Performance | Aufbau und Bildzeiten messen sowie Ressourcenfreigabe prüfen | Gemessen, Kaltstart mit Einschränkung |
| 12 · Abnahme | Bildproben, gezielte Regressionen und offene Grenzen dokumentieren | Dokumentiert in Entwicklungs- und Prüfbericht |

## Prüfmatrix

Für jede Welt werden Rochade, Umwandlung, Turmschlag, Damenschlag und Matt geprüft. Die Rollenprüfung umfasst Bauer, Springer, Läufer, Turm, Dame und König. Nicht jede Kombination entspricht einem legalen Zug. Für die Spielintegration kommen legale Referenzstellungen zum Einsatz.

- Originalfigur, Verwandlung und Rückkehr bleiben lesbar.
- Kontakt und Klanganker stimmen überein. Zeitliches Abtasten ergibt dieselbe Pose unabhängig von der Abspielrichtung.
- Kamera und Effekte verdecken die Hauptaktion nicht. Bildproben ergänzen geometrische Prüfungen.
- Überspringen, Menüwechsel und reduzierte Bewegung geben Ressourcen und Figuren korrekt zurück.
- Die beiden Renderverfahren werden bei festgehaltener Auflösung und Bildbegrenzung geprüft. Kalte und warme Starts werden getrennt erfasst.
- Klangdateien werden auf Dauer, Pegel und Synchronisation geprüft. Die subjektive Hörwirkung benötigt eine Hörprobe.

## Weitere Ideen nach der Kernabnahme

Ein Filmarchiv, eine Wiederholung ausgewählter Züge und zusätzliche Kameraauswahl benötigen eigene Produktentscheidungen und gegebenenfalls neue UI- und Speicherfunktionen. Der Manager bewertet sie nach der Kernabnahme anhand von Nutzen, Aufwand und bestehenden Schnittstellen. Das Szenenlabor bleibt ein lokales Entwicklungswerkzeug.

## Gestaltungsgrundlagen

Die Animation setzt auf klar lesbare Ausgangsposen, Ausholen, unterschiedlich schnelle Hauptbewegungen und versetzten Nachlauf. Die Bewegung der Umgebung unterstützt den Kontakt und die Rückkehr der Originalfiguren. Die Zeitverläufe lassen sich ohne vorherige Simulationsschritte abtasten. So bleiben Pause, Sprung und Abbruch reproduzierbar.

Diese Entscheidungen orientieren sich an den [Animationsprinzipien von Walt Disney Animation Studios](https://disneyanimation.com/process/animation/) und der Übersicht zu [Timing und überlappender Bewegung von Microsoft](https://learn.microsoft.com/en-us/windows/win32/lwef/animation-principles). Für die Ladezeit berücksichtigt die Prüfung Godots Hinweise zu [Rucklern bei der Darstellung](https://docs.godotengine.org/en/4.7/tutorials/rendering/jitter_stutter.html). Die tatsächliche Bildwirkung muss im Spiel bewertet werden.

## Bildideen der Welten

| Welt | Bewegung und Raumreaktion |
| --- | --- |
| Stein | Mineralplatten schichten sich zum Golem. Gesteinslagen öffnen sich entlang der Fugen und setzen sich zeitversetzt wieder. |
| Verwunschener Wald | Wurzeln folgen gebogenen Bahnen. Hängende Samenkapseln öffnen ihre Hälften nacheinander. |
| Vulkanschmiede | Gussformen und Kühlplatten klappen auf. Der Pressvorgang wird durch eine laufende Schmelzspur begleitet. |
| Wintergarten | Gefaltete Glasblätter öffnen sich in Wellen. Eisrippen reagieren nach dem Kontakt mit Verzögerung. |
| Uhrwerk | Hemmung, Zahnräder und Schlitten greifen ineinander. Die Mechanik holt aus, schließt und schwingt zurück. |
| Korallenriff | Strömungen biegen die Bewegungsbahn. Verankerte Korallenfächer öffnen sich in Richtung der Druckwelle. |
| Sternenobservatorium | Figuren und Armillarringe folgen getrennten Bahnen. Die nahen Meridiane drehen sich zur Handlung. |
| Kaiserporzellan | Flügelformen führen den Zug. Bemalte Schirme öffnen oder schließen sich entlang ihrer Scharniere. |
| Jadepalast | Siegel gleiten in Fassungen. Die Reaktion wandert über angehobene Terrassenfelder. |
| Polarlicht | Gebogene Lichtbahnen folgen dem Zug. Ein gezackter Eisrand und gefaltete Bänder reagieren auf den Kontakt. |
