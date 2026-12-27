extends RefCounted
## Zusätzliche, in Aktionskoordinaten komponierte Posen und Kamerafahrten.
## Zeilen stehen in der Reihenfolge Rochade, Umwandlung, Turmschlag,
## Damenschlag, Matt. Bewegung ist (vorwärts, seitlich, Höhe), Kamera ist
## (Bild rechts, Bild oben, Abstand). Je Zeile folgen Ausholen, Kontakt,
## Nachlauf, Kamera beim Ausholen, am Kontakt und beim Ausklang, Licht.

const EVENTS := {"castle": 0, "promotion": 1, "capture_rook": 2, "capture_queen": 3, "mate": 4}
const TRACKS := {
	"stone": [
		# Zwei versetzte Steinlager, aufeinander abgestützt.
		[Vector3(-0.25,-0.36,-0.10), Vector3(0.06,0.08,0.04), Vector3(0.16,0.27,0.12), Vector3(-0.85,0.22,0.35), Vector3(0.22,-0.32,-0.32), Vector3(0.68,0.16,0.28), Vector3(-0.10,0.28,-0.04)],
		# Der Kern hebt sich senkrecht aus seiner Verdichtung.
		[Vector3(-0.10,0.07,-0.24), Vector3(0.03,0,0.13), Vector3(0.08,-0.06,0.22), Vector3(0.45,-0.32,0.42), Vector3(-0.26,0.42,-0.50), Vector3(-0.36,0.33,0.31), Vector3(-0.16,0.33,-0.08)],
		# Kurzer Druckstoß entlang einer Bruchfuge.
		[Vector3(-0.39,0.02,-0.20), Vector3(0.08,0,-0.04), Vector3(-0.21,-0.06,0.06), Vector3(-0.56,-0.17,0.54), Vector3(0.40,-0.28,-0.60), Vector3(-0.24,0.08,0.38), Vector3(-0.22,0.40,-0.12)],
		# Schwerer Bogen mit seitlichem Nachschlag.
		[Vector3(-0.30,-0.46,-0.08), Vector3(0.11,0.06,0), Vector3(0.18,0.37,0.09), Vector3(-0.94,0.09,0.43), Vector3(0.63,-0.29,-0.48), Vector3(0.73,0.18,0.35), Vector3(-0.18,0.46,-0.09)],
		# Das Gewölbe senkt sich nach dem letzten Druck.
		[Vector3(-0.22,0.15,-0.22), Vector3(0.04,0,0.04), Vector3(0.10,-0.18,0.11), Vector3(0.70,-0.34,0.40), Vector3(-0.39,-0.25,-0.55), Vector3(-0.60,0.28,0.33), Vector3(-0.12,0.36,-0.06)],
	],
	"forest": [
		# Verzweigte Wurzeln ziehen die beiden Figuren umeinander.
		[Vector3(-0.16,0.47,-0.04), Vector3(0.03,-0.12,0.05), Vector3(0.09,-0.40,0.07), Vector3(0.87,0.12,0.25), Vector3(-0.54,0.18,-0.34), Vector3(-0.80,0.25,0.27), Vector3(0.08,0.22,-0.05)],
		# Aufrollen einer Knospe und Öffnen nach oben.
		[Vector3(-0.12,-0.32,-0.17), Vector3(0.02,0.05,0.18), Vector3(0.10,0.30,0.15), Vector3(-0.71,-0.27,0.33), Vector3(0.57,0.40,-0.35), Vector3(0.48,0.31,0.20), Vector3(0.02,0.30,-0.02)],
		# Ein federnder Ast schlägt quer und schwingt zurück.
		[Vector3(-0.27,-0.55,-0.03), Vector3(0.07,0.04,0.06), Vector3(-0.08,0.41,0.09), Vector3(0.97,-0.06,0.42), Vector3(-0.62,-0.13,-0.39), Vector3(-0.78,0.11,0.21), Vector3(-0.13,0.34,0.02)],
		# Der Stamm dreht, die Krone folgt erst nach dem Kontakt.
		[Vector3(-0.22,0.48,-0.10), Vector3(0.09,-0.05,0.03), Vector3(0.05,-0.46,0.17), Vector3(-0.91,0.20,0.36), Vector3(0.76,-0.22,-0.40), Vector3(0.82,0.31,0.33), Vector3(0.02,0.38,-0.04)],
		# Die Wurzeln spannen sich und lösen sich in einer Welle.
		[Vector3(-0.16,-0.28,-0.11), Vector3(0.04,0.04,0.09), Vector3(0.15,0.23,0.13), Vector3(-0.64,0.24,0.35), Vector3(0.37,-0.26,-0.44), Vector3(0.60,0.28,0.24), Vector3(-0.03,0.31,-0.06)],
	],
	"forge": [
		# Gegenläufige Pressen öffnen die Bahn.
		[Vector3(-0.29,0.21,-0.15), Vector3(0.08,-0.05,0.01), Vector3(-0.12,-0.28,0.08), Vector3(0.76,-0.27,0.37), Vector3(-0.44,-0.34,-0.51), Vector3(-0.70,0.17,0.31), Vector3(-0.16,0.40,-0.09)],
		# Flüssiges Metall steigt im senkrechten Guss auf.
		[Vector3(-0.10,-0.03,-0.25), Vector3(0.03,0,0.19), Vector3(0.08,0.03,0.24), Vector3(-0.47,-0.39,0.48), Vector3(0.36,0.44,-0.54), Vector3(0.28,0.29,0.26), Vector3(-0.19,0.47,-0.08)],
		# Kompression, kurzer Presshub, mechanischer Rückstoß.
		[Vector3(-0.42,0.04,-0.23), Vector3(0.10,0,-0.05), Vector3(-0.25,0.04,0.10), Vector3(-0.65,-0.35,0.49), Vector3(0.54,-0.34,-0.58), Vector3(-0.38,0.19,0.32), Vector3(-0.25,0.50,-0.13)],
		# Glutbogen mit nachlaufender Schlacke.
		[Vector3(-0.32,0.40,-0.14), Vector3(0.10,-0.03,0.02), Vector3(0.13,-0.43,0.17), Vector3(-0.96,0.14,0.36), Vector3(0.72,-0.31,-0.50), Vector3(0.83,0.23,0.35), Vector3(-0.21,0.53,-0.11)],
		# Der Ofen schließt mit gedämpfter Gegenbewegung.
		[Vector3(-0.26,-0.17,-0.16), Vector3(0.07,0.02,0.03), Vector3(-0.12,0.12,0.13), Vector3(0.61,-0.30,0.42), Vector3(-0.40,-0.25,-0.48), Vector3(-0.57,0.23,0.28), Vector3(-0.18,0.43,-0.10)],
	],
	"winter": [
		# Zwei Kufen gleiten auf versetzten Ebenen.
		[Vector3(-0.20,0.42,0.04), Vector3(0.03,-0.08,0.03), Vector3(0.11,-0.33,0.06), Vector3(-0.82,0.15,0.28), Vector3(0.49,0.08,-0.34), Vector3(0.73,0.20,0.25), Vector3(0.03,0.25,-0.03)],
		# Kristall wächst in einem raschen zweiten Schub.
		[Vector3(-0.13,0.22,-0.15), Vector3(0.04,-0.03,0.17), Vector3(0.04,-0.15,0.21), Vector3(0.64,-0.31,0.43), Vector3(-0.48,0.43,-0.42), Vector3(-0.48,0.28,0.23), Vector3(0.02,0.38,-0.07)],
		# Gleiten, Anschlag und spröder Rückprall.
		[Vector3(-0.27,0.43,0.01), Vector3(0.07,0.01,0.03), Vector3(-0.18,-0.22,0.13), Vector3(-0.83,0.07,0.39), Vector3(0.56,-0.22,-0.44), Vector3(-0.61,0.14,0.25), Vector3(-0.07,0.42,-0.07)],
		# Die Kante zieht einen weiten Bogen durch den Frost.
		[Vector3(-0.23,-0.52,0.04), Vector3(0.08,0.02,0.04), Vector3(0.13,0.41,0.10), Vector3(0.90,0.18,0.36), Vector3(-0.75,-0.16,-0.45), Vector3(-0.80,0.24,0.29), Vector3(0.02,0.39,-0.05)],
		# Flächen falten sich zur ruhigen Eiskrone.
		[Vector3(-0.18,-0.19,-0.17), Vector3(0.03,0.01,0.08), Vector3(0.09,0.17,0.14), Vector3(-0.55,-0.25,0.39), Vector3(0.33,-0.27,-0.47), Vector3(0.55,0.24,0.27), Vector3(0.01,0.36,-0.06)],
	],
	"clockwork": [
		# Die zweite Bewegung greift in die erste ein.
		[Vector3(-0.21,-0.28,-0.08), Vector3(0.05,0.06,0.02), Vector3(-0.08,0.32,0.10), Vector3(-0.83,0.08,0.37), Vector3(0.54,-0.23,-0.43), Vector3(0.76,0.19,0.27), Vector3(-0.10,0.31,-0.04)],
		# Aufziehen, Entsperren, stufenweises Ausfahren.
		[Vector3(-0.18,0.12,-0.21), Vector3(0.05,-0.04,0.17), Vector3(-0.06,0.18,0.23), Vector3(0.58,-0.34,0.42), Vector3(-0.41,0.38,-0.52), Vector3(-0.43,0.28,0.32), Vector3(-0.12,0.41,-0.09)],
		# Kurzer Hub mit sichtbarem Rücklauf des Schlittens.
		[Vector3(-0.38,-0.02,-0.19), Vector3(0.08,0,-0.01), Vector3(-0.27,0.02,0.05), Vector3(-0.62,-0.24,0.48), Vector3(0.48,-0.31,-0.55), Vector3(-0.36,0.14,0.33), Vector3(-0.20,0.47,-0.10)],
		# Zwei Zahnstufen übertragen die Drehung.
		[Vector3(-0.31,-0.43,-0.08), Vector3(0.10,0.02,0.03), Vector3(0.11,0.39,0.11), Vector3(-0.90,0.17,0.39), Vector3(0.67,-0.23,-0.50), Vector3(0.80,0.21,0.30), Vector3(-0.13,0.45,-0.10)],
		# Die Hemmung hält, dann fällt der letzte Zahn ein.
		[Vector3(-0.22,0.15,-0.17), Vector3(0.06,-0.02,0.06), Vector3(-0.13,-0.16,0.13), Vector3(0.66,-0.31,0.39), Vector3(-0.52,-0.25,-0.51), Vector3(-0.58,0.22,0.28), Vector3(-0.17,0.41,-0.07)],
	],
	"coral": [
		# Gegenströmungen wickeln sich um die Figuren.
		[Vector3(-0.14,-0.49,0.12), Vector3(0.03,0.09,0.04), Vector3(0.08,0.45,0.16), Vector3(-0.86,0.24,0.30), Vector3(0.60,0.12,-0.34), Vector3(0.79,-0.08,0.26), Vector3(0.08,0.23,-0.04)],
		# Eine Kolonie entfaltet sich vom Fuß zur Krone.
		[Vector3(-0.10,0.32,-0.16), Vector3(0.02,-0.05,0.19), Vector3(0.09,-0.34,0.23), Vector3(0.76,-0.18,0.37), Vector3(-0.49,0.39,-0.38), Vector3(-0.48,0.24,0.25), Vector3(0.10,0.32,-0.02)],
		# Druckwelle statt starrem Aufprall.
		[Vector3(-0.24,0.50,0.04), Vector3(0.06,-0.02,0.08), Vector3(-0.06,-0.43,0.15), Vector3(0.95,0.12,0.35), Vector3(-0.60,-0.12,-0.40), Vector3(-0.71,0.19,0.24), Vector3(0.03,0.36,-0.04)],
		# Die Form rollt mit einer tiefen, seitlichen Welle.
		[Vector3(-0.20,0.55,0.09), Vector3(0.08,-0.04,0.07), Vector3(0.09,-0.52,0.18), Vector3(-0.98,0.22,0.32), Vector3(0.72,0.04,-0.39), Vector3(0.85,-0.06,0.26), Vector3(0.06,0.41,-0.04)],
		# Eine langsame Rückströmung zieht den Raum zusammen.
		[Vector3(-0.17,-0.32,0.08), Vector3(0.04,0.04,0.13), Vector3(0.10,0.33,0.18), Vector3(0.66,-0.20,0.35), Vector3(-0.44,0.15,-0.42), Vector3(-0.58,0.02,0.27), Vector3(0.07,0.34,-0.03)],
	],
	"astral": [
		# Verschobene Umlaufbahnen treffen sich am Knoten.
		[Vector3(-0.19,0.43,0.22), Vector3(0.04,-0.06,0.06), Vector3(0.12,-0.40,0.19), Vector3(-0.83,0.36,0.33), Vector3(0.53,0.19,-0.45), Vector3(0.73,0.30,0.22), Vector3(0.04,0.31,-0.02)],
		# Das Zentrum zündet unter einer steigenden Spirale.
		[Vector3(-0.13,-0.35,-0.18), Vector3(0.02,0.05,0.23), Vector3(0.09,0.32,0.27), Vector3(0.67,-0.38,0.43), Vector3(-0.53,0.50,-0.40), Vector3(-0.43,0.32,0.23), Vector3(0.06,0.40,-0.04)],
		# Kurzer Bahnschnitt mit tangentialem Auslauf.
		[Vector3(-0.24,-0.52,0.16), Vector3(0.07,0.01,0.08), Vector3(-0.12,0.43,0.20), Vector3(0.88,0.31,0.34), Vector3(-0.62,-0.02,-0.43), Vector3(-0.72,0.35,0.26), Vector3(0.01,0.37,-0.03)],
		# Eklipse mit großer seitlicher Drehung.
		[Vector3(-0.22,0.57,0.17), Vector3(0.09,-0.03,0.12), Vector3(0.13,-0.49,0.22), Vector3(-0.97,0.30,0.35), Vector3(0.75,0.11,-0.43), Vector3(0.88,0.31,0.23), Vector3(0.06,0.47,-0.04)],
		# Die Bahnen schließen sich im Meridian.
		[Vector3(-0.17,0.39,0.15), Vector3(0.04,-0.02,0.10), Vector3(0.09,-0.32,0.16), Vector3(-0.67,0.31,0.38), Vector3(0.41,0.15,-0.46), Vector3(0.58,0.27,0.26), Vector3(0.03,0.36,-0.03)],
	],
	"porcelain": [
		# Zwei geführte Bögen kreuzen sich wie bemalte Bänder.
		[Vector3(-0.17,0.39,0.06), Vector3(0.04,-0.05,0.05), Vector3(0.08,-0.31,0.10), Vector3(0.79,0.12,0.32), Vector3(-0.49,0.07,-0.37), Vector3(-0.70,0.21,0.24), Vector3(0.04,0.27,-0.03)],
		# Die Glasur öffnet sich in Schichten.
		[Vector3(-0.12,-0.21,-0.18), Vector3(0.02,0.02,0.19), Vector3(0.07,0.23,0.20), Vector3(-0.63,-0.30,0.38), Vector3(0.42,0.42,-0.43), Vector3(0.46,0.26,0.23), Vector3(0.03,0.33,-0.04)],
		# Präziser Anschlag mit kurzer Glockenschwingung.
		[Vector3(-0.28,-0.35,0.02), Vector3(0.07,0.01,0.03), Vector3(-0.12,0.27,0.08), Vector3(-0.79,0.05,0.39), Vector3(0.51,-0.14,-0.41), Vector3(-0.63,0.19,0.22), Vector3(-0.05,0.39,-0.05)],
		# Ein langer Bogen, dann zurücklaufende Schwingung.
		[Vector3(-0.23,0.47,0.03), Vector3(0.08,-0.02,0.03), Vector3(0.11,-0.39,0.12), Vector3(-0.91,0.15,0.33), Vector3(0.67,-0.12,-0.40), Vector3(0.79,0.22,0.26), Vector3(0.03,0.41,-0.04)],
		# Die Schale richtet sich nach dem leisen Ausklang auf.
		[Vector3(-0.17,-0.28,-0.08), Vector3(0.04,0.01,0.07), Vector3(0.07,0.23,0.13), Vector3(-0.58,0.20,0.36), Vector3(0.37,-0.12,-0.42), Vector3(0.51,0.25,0.23), Vector3(0.03,0.33,-0.04)],
	],
	"jade": [
		# Zwei Siegel drehen in entgegengesetzte Rastungen.
		[Vector3(-0.23,-0.30,-0.09), Vector3(0.04,0.04,0.03), Vector3(-0.08,0.33,0.10), Vector3(-0.77,0.16,0.35), Vector3(0.51,-0.26,-0.41), Vector3(0.69,0.21,0.28), Vector3(-0.11,0.29,-0.05)],
		# Der eingesetzte Kern steigt durch die Fassung.
		[Vector3(-0.14,0.11,-0.22), Vector3(0.03,0,0.17), Vector3(0.05,-0.08,0.21), Vector3(0.49,-0.32,0.39), Vector3(-0.35,0.42,-0.46), Vector3(-0.39,0.29,0.25), Vector3(-0.12,0.37,-0.06)],
		# Der Stempel setzt hart auf und löst sich.
		[Vector3(-0.38,0.01,-0.21), Vector3(0.08,0,-0.04), Vector3(-0.24,0.03,0.08), Vector3(-0.58,-0.32,0.44), Vector3(0.48,-0.29,-0.51), Vector3(-0.34,0.16,0.29), Vector3(-0.19,0.43,-0.10)],
		# Die eingeritzten Ringe laufen dem Schnitt nach.
		[Vector3(-0.28,-0.42,-0.08), Vector3(0.09,0.03,0.02), Vector3(0.09,0.37,0.13), Vector3(-0.84,0.17,0.35), Vector3(0.64,-0.22,-0.47), Vector3(0.73,0.24,0.27), Vector3(-0.12,0.43,-0.08)],
		# Die Form verriegelt sich mit einer doppelten Setzung.
		[Vector3(-0.24,0.17,-0.18), Vector3(0.05,-0.02,0.05), Vector3(-0.13,-0.19,0.12), Vector3(0.62,-0.29,0.38), Vector3(-0.42,-0.23,-0.49), Vector3(-0.54,0.22,0.26), Vector3(-0.12,0.38,-0.08)],
	],
	"aurora": [
		# Gegenläufige Lichtbänder verbinden die Partner.
		[Vector3(-0.17,0.43,0.12), Vector3(0.03,-0.06,0.06), Vector3(0.10,-0.39,0.15), Vector3(0.84,0.24,0.31), Vector3(-0.53,0.11,-0.37), Vector3(-0.73,0.27,0.24), Vector3(0.06,0.29,-0.03)],
		# Licht steigt in einer gefalteten Säule auf.
		[Vector3(-0.11,-0.29,-0.16), Vector3(0.02,0.03,0.20), Vector3(0.08,0.26,0.23), Vector3(-0.66,-0.31,0.40), Vector3(0.44,0.45,-0.44), Vector3(0.45,0.30,0.24), Vector3(0.04,0.35,-0.04)],
		# Eine kurze Entladung zieht schräg durch den Raum.
		[Vector3(-0.28,0.48,0.06), Vector3(0.07,-0.01,0.07), Vector3(-0.09,-0.40,0.15), Vector3(0.91,0.18,0.36), Vector3(-0.62,-0.06,-0.40), Vector3(-0.70,0.20,0.24), Vector3(0.03,0.40,-0.04)],
		# Das Polarband schlägt in einer breiten Welle um.
		[Vector3(-0.21,0.53,0.10), Vector3(0.08,-0.03,0.07), Vector3(0.11,-0.48,0.17), Vector3(-0.95,0.23,0.33), Vector3(0.72,0.05,-0.41), Vector3(0.84,0.10,0.26), Vector3(0.05,0.43,-0.04)],
		# Geladene Stränge ziehen sich in die Krone zurück.
		[Vector3(-0.17,-0.34,0.09), Vector3(0.04,0.04,0.13), Vector3(0.10,0.32,0.18), Vector3(-0.64,-0.21,0.35), Vector3(0.43,0.13,-0.43), Vector3(0.56,0.08,0.25), Vector3(0.05,0.35,-0.03)],
	],
}

