# Performance · Messgrundlage

## Referenz

Die bisherige lokale Referenz ist Windows mit Godot 4.7.1 und RTX 4060. Der Prüfbericht enthält kurze Forward+-Messungen bei 1000 × 700 und einem 60-FPS-Limit. Die gemessenen p50-Bildzeiten lagen bei 16,6–16,7 ms. Das Limit erlaubt keine Aussage zur freien GPU-Leistung. Uhrwerk erreichte nach Figuren-Batching in der unabhängigen Stichprobe 1216 Zeichenaufrufe.

## Arbeitsziele und Prüfung

- Strebe für die Desktop-Spielansicht flüssige 60 FPS an. Eine verbindliche Mindesthardware ist noch nicht festgelegt.
- Vergleiche dieselbe Stellung, Kamera, Auflösung und denselben Renderer. Miss Aufbauzeit, Bildzeiten, Zeichenaufrufe und nach Möglichkeit CPU-, GPU- und Speicherwerte getrennt.
- Prüfe Aufwärmphase, Spezialzüge und wiederholte Skinwechsel. Für Durchsatzmessungen FPS-Limit und VSync dokumentieren. Prüfe Compatibility gesondert, wenn dieser Pfad betroffen ist.
- Bewahre Bildqualität bei Batching und Shaderänderungen. Führe die Tests aus [TESTING.md](TESTING.md) aus und dokumentiere Messstreuung und fehlende Hardware.

Konkrete Nachweise stehen im [Prüfbericht](../reports/REVIEW_REPORT.md). Langzeitwerte und Ergebnisse weiterer Hardware bleiben offen.
