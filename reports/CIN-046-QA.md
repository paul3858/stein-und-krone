# CIN-046 · Unabhängige Prüfung

Stand 24.12.2026, lokaler Arbeitsstand ohne Git-Commit. Gezielte Nachprüfung nach Integration.

## Status

**Technische Prüfungen freigegeben.** Die ursprüngliche Uhrwerk-Materialerwartung widersprach DEC-034. Nach Anpassung auf den Erhalt der Originalmaterialien bestehen Transfer und Factory erneut. Sichtprüfung und Leistungsbewertung bleiben auf die genannten Stichproben begrenzt.

## Nachweise

Godot 4.7.1, Windows, NVIDIA RTX 4060. Headless mit getrennten Benutzerverzeichnissen, sofern nicht anders angegeben.

| Prüfung | Ergebnis |
| --- | --- |
| review_action_rhythm | 50 Fälle, 0 Fehler |
| film_framing_test | 1.350 Posen, 0 Fehler |
| film_identity_model_test | 120 Fälle, 0 Fehler |
| clockwork_action_motion_test | 5 Ereignisse, 0 Fehler |
| film_runtime_quality_test | 0 Fehler |
| film_guardian_test_b | 30 Modelle, 0 Fehler |
| guardian_sculpture_a_test | 60 Instanzen, 0 Fehler |
| review_director | 15 Fälle, 0 Fehler |
| film_action_clearance_cin039 | 1.020 Stichproben, grafisch 0 Fehler |
| film_direction_cin039 | 16.050 Frames, headless 0 Fehler |
| film_trajectory_qa041 | 60.000 Stichproben, 0 Fehler |
| film_regie_audio_art040 | 50 Fälle, 0 Fehler |
| review_audio | 50 verschiedene Streams, 0 Fehler |
| film_camera_batch_test | Compatibility grafisch, 0 Fehler |
| camera_visibility_fix036 | Compatibility grafisch, 36.900 Stichproben, schlechtester Sichtwert 1,0 |
| original_transfer_test | Nachprüfung 120 Fälle, 0 Fehler |
| review_action_factory | Nachprüfung 120 echte Figurenmodelle, 10 Matches, 0 Fehler |
| review_worlds | Nachprüfung 140 Fälle, 10 Geometriesignaturen, 0 Fehler |

Echte Spielpfade mit Compatibility bei 1280 × 800 und deaktiviertem VSync geprüft. Uhrwerk-Damenschlag, Wald-Turmschlag und nach der Waffenintegration Jade-Damenschlag als PNG-Stichproben geöffnet. In Jade sind Waffe und Kontakt sichtbar. Einzelne helle Flächen wirken sehr hell. In der Wald-Stichprobe verdeckt die Wurzelgeometrie beim Rückweg teilweise die Figuren. Die Kamera-Sichtprüfung meldet dabei keinen technischen Sichtverlust. Nach der Waffenintegration erneut grafisch 36.900 Sichtproben und 1.020 Action-Clearance-Proben bestanden. Die Stichproben erlauben keine vollständige ästhetische oder akustische Abnahme aller Szenen.

Bei paralleler Entwicklung ergaben die beiden kurzen Grafikläufe für Uhrwerk 26,1 ms p95 und 735 ms Maximum inklusive Vorbereitung sowie für Wald 38,8 ms p95 und 86 ms Maximum. Die Messung enthält Aufbau und parallele Last. Sie ist kein isolierter Vorher-nachher-Vergleich und belegt keine allgemeine Bildrate.