## Individuelle Zeitpunkte für Ausholen, Nachlauf nach Kontakt und Ruhe.
## Die vierte Komponente gibt die seitliche Auslenkung auf dem Weg zum Kontakt
## an. So bleiben auch die Zwischenposen und Beschleunigungen je Film eigen.
const PHRASING := {
	"stone": [Vector4(0.40,0.07,0.88,0.16), Vector4(0.42,0.12,0.94,-0.10),
		Vector4(0.40,0.05,0.87,0.04), Vector4(0.41,0.10,0.95,0.22), Vector4(0.40,0.08,0.90,-0.14)],
	"forest": [Vector4(0.35,0.14,0.96,-0.27), Vector4(0.37,0.15,0.97,0.20),
		Vector4(0.36,0.11,0.93,0.34), Vector4(0.38,0.15,0.97,-0.37), Vector4(0.35,0.13,0.95,0.20)],
	"forge": [Vector4(0.41,0.06,0.87,-0.12), Vector4(0.42,0.09,0.92,0.03),
		Vector4(0.42,0.045,0.86,0.08), Vector4(0.41,0.07,0.90,-0.24), Vector4(0.42,0.055,0.87,0.12)],
	"winter": [Vector4(0.36,0.09,0.93,0.23), Vector4(0.40,0.12,0.95,-0.08),
		Vector4(0.35,0.06,0.91,-0.19), Vector4(0.36,0.11,0.96,0.32), Vector4(0.39,0.09,0.94,-0.17)],
	"clockwork": [Vector4(0.39,0.07,0.89,0.20), Vector4(0.41,0.10,0.93,-0.05),
		Vector4(0.42,0.05,0.87,-0.07), Vector4(0.40,0.08,0.92,0.28), Vector4(0.41,0.06,0.89,-0.18)],
	"coral": [Vector4(0.34,0.15,0.97,0.30), Vector4(0.36,0.14,0.95,-0.19),
		Vector4(0.35,0.13,0.96,-0.30), Vector4(0.34,0.16,0.97,0.37), Vector4(0.37,0.14,0.96,0.16)],
	"astral": [Vector4(0.37,0.12,0.95,-0.25), Vector4(0.39,0.14,0.97,0.15),
		Vector4(0.36,0.09,0.93,-0.31), Vector4(0.35,0.13,0.97,0.36), Vector4(0.38,0.12,0.95,-0.20)],
	"porcelain": [Vector4(0.38,0.10,0.95,0.23), Vector4(0.40,0.12,0.96,-0.09),
		Vector4(0.37,0.07,0.91,-0.19), Vector4(0.38,0.11,0.96,0.28), Vector4(0.39,0.10,0.94,-0.15)],
	"jade": [Vector4(0.40,0.07,0.90,0.18), Vector4(0.42,0.10,0.93,-0.06),
		Vector4(0.41,0.05,0.87,0.02), Vector4(0.40,0.08,0.92,0.24), Vector4(0.42,0.06,0.89,-0.16)],
	"aurora": [Vector4(0.35,0.14,0.96,-0.24), Vector4(0.38,0.15,0.97,0.15),
		Vector4(0.36,0.11,0.94,0.28), Vector4(0.34,0.16,0.97,-0.36), Vector4(0.37,0.13,0.96,0.21)],
}

