extends PanelContainer
## Film-only identification of the original piece and its temporary form.

const Forms := preload("res://cinematics/guardian_forms.gd")
const Species := preload("res://cinematics/film_species.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const Combat := preload("res://cinematics/species_combat.gd")

var _piece: Label
var _form: Label
var _partner: Label
var _context: Dictionary = {}
var _last_stage := -1


func configure(context: Dictionary, tint: Color) -> void:
	_context = context.duplicate()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.035, 0.065, 0.075, 0.91)
	frame.border_color = Color(tint, 0.72)
	frame.set_border_width_all(1)
	frame.border_width_left = 3
	frame.set_corner_radius_all(7)
	frame.content_margin_left = 12.0
	frame.content_margin_right = 12.0
	frame.content_margin_top = 8.0
	frame.content_margin_bottom = 8.0
	add_theme_stylebox_override("panel", frame)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 2)
	add_child(stack)
	_piece = _label(stack, 17, Color("#f5e8d2"))
	_form = _label(stack, 14, tint)
	_partner = _label(stack, 13, Color("#c4d2d3"))
	var event := String(context.get("event", ""))
	var white := bool(context.get("white", true))
	if event == "castle":
		_partner.text = "Partner · " + piece_name("R", white)
	elif event == "promotion":
		_partner.text = "Zielgestalt · " + piece_name(String(context.get("promotion", "Q")), white)
	elif event == "mate" and bool(context.get("mate_capture", false)):
		_partner.text = "Geschlagen · " + piece_name(String(context.get("victim", "P")), not white)
	elif event == "mate":
		_partner.text = "König im Schach · " + piece_name("K", not white)
	else:
		var victim := String(context.get("victim", ""))
		if victim.is_empty():
			victim = "R" if event == "capture_rook" else "Q"
		_partner.text = "Geschlagen · " + piece_name(victim, not white)
	layout_for_width()
	sample_caption(0.0)


func _label(parent: Control, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	return label


func layout_for_width() -> void:
	if not is_inside_tree():
		return
	var width := minf(310.0, maxf(120.0, get_viewport().get_visible_rect().size.x - 32.0))
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 16.0
	offset_right = 16.0 + width
	offset_top = -105.0
	offset_bottom = -16.0


func sample_caption(progress: float) -> void:
	if _piece == null:
		return
	var white := bool(_context.get("white", true))
	var event := String(_context.get("event", ""))
	var kind := "K" if event == "castle" else ("P" if event == "promotion" else String(_context.get("attacker", "P")))
	var stage := 0 if progress < 0.28 else (1 if progress < 0.44 else (2 if progress < 0.76 else 3))
	if stage != _last_stage:
		_last_stage = stage
		if stage == 3 and (event == "promotion" or bool(_context.get("mate_promotion", false))):
			_piece.text = piece_name(String(_context.get("promotion", "Q")), white)
		else:
			_piece.text = piece_name(kind, white)
		var skin := String(_context.get("skin_id", "stone"))
		var form := Forms.form_name(skin)
		if ResourceLoader.exists(Manifest.species_path(skin, kind)):
			form = Species.form_name(skin, kind)
		match stage:
			0: _form.text = "Ausgangsfigur"
			1: _form.text = "Verwandlung · " + form
			2:
				var attack := Combat.profile(skin, kind)
				if event in ["capture_rook", "capture_queen", "mate"] and not attack.is_empty():
					_form.text = "Angriff · " + String(attack.name)
				else:
					_form.text = "Gestalt · " + form
			3: _form.text = ("Umgewandelt · " if bool(_context.get("mate_promotion", false)) else "Rückkehr · ") + form
	modulate.a = smoothstep(0.13, 0.21, progress) * (1.0 - smoothstep(0.88, 0.96, progress))


static func piece_name(symbol: String, white: bool) -> String:
	var names := {
		"P": ["Weißer Bauer", "Schwarzer Bauer"],
		"N": ["Weißer Springer", "Schwarzer Springer"],
		"B": ["Weißer Läufer", "Schwarzer Läufer"],
		"R": ["Weißer Turm", "Schwarzer Turm"],
		"Q": ["Weiße Dame", "Schwarze Dame"],
		"K": ["Weißer König", "Schwarzer König"],
	}
	var pair: Array = names.get(symbol.to_upper(), names["P"])
	return String(pair[0 if white else 1])
