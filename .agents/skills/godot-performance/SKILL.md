---
name: godot-performance
description: Miss und untersuche Godot-Ladezeiten, Bildzeiten und Renderingkosten für Stein & Krone.
---

# Godot-Performance

Der Prüfer führt unabhängige Messungen aus. Entwickler und Technical Artist bearbeiten bestätigte Ursachen in ihren Bereichen. Lies docs/TESTING.md und den letzten Prüfbericht.

- Wähle eine reproduzierbare Stellung, denselben Skin und dieselbe Kamera. Protokolliere Godot-Version, Hardware, Renderer, Auflösung, VSync, FPS-Limit und Aufwärmzeit.
- Miss Aufbauzeit, Drawcalls und Framezeiten getrennt. Ein 60-FPS-Limit zeigt keine GPU-Reserve. Nutze Godot-Profiler und verfügbare Renderzähler für die Ursachenanalyse.
- Prüfe nach Skinwechseln auch Knoten- und Ressourcenzahlen sowie sauberes Beenden. Bühnenaufbau und nachgeladene Arenaräume können unterschiedliche Spitzen verursachen.
- Bei Änderungen an Figuren-Batches vergleiche Bilder und Posen. Führe tests/visual/batch_pose.gd und tests/visual/promotion_reset.gd headless aus. Prüfe anschließend echte Ereignisse im Spiel.
- Berichte Messstreuung und Grenzen. Frühere Kurztests auf einer RTX 4060 zeigten hohe Drawcall-Zahlen bei Uhrwerk trotz 60 FPS.