## Unterschiedliche Bahnen der Materialien durch den Raum. Die Werte steuern
## den Vorlauf und die Höhe des Bogenpunkts zwischen Ausholen und Kontakt.
const ARC_SHAPES := {
	"stone": Vector2(0.10,-0.03), "forest": Vector2(-0.02,0.15),
	"forge": Vector2(0.13,-0.04), "winter": Vector2(0.05,0.13),
	"clockwork": Vector2(0.12,0.01), "coral": Vector2(-0.04,0.12),
	"astral": Vector2(0.01,0.20), "porcelain": Vector2(0.02,0.14),
	"jade": Vector2(0.11,-0.02), "aurora": Vector2(-0.01,0.18),
}

## Drehung um die Hochachse bei Ausholen, Kontakt und Rücklauf sowie
## Seitenneigung. Die vier Werte sind Winkel in Radiant.
const TURNS := {
	"stone": [Vector4(0.38,0.12,-0.27,0.19), Vector4(-0.19,0.14,0.16,-0.08),
		Vector4(0.20,-0.07,-0.14,0.15), Vector4(0.69,-0.22,-0.50,0.34), Vector4(-0.31,0.10,0.24,-0.17)],
	"forest": [Vector4(-0.65,0.18,0.46,-0.29), Vector4(0.45,-0.21,-0.38,0.21),
		Vector4(0.73,-0.26,-0.57,0.32), Vector4(-0.83,0.28,0.61,-0.38), Vector4(0.52,-0.18,-0.42,0.24)],
	"forge": [Vector4(-0.25,0.12,0.22,-0.18), Vector4(0.17,-0.10,-0.15,0.05),
		Vector4(-0.14,0.06,0.16,-0.09), Vector4(-0.58,0.21,0.39,-0.26), Vector4(0.34,-0.11,-0.24,0.18)],
	"winter": [Vector4(-0.55,0.13,0.35,-0.26), Vector4(0.33,-0.15,-0.26,0.17),
		Vector4(-0.48,0.18,0.36,-0.26), Vector4(0.78,-0.22,-0.56,0.39), Vector4(0.37,-0.11,-0.29,0.22)],
	"clockwork": [Vector4(0.44,-0.16,-0.29,0.20), Vector4(-0.25,0.11,0.22,-0.11),
		Vector4(-0.22,0.09,0.21,-0.16), Vector4(0.65,-0.24,-0.49,0.32), Vector4(-0.39,0.13,0.28,-0.18)],
	"coral": [Vector4(0.70,-0.21,-0.55,0.35), Vector4(-0.39,0.17,0.48,-0.23),
		Vector4(-0.68,0.23,0.55,-0.36), Vector4(0.91,-0.31,-0.68,0.44), Vector4(0.50,-0.16,-0.40,0.28)],
	"astral": [Vector4(-0.61,0.20,0.49,-0.32), Vector4(0.53,-0.24,-0.47,0.25),
		Vector4(0.74,-0.25,-0.54,0.37), Vector4(-0.96,0.29,0.73,-0.44), Vector4(-0.58,0.19,0.47,-0.31)],
	"porcelain": [Vector4(-0.49,0.16,0.40,-0.24), Vector4(0.37,-0.18,-0.33,0.18),
		Vector4(0.46,-0.14,-0.38,0.22), Vector4(-0.73,0.23,0.54,-0.35), Vector4(0.43,-0.15,-0.32,0.21)],
	"jade": [Vector4(0.43,-0.15,-0.32,0.19), Vector4(-0.21,0.13,0.21,-0.10),
		Vector4(-0.18,0.07,0.15,-0.09), Vector4(0.59,-0.19,-0.44,0.29), Vector4(-0.35,0.11,0.26,-0.17)],
	"aurora": [Vector4(-0.61,0.20,0.51,-0.33), Vector4(0.44,-0.17,-0.39,0.22),
		Vector4(0.63,-0.22,-0.50,0.33), Vector4(-0.88,0.28,0.67,-0.43), Vector4(-0.52,0.17,0.44,-0.29)],
}

