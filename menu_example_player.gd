extends Node

signal presentation(amount: float)
signal progress_changed(amount: float)
signal picture_ready(texture: Texture2D)

const Pack = preload("res://presentation_pack.gd")
const Clip = preload("res://menu_example_clip.gd")
const Profile = preload("res://polish_profile.gd")
const Sounds = preload("res://stone_audio.gd")

var polish: Profile
var active_id := ""
var sound: Sounds
var audio_level := 0.72
var clip: Clip
var frames: Array[PackedByteArray] = []
var texture: ImageTexture
var picture := Image.new()
var elapsed := 0.0
var index := -1
var cue_index := 0
var movement_seconds := 1.0
var wide := false
var bright := true


func _ready() -> void:
	set_process(false)


func fit_display(extent: Vector2) -> void:
	var panorama := extent.y > 0.0 and extent.aspect() >= 2.45
	if panorama != wide:
		wide = panorama
		if clip != null:
			_select_frames()
			_update_picture()


func start_example(pack: Pack, intense_lights: bool) -> void:
	if active_id == pack.id or pack.menu_example == null or pack.menu_clip == null:
		return
	stop()
	clip = pack.menu_clip
	bright = intense_lights
	_select_frames()
	if frames.is_empty():
		clip = null
		return
	active_id = pack.id
	movement_seconds = pack.menu_example.seconds
	sound = Sounds.new()
	sound.persistent_settings = false
	sound.sound_set = pack.sounds
	add_child(sound)
	set_audio(audio_level)
	_update_picture()
	set_process(true)


func set_audio(level: float) -> void:
	audio_level = clampf(level, 0.0, 1.0)
	if is_instance_valid(sound):
		sound.set_levels(audio_level * polish.menu_example_volume, 0.0)


func stop() -> void:
	set_process(false)
	if is_instance_valid(sound):
		sound.stop_playback()
		remove_child(sound)
		sound.queue_free()
		sound = null
	active_id = ""
	clip = null
	frames = []
	elapsed = 0.0
	index = -1
	cue_index = 0
	presentation.emit(0.0)
	progress_changed.emit(0.0)


func _select_frames() -> void:
	if bright:
		frames = clip.panorama if wide else clip.frames
	else:
		frames = clip.gentle_panorama if wide else clip.gentle_frames
	index = -1


func _process(delta: float) -> void:
	var length := Clip.PREROLL + movement_seconds + polish.menu_example_hold + 0.17
	elapsed += delta
	if elapsed >= length:
		elapsed = fmod(elapsed, length)
		cue_index = 0
		sound.stop_effects()
	_update_picture()
	while cue_index < clip.cues.size() and float(clip.cues[cue_index].seconds) <= elapsed:
		var event := clip.cues[cue_index]
		sound.play_effect(event.name, event.strength, event.pitch)
		cue_index += 1
	var fade := smoothstep(0.0, 0.18, elapsed) * (1.0 - smoothstep(length - 0.16, length, elapsed))
	presentation.emit(fade)
	progress_changed.emit(clampf((elapsed - Clip.PREROLL) / movement_seconds, 0.0, 1.0))


func _update_picture() -> void:
	if frames.is_empty():
		return
	var target := mini(floori(elapsed * Clip.FPS), frames.size() - 1)
	if target == index or picture.load_webp_from_buffer(frames[target]) != OK:
		return
	index = target
	picture.convert(Image.FORMAT_RGBA8)
	if texture == null or texture.get_size() != Vector2(picture.get_size()):
		texture = ImageTexture.create_from_image(picture)
		picture_ready.emit(texture)
	else:
		texture.update(picture)
