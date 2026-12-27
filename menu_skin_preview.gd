extends Node

signal image_ready(id: String, image: Texture2D)

const Stage = preload("res://chess_stage.gd")
const Rules = preload("res://chess_rules.gd")
const Pack = preload("res://presentation_pack.gd")
const BOARD_FRAME := 14.26

var gallery := SubViewport.new()
var camera := Camera3D.new()
var images: Dictionary[String, Texture2D] = {}
var preparing := false


func _ready() -> void:
	gallery.own_world_3d = true
	gallery.gui_disable_input = true
	gallery.size = Vector2i(384, 384)
	gallery.render_target_update_mode = SubViewport.UPDATE_DISABLED
	gallery.msaa_3d = Viewport.MSAA_2X
	add_child(gallery)
	gallery.add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = BOARD_FRAME
	var focus := Vector3(0, 0.17, 0)
	camera.position = focus + Vector3(0.0, 12.75, 7.12)
	camera.look_at(focus)


func prepare(packs: Array[Pack], can_prepare: Callable) -> void:
	if preparing or images.size() == packs.size() or DisplayServer.get_name() == "headless":
		return
	preparing = true
	var position := Rules.from_fen()
	for pack in packs:
		if images.has(pack.id):
			continue
		await _wait_for_menu(can_prepare)
		if not is_inside_tree():
			return
		var stage: Stage = pack.stage_script.new()
		stage.palette = pack.palette
		gallery.add_child(stage)
		var slice_started := Time.get_ticks_usec()
		for square: Vector2i in position.board:
			var model := stage.make_piece(position.board[square])
			stage.add_child(model)
			model.position = Stage.square(square.x, square.y)
			if Time.get_ticks_usec() - slice_started >= 6000:
				await get_tree().process_frame
				await _wait_for_menu(can_prepare)
				if not is_inside_tree():
					return
				slice_started = Time.get_ticks_usec()
		gallery.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await _wait_for_menu(can_prepare)
		if not is_inside_tree():
			return
		var image := gallery.get_texture().get_image()
		if image != null and not image.is_empty():
			var preview := ImageTexture.create_from_image(image)
			images[pack.id] = preview
			image_ready.emit(pack.id, preview)
		gallery.remove_child(stage)
		stage.queue_free()
	preparing = false


func _wait_for_menu(can_prepare: Callable) -> void:
	while is_inside_tree() and not can_prepare.call():
		await get_tree().process_frame