const TURN_PITCH := {
	"stone": Vector3(0.20,-0.15,0.11), "forest": Vector3(0.06,-0.08,0.03),
	"forge": Vector3(0.24,-0.20,0.15), "winter": Vector3(0.08,-0.11,0.06),
	"clockwork": Vector3(0.18,-0.13,0.12), "coral": Vector3(0.04,-0.09,0.06),
	"astral": Vector3(-0.08,-0.13,0.12), "porcelain": Vector3(0.05,-0.10,0.04),
	"jade": Vector3(0.19,-0.14,0.10), "aurora": Vector3(-0.03,-0.11,0.07),
}

## Kontakt-Einstellungen für Nahaufnahmen. Der erste Wert ist der
## Kameraabstand relativ zur Raumansicht, der zweite die zusätzliche Höhe.
const HERO_LENSES := {
	"stone": [Vector2(0.66, 0.46), Vector2(0.70, 0.36), Vector2(0.71, 0.42)],
	"forest": [Vector2(0.68, 0.31), Vector2(0.68, 0.32), Vector2(0.73, 0.28)],
	"forge": [Vector2(0.65, 0.40), Vector2(0.68, 0.34), Vector2(0.70, 0.38)],
	"winter": [Vector2(0.68, 0.43), Vector2(0.71, 0.35), Vector2(0.72, 0.41)],
	"clockwork": [Vector2(0.67, 0.37), Vector2(0.70, 0.30), Vector2(0.72, 0.35)],
	"coral": [Vector2(0.69, 0.38), Vector2(0.72, 0.32), Vector2(0.74, 0.36)],
	"astral": [Vector2(0.70, 0.41), Vector2(0.73, 0.33), Vector2(0.75, 0.39)],
	"porcelain": [Vector2(0.68, 0.32), Vector2(0.71, 0.28), Vector2(0.73, 0.31)],
	"jade": [Vector2(0.66, 0.44), Vector2(0.70, 0.35), Vector2(0.71, 0.39)],
	"aurora": [Vector2(0.69, 0.40), Vector2(0.72, 0.32), Vector2(0.74, 0.38)],
}

