extends SceneTree
## Regenerate the human-readable film combat catalog.
const Combat := preload("res://cinematics/species_combat.gd")
const Species := preload("res://cinematics/film_species.gd")
const WORLD_NAMES := ["Stein", "Wald", "Vulkanschmiede", "Wintergarten", "Uhrwerk",
	"Korallenriff", "Sternenobservatorium", "Kaiserporzellan", "Jadepalast", "Polarlicht"]
const ROLE_NAMES := ["Bauer", "Springer", "Läufer", "Turm", "Dame", "König"]
const MOTION := {"thrust": "Gerader Stoß", "sweep": "Seitlicher Schnitt", "overhead": "Überkopf",
	"orbit": "Umlauf", "coil": "Spiralzug", "pulse": "Impuls", "dive": "Sturz",
	"zigzag": "Zickzack", "fan": "Fächerbewegung", "snap": "Schnappstoß"}
const IMPACT := {"stagger": "Taumeln", "spin": "Drehung", "lift": "Anheben",
	"crumble": "Absacken", "ripple": "Schwingung", "lock": "Abfangen"}
const PREP := {"L": "tief abstützen", "R": "anheben", "T": "seitlich drehen",
	"C": "einrollen", "S": "seitlich ausweichen", "H": "hochziehen"}
const STROKE := {"D": "direkt vor", "A": "im Bogen", "C": "schraubenförmig",
	"V": "von oben", "Z": "mit Richtungswechsel", "F": "aufspreizen", "P": "in einer Welle"}
const RECOVER := {"R": "zurückfedern", "F": "seitlich einklappen", "S": "spiralig zurück",
	"H": "kurz halten", "B": "nachschwingen", "W": "zurückziehen"}

func _initialize() -> void:
	var lines := PackedStringArray(["# Angriffe der Filmfiguren", "",
		"Jede Filmgestalt besitzt eine eigene Waffengeometrie und eine zugeordnete Bewegungsfolge. Die Figuren auf dem Brett und die Schachregeln bleiben unverändert.", "",
		"Die Trefferreaktion beschreibt das Verhalten dieser Gestalt, wenn sie getroffen wird. Waffen und Treffer sind Teil der Filmszenen.", ""])
	for w in range(Combat.WORLDS.size()):
		var world: String = Combat.WORLDS[w]
		lines.append("## " + WORLD_NAMES[w])
		lines.append("")
		lines.append("| Figur | Angriff · Waffe | Bewegung | Ablauf | Trefferreaktion |")
		lines.append("|---|---|---|---|---|")
		for r in range(Combat.ROLES.size()):
			var role: String = Combat.ROLES[r]
			var data := Combat.profile(world, role)
			var phrase := String(data.phrase)
			var sequence := "%s, %s, %s" % [PREP[phrase.substr(0, 1)],
				STROKE[phrase.substr(1, 1)], RECOVER[phrase.substr(2, 1)]]
			lines.append("| %s · %s | %s · %s | %s | %s | %s |" % [
				ROLE_NAMES[r], Species.form_name(world, role), data.name, data.weapon,
				MOTION[data.motion], sequence, IMPACT[data.impact]])
		lines.append("")
	var file := FileAccess.open("res://docs/FILM_ATTACKS.md", FileAccess.WRITE)
	if file == null:
		push_error("Cannot write attack catalog")
		quit(1)
		return
	file.store_string("\n".join(lines))
	file.close()
	print("Film attack catalog written")
	quit()
