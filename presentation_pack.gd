extends Resource

const Palette = preload("res://stone_palette.gd")
const Motions = preload("res://motion_set.gd")
const Sounds = preload("res://sound_set.gd")
const ArenaSet = preload("res://arena_set.gd")
const CinematicProfile = preload("res://cinematic_profile.gd")
const MenuExample = preload("res://menu_example.gd")
const MenuClip = preload("res://menu_example_clip.gd")

@export var id := "stone"
@export var display_name := "Stein"
@export var palette: Palette
@export var motions: Motions
@export var sounds: Sounds
@export var arenas: ArenaSet = ArenaSet.new()
@export var closeups: CinematicProfile = CinematicProfile.new()
@export_group("Spieloberfläche")
@export_multiline var menu_summary := ""
@export var menu_portrait: Texture2D
@export var menu_example: MenuExample
@export var menu_clip: MenuClip
@export var ui_accent := Color("#dcb982")
@export var ui_surface := Color("#151e23")
@export_group("Komponenten")
@export var stage_script: GDScript
@export var skin_script: GDScript
@export var arena_script: GDScript
@export var camera_script: GDScript