## Hold duration, release timing, anticipation strength and settling strength.
## Stone holds its weight, flowing materials continue through the contact.
const WORLD_DYNAMICS := {
	"stone": Vector4(0.026, 0.60, 1.17, 1.13), "forest": Vector4(0.016, 0.52, 1.12, 1.17),
	"forge": Vector4(0.024, 0.64, 1.19, 1.15), "winter": Vector4(0.020, 0.59, 1.12, 1.10),
	"clockwork": Vector4(0.030, 0.65, 1.18, 1.11), "coral": Vector4(0.012, 0.51, 1.10, 1.20),
	"astral": Vector4(0.028, 0.61, 1.16, 1.22), "porcelain": Vector4(0.022, 0.62, 1.12, 1.10),
	"jade": Vector4(0.027, 0.63, 1.18, 1.14), "aurora": Vector4(0.014, 0.53, 1.11, 1.23),
}
## Hold multiplier, release delay, travel at the crossing and recoil multiplier.
const EVENT_DYNAMICS := {
	"castle": Vector4(0.85, -0.05, 0.50, 1.02),
	"promotion": Vector4(1.12, 0.01, 0.35, 0.98),
	"capture_rook": Vector4(0.62, 0.04, 0.32, 1.10),
	"capture_queen": Vector4(1.20, 0.06, 0.28, 1.16),
	"mate": Vector4(1.05, -0.02, 0.40, 1.09),
}
## Wind-up offset, crossing offset, vertical arc and turning weight by role.
const ROLE_DYNAMICS := {
	"P": Vector4(-0.006, -0.02, -0.025, 0.94), "N": Vector4(-0.010, -0.05, 0.070, 1.12),
	"B": Vector4(0.005, 0.04, 0.025, 1.06), "R": Vector4(0.008, 0.03, -0.035, 0.94),
	"Q": Vector4(0.003, -0.03, 0.040, 1.12), "K": Vector4(0.007, 0.02, -0.020, 1.02),
}

