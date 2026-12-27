# UI-Designsystem · Stein & Krone

## Gestaltung

[art_ui.gd](../art_ui.gd) bündelt die Grundfarben und Stilboxen. Dunkle Flächen mit Gold für Hauptaktionen tragen die Identität. Der Text bleibt auf bewegten Hintergründen lesbar. Die Art Direction beschreibt die Verbindung zur 3D-Szene.

| Token | Einsatz |
| --- | --- |
| `INK` | Grundflächen und Panels |
| `TEXT` | Primäre Beschriftungen |
| `MUTED` | Ergänzende Informationen |
| `GOLD` | Hauptaktionen und Akzente |
| `LINE` | Trennlinien und Konturen |
| `OXIDE` | Warnende oder besondere Akzente |

## Bedienung

- Nutze `ArtUI.dress()` für normale, fokussierte, gedrückte und deaktivierte Schaltflächen. Auswahl braucht zusätzlich ein sichtbares Merkmal.
- Halte Aktionen und Fokus in Dialogen und beim Fortsetzen erreichbar. Berücksichtige Maus, Tastatur und Touch.
- Nutze tatsächliche Schriftbreiten bei der Anordnung der Spielwelt-Auswahl. Prüfe lange Namen, Scrollen und Aktionsgrenzen bei kleinen Fenstern.
- Beachte reduzierte Bewegung. Prüfe bei UI-Änderungen die Größen und Pfade aus [TESTING.md](TESTING.md) im laufenden Spiel.

Die UI zeigt den vom Spiel gelieferten Zustand. Zustandsübergänge und Spielregeln bleiben in den zuständigen Systemen.