## The fraction of the wind-up held back before release. Dense materials
## release late, while water and light carry more of their movement through it.
const RELEASE_DELAY := {
	"stone": 0.17, "forest": 0.12, "forge": 0.19, "winter": 0.15,
	"clockwork": 0.18, "coral": 0.10, "astral": 0.15, "porcelain": 0.13,
	"jade": 0.17, "aurora": 0.11,
}
const RELEASE_WEIGHT := {
	"castle": 0.72, "promotion": 0.83, "capture_rook": 0.90,
	"capture_queen": 1.10, "mate": 0.96,
}

## Retimes only the approach to contact. Both endpoints and their speeds
## remain unchanged, so the impact, camera and audio anchors stay aligned.
static func strike_time(p: float, wind: float, contact: float, skin: String, event: String) -> float:
	if p <= wind or p >= contact or contact <= wind:
		return p
	var u := (p - wind) / (contact - wind)
	var delay := float(RELEASE_DELAY.get(skin, 0.15)) * float(RELEASE_WEIGHT.get(event, 1.0))
	return lerpf(wind, contact, u - delay * pow(sin(PI * u), 2.0))

static func hero_lens(skin: String, event: String) -> Vector2:
	if event not in ["capture_rook", "capture_queen", "mate"]:
		return Vector2(1.0, 0.0)
	var i := 0 if event == "capture_rook" else (1 if event == "capture_queen" else 2)
	var lenses: Array = HERO_LENSES.get(skin, HERO_LENSES["stone"])
	return Vector2(lenses[i])

## Ein kubischer, zeitgewichteter Verlauf hält die Posen in Bewegung. Die
## Endpunkte sind fest, damit die Originalfigur in Ruhe zurückkehrt.
static func _curve(t: float, times: Array, values: Array) -> Vector3:
	var p := clampf(t, 0.0, 1.0)
	for i in range(times.size() - 1):
		var a: float = times[i]
		var b: float = times[i + 1]
		if p > b:
			continue
		var span := b - a
		var u := clampf((p - a) / span, 0.0, 1.0)
		var v0: Vector3 = values[i]
		var v1: Vector3 = values[i + 1]
		var m0 := Vector3.ZERO
		var m1 := Vector3.ZERO
		if i > 0:
			m0 = (v1 - Vector3(values[i - 1])) * (span / (b - float(times[i - 1]))) * 0.55
		if i + 2 < times.size():
			m1 = (Vector3(values[i + 2]) - v0) * (span / (float(times[i + 2]) - a)) * 0.55
		var u2 := u * u
		var u3 := u2 * u
		return (2.0*u3 - 3.0*u2 + 1.0)*v0 + (u3 - 2.0*u2 + u)*m0 \
			+ (-2.0*u3 + 3.0*u2)*v1 + (u3 - u2)*m1
	return Vector3.ZERO

## The lead moves in a confined action corridor. A soft limit preserves
## continuous motion while keeping the silhouette inside that corridor.
static func _soft_limit(value: Vector3, onset: float, limit: float) -> Vector3:
	var length := value.length()
	if length <= onset:
		return value
	var limited := onset + (limit - onset) * (1.0 - exp(-(length - onset) / (limit - onset)))
	return value * (limited / length)

static func pose(skin: String, event: String, p: float, contact: float, role: String = "") -> Dictionary:
	var rows: Array = TRACKS.get(skin, TRACKS["stone"])
	var row: Array = rows[int(EVENTS.get(event, 4))]
	var prep: Vector3 = row[0]
	var hit: Vector3 = row[1]
	var recoil: Vector3 = row[2]
	var camera_in: Vector3 = row[3]
	var camera_hit: Vector3 = row[4]
	var camera_out: Vector3 = row[5]
	var light: Vector3 = row[6]
	var timing: Vector4 = PHRASING.get(skin, PHRASING["stone"])[int(EVENTS.get(event, 4))]
	var world_motion: Vector4 = WORLD_DYNAMICS.get(skin, WORLD_DYNAMICS["stone"])
	var action_motion: Vector4 = EVENT_DYNAMICS.get(event, EVENT_DYNAMICS["mate"])
	var role_motion: Vector4 = ROLE_DYNAMICS.get(role.to_upper(), Vector4(0, 0, 0, 1))
	var shape: Vector2 = ARC_SHAPES.get(skin, ARC_SHAPES["stone"])
	var arc := prep.lerp(hit, action_motion.z) + Vector3(shape.x, timing.w, shape.y)
	arc.y += role_motion.z
	if event == "promotion":
		arc.y *= 0.40
	var wind_time := timing.x + role_motion.x
	var held := wind_time + world_motion.x * action_motion.x
	var crossing := lerpf(held, contact, clampf(world_motion.y + action_motion.y + role_motion.y, 0.45, 0.76))
	var loaded := prep * world_motion.z
	var action_time := strike_time(p, wind_time, contact, skin, event)
	var body := _curve(action_time, [0.0, 0.25, wind_time, held, crossing, contact, contact + timing.y, timing.z, 1.0],
		[Vector3.ZERO, prep * 0.17, loaded, loaded * 0.985, arc, hit,
			recoil * world_motion.w * action_motion.w, Vector3.ZERO, Vector3.ZERO])
	var spin: Vector4 = TURNS.get(skin, TURNS["stone"])[int(EVENTS.get(event, 4))] * role_motion.w
	var pitch: Vector3 = TURN_PITCH.get(skin, TURN_PITCH["stone"])
	var turn := _curve(action_time, [0.0, wind_time, held, crossing, contact, contact + timing.y, timing.z, 1.0],
		[Vector3.ZERO, Vector3(pitch.x, spin.x, spin.w),
		Vector3(pitch.x, spin.x, spin.w) * world_motion.z * 0.985,
		Vector3(pitch.x * 0.64, spin.x * 0.56, spin.w * 0.72),
		Vector3(pitch.y, spin.y, spin.w * 0.18),
		Vector3(pitch.z, spin.z, -spin.w * 0.70) * action_motion.w, Vector3.ZERO, Vector3.ZERO])
	body = _soft_limit(body, 0.67, 0.795)
	turn = _soft_limit(turn, 1.03, 1.245)
	# The world owns the sole's ground height while the chess piece opens or
	# closes. Extra translation and tilt here would lift or bury that sole.
	# Release the action offsets only after the original has folded away.
	var free_action := smoothstep(0.405, 0.47, p) * (1.0 - smoothstep(0.70, 0.76, p))
	body *= free_action
	turn.x *= free_action
	turn.z *= free_action
	var lens := _curve(p, [0.0, 0.18, wind_time, contact, 0.79, 0.98, 1.0],
		[Vector3.ZERO, camera_in * 0.19, camera_in, camera_hit, camera_out, Vector3.ZERO, Vector3.ZERO])
	var illumination := light.x * smoothstep(0.20, 0.43, p) * (1.0 - smoothstep(0.43, 0.56, p))
	illumination += light.y * smoothstep(0.43, contact, p) * (1.0 - smoothstep(contact, contact + 0.13, p))
	illumination += light.z * smoothstep(contact, contact + 0.13, p) * (1.0 - smoothstep(0.82, 0.98, p))
	return {"body": body, "turn": turn, "camera": lens, "light": illumination}
